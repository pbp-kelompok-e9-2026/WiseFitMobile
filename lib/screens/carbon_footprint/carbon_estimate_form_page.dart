import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:flutter/services.dart';

import '../../models/carbon.dart';
import '../../services/carbon_api.dart';
import 'carbon_format.dart';
import 'carbon_module_widgets.dart';
import 'carbon_theme.dart';

/// Membuka form tambah (item == null) atau ubah. Hasilnya true kalau data tersimpan.
Future<bool?> openEstimateForm(
  BuildContext context,
  CarbonApi api, {
  CarbonEstimate? item,
}) =>
    Navigator.of(context).push<bool>(
      carbonRoute<bool>(CarbonEstimateFormPage(api: api, item: item)),
    );

class CarbonEstimateFormPage extends StatefulWidget {
  const CarbonEstimateFormPage({super.key, required this.api, this.item});

  final CarbonApi api;
  final CarbonEstimate? item;

  @override
  State<CarbonEstimateFormPage> createState() => _CarbonEstimateFormPageState();
}

class _CarbonEstimateFormPageState extends State<CarbonEstimateFormPage> {
  final _name = TextEditingController();
  final _weight = TextEditingController();
  final _price = TextEditingController();
  final _wears = TextEditingController(text: '30');

  CarbonOptions? _options;
  Object? _optionsError;
  String? _category;
  String? _material;

  Map<String, String> _errors = const <String, String>{};
  String? _formError;
  bool _saving = false;

  CarbonPreview? _preview;
  bool _previewLoading = false;
  Timer? _previewTimer;
  int _previewId = 0;

  bool get _editing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item != null) {
      _name.text = item.name;
      _category = item.category;
      _material = item.material;
      _weight.text = plainNumber(item.weightKg);
      final price = item.price;
      if (price != null) _price.text = plainNumber(price);
      _wears.text = '${item.estimatedWears}';
    }
    _loadOptions();
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    _name.dispose();
    _weight.dispose();
    _price.dispose();
    _wears.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    setState(() => _optionsError = null);
    try {
      final options = await widget.api.options();
      if (!mounted) return;
      setState(() => _options = options);
      _schedulePreview(immediate: true);
    } on CarbonApiException catch (e) {
      if (!mounted) return;
      setState(() => _optionsError = e);
    }
  }

  // ------------------------------------------------------------- validasi

  Map<String, String> _validate() {
    final errors = <String, String>{};

    final name = _name.text.trim();
    if (name.isEmpty) {
      errors['name'] = 'Item name is required.';
    } else if (name.length > 100) {
      errors['name'] = 'Use at most 100 characters.';
    }

    if (_category == null) errors['category'] = 'Choose a category.';
    if (_material == null) errors['material'] = 'Choose a material.';

    final weightError = _decimalError(
      _weight.text,
      min: 0.01,
      max: 9999.99,
      allowEmpty: true,
    );
    if (weightError != null) errors['weight_kg'] = weightError;

    final priceError = _decimalError(
      _price.text,
      min: 0,
      max: 9999999999.99,
      allowEmpty: true,
    );
    if (priceError != null) errors['price'] = priceError;

    final wears = int.tryParse(_wears.text.trim());
    if (wears == null) {
      errors['estimated_wears'] = 'Enter a whole number.';
    } else if (wears < 1 || wears > 100000) {
      errors['estimated_wears'] = 'Use a number from 1 to 100,000.';
    }
    return errors;
  }

  String? _decimalError(
    String text, {
    required double min,
    required double max,
    required bool allowEmpty,
  }) {
    if (text.trim().isEmpty) return allowEmpty ? null : 'This field is required.';
    final value = parseDecimal(text);
    if (value == null) return 'Enter a number.';
    if (decimalPlaces(text) > 2) return 'Use at most 2 decimals.';
    if (value < min) {
      return min == 0 ? 'Cannot be negative.' : 'Must be at least $min.';
    }
    if (value > max) return 'That number is too large.';
    return null;
  }

  void _changed(String key) {
    if (_errors.containsKey(key) || _formError != null) {
      setState(() {
        _errors = Map<String, String>.of(_errors)..remove(key);
        _formError = null;
      });
    }
    _schedulePreview();
  }

  // ------------------------------------------------------------- pratinjau

  void _schedulePreview({bool immediate = false}) {
    _previewTimer?.cancel();
    _previewTimer = Timer(
      immediate ? Duration.zero : const Duration(milliseconds: 400),
      _runPreview,
    );
  }

  Future<void> _runPreview() async {
    final category = _category;
    final material = _material;
    final wears = int.tryParse(_wears.text.trim());
    final weightText = _weight.text;
    final priceText = _price.text;
    final valid = category != null &&
        material != null &&
        wears != null &&
        wears >= 1 &&
        wears <= 100000 &&
        _decimalError(weightText, min: 0.01, max: 1000, allowEmpty: true) == null &&
        _decimalError(priceText, min: 0, max: 9999999999.99, allowEmpty: true) ==
            null;
    if (!valid) {
      if (mounted && _preview != null) setState(() => _preview = null);
      return;
    }

    final weight = parseDecimal(weightText);
    final price = parseDecimal(priceText);
    final id = ++_previewId;
    setState(() => _previewLoading = true);
    try {
      final result = await widget.api.preview({
        'category': category,
        'material': material,
        if (weight != null) 'weight_kg': weight,
        if (price != null) 'price': price,
        'estimated_wears': wears,
      });
      if (!mounted || id != _previewId) return;
      setState(() {
        _preview = result;
        _previewLoading = false;
      });
    } on CarbonApiException {
      // Pratinjau hanya bantuan: kalau gagal, cukup sembunyikan.
      if (!mounted || id != _previewId) return;
      setState(() {
        _preview = null;
        _previewLoading = false;
      });
    }
  }

  // --------------------------------------------------------------- simpan

  Future<void> _save() async {
    final errors = _validate();
    if (errors.isNotEmpty) {
      setState(() {
        _errors = errors;
        _formError = 'Please fix the highlighted fields.';
      });
      return;
    }

    final body = <String, dynamic>{
      'name': _name.text.trim(),
      'category': _category,
      'material': _material,
      // Kosong berarti: pakai berat rata-rata kategori (diisi server).
      'weight_kg': parseDecimal(_weight.text),
      'price': parseDecimal(_price.text),
      'estimated_wears': int.parse(_wears.text.trim()),
    };

    setState(() {
      _saving = true;
      _errors = const <String, String>{};
      _formError = null;
    });
    try {
      final item = widget.item;
      if (item == null) {
        await widget.api.createEstimate(body);
      } else {
        await widget.api.updateEstimate(item.id, body);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on CarbonApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errors = e.fields;
        _formError = e.fields.isEmpty ? e.message : 'Please fix the highlighted fields.';
      });
    }
  }

  // ------------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: CarbonColors.ivory,
        foregroundColor: CarbonColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text('NUMBERS', style: CarbonText.eyebrow()),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: CarbonColors.line),
        ),
      ),
      body: SafeArea(
        top: false,
        child: CarbonScroll(children: _children()),
      ),
    );
  }

  List<Widget> _children() {
    final head = PageHead(
      eyebrow: '03 — Wear',
      title: _editing ? 'Edit this piece.' : 'Add a piece.',
      lede: 'Add a price and we calculate the footprint with Climatiq. '
          'Without one, weight and material give a rougher estimate.',
    );
    final options = _options;
    if (options == null) {
      final error = _optionsError;
      return [
        head,
        const SizedBox(height: 32),
        if (error != null)
          CarbonErrorView(error: error, onRetry: _loadOptions)
        else
          const CarbonLoading(),
      ];
    }

    final defaultWeight = options.defaultWeight(_category);
    return [
      head,
      const SizedBox(height: 32),
      FieldGrid(
        children: [
          CarbonField(
            label: 'Item name',
            controller: _name,
            errorText: _errors['name'],
            maxLength: 100,
            textInputAction: TextInputAction.next,
            onChanged: (_) => _changed('name'),
          ),
          PickerField<String>(
            label: 'Category',
            value: _category,
            errorText: _errors['category'],
            options: [
              for (final c in options.categories)
                PickerOption<String>(c.value, c.label),
            ],
            onChanged: (value) {
              setState(() => _category = value);
              _changed('category');
            },
          ),
          PickerField<String>(
            label: 'Material',
            value: _material,
            errorText: _errors['material'],
            options: [
              for (final m in options.materials)
                PickerOption<String>(m.value, m.label),
            ],
            onChanged: (value) {
              setState(() => _material = value);
              _changed('material');
            },
          ),
          CarbonField(
            label: 'Weight (kg)',
            controller: _weight,
            errorText: _errors['weight_kg'],
            hint: defaultWeight == null ? null : plainNumber(defaultWeight),
            helper: 'Leave empty to use the average weight for the category.',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
            textInputAction: TextInputAction.next,
            onChanged: (_) => _changed('weight_kg'),
          ),
          CarbonField(
            label: 'Price in ${options.currency == 'Rp' ? 'Rupiah' : options.currency} (optional)',
            controller: _price,
            errorText: _errors['price'],
            helper: 'Drives the Climatiq estimate and cost per wear. Without a '
                'price, the footprint is estimated from weight and material.',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
            textInputAction: TextInputAction.next,
            onChanged: (_) => _changed('price'),
          ),
          CarbonField(
            label: 'Estimated wears',
            controller: _wears,
            errorText: _errors['estimated_wears'],
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textInputAction: TextInputAction.done,
            onChanged: (_) => _changed('estimated_wears'),
          ),
        ],
      ),
      const SizedBox(height: 32),
      _PreviewPanel(
        preview: _preview,
        loading: _previewLoading,
        currency: options.currency,
      ),
      if (_formError != null) ...[
        const SizedBox(height: 20),
        Text(_formError!, style: CarbonText.body(14, color: CarbonColors.clay)),
      ],
      const SizedBox(height: 28),
      Wrap(
        spacing: 20,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          PillButton(
            label: _editing ? 'Save changes' : 'Add estimate',
            loading: _saving,
            onPressed: _save,
          ),
          LinkAction(
            label: 'Cancel',
            onTap: _saving ? null : () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    ];
  }
}

/// Pratinjau CO₂e, biaya per pemakaian, dan skor saat mengisi form.
class _PreviewPanel extends StatelessWidget {
  const _PreviewPanel({
    required this.preview,
    required this.loading,
    required this.currency,
  });

  final CarbonPreview? preview;
  final bool loading;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final p = preview;
    if (p == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        color: CarbonColors.ivoryDeep,
        child: Text(
          loading
              ? 'Calculating…'
              : 'Choose a category and material to see a quick estimate.',
          style: CarbonText.body(14, color: CarbonColors.inkSoft),
        ),
      );
    }
    final cost = p.costPerWear;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      color: CarbonColors.ivoryDeep,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'QUICK ESTIMATE',
            style: CarbonText.eyebrow(color: CarbonColors.inkSoft),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 32,
            runSpacing: 14,
            children: [
              _PreviewFigure(label: 'CO₂e', value: formatKg(p.co2e)),
              _PreviewFigure(
                label: 'Cost per wear',
                value: cost == null ? '—' : '$currency${formatNumber(cost)}',
              ),
              _PreviewFigure(label: 'Score', value: '${p.score}'),
            ],
          ),
          const SizedBox(height: 16),
          StatBar(percent: p.score, color: CarbonColors.sageDeep),
          const SizedBox(height: 12),
          Text(
            p.willUseClimatiq
                ? 'Saving with this price uses Climatiq, so the final CO₂e can differ.'
                : 'Estimated from weight and material.',
            style: CarbonText.body(13, color: CarbonColors.inkSoft),
          ),
        ],
      ),
    );
  }
}

class _PreviewFigure extends StatelessWidget {
  const _PreviewFigure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: CarbonText.display(34)),
          const SizedBox(height: 2),
          Text(
            label.toUpperCase(),
            style: CarbonText.eyebrow(color: CarbonColors.inkSoft),
          ),
        ],
      );
}
