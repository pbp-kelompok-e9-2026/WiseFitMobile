import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../models/carbon.dart';
import '../../services/carbon_api.dart';
import 'carbon_format.dart';
import 'carbon_module_widgets.dart';
import 'carbon_theme.dart';

/// Atur faktor emisi bahan dan berat default kategori (khusus analyzer/superuser).
class CarbonFactorsPage extends StatefulWidget {
  const CarbonFactorsPage({super.key, required this.api});

  final CarbonApi api;

  @override
  State<CarbonFactorsPage> createState() => _CarbonFactorsPageState();
}

class _CarbonFactorsPageState extends State<CarbonFactorsPage> {
  CarbonFactors? _data;
  Object? _error;
  bool _loading = true;
  bool _saving = false;
  bool _recalculate = false;

  final Map<String, TextEditingController> _controllers = {};
  Map<String, String> _errors = const <String, String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controller(String id, double value) =>
      _controllers.putIfAbsent(id, () => TextEditingController(text: plainNumber(value)));

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _apply(await widget.api.factors());
    } on CarbonApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _apply(CarbonFactors data) {
    if (!mounted) return;
    for (final c in _controllers.values) {
      c.dispose();
    }
    _controllers.clear();
    setState(() {
      _data = data;
      _loading = false;
      _error = null;
      _errors = const <String, String>{};
    });
  }

  String? _check(String text, {required double max}) {
    final v = parseDecimal(text);
    if (v == null) return 'Isi dengan angka.';
    if (v <= 0) return 'Harus lebih dari 0.';
    if (decimalPlaces(text) > 2) return 'Maksimal 2 angka desimal.';
    if (v >= max) return 'Terlalu besar.';
    return null;
  }

  Future<void> _save() async {
    final data = _data;
    if (data == null) return;
    final errors = <String, String>{};
    final materials = <String, double>{};
    final categories = <String, double>{};
    for (final r in data.materials) {
      final text = _controller('m:${r.key}', r.value).text;
      final e = _check(text, max: 100000);
      if (e != null) {
        errors['m:${r.key}'] = e;
      } else {
        materials[r.key] = parseDecimal(text)!;
      }
    }
    for (final r in data.categories) {
      final text = _controller('c:${r.key}', r.value).text;
      final e = _check(text, max: 10000);
      if (e != null) {
        errors['c:${r.key}'] = e;
      } else {
        categories[r.key] = parseDecimal(text)!;
      }
    }
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      showCarbonSnack(context, 'Periksa kolom yang ditandai.', error: true);
      return;
    }
    setState(() {
      _saving = true;
      _errors = const <String, String>{};
    });
    try {
      final saved = await widget.api.saveFactors(
        materials: materials,
        categories: categories,
        recalculate: _recalculate,
      );
      if (!mounted) return;
      _saving = false;
      _recalculate = false;
      _apply(saved);
      showCarbonSnack(
        context,
        saved.message ??
            (saved.recalculated > 0
                ? 'Faktor disimpan, ${saved.recalculated} estimasi dihitung ulang.'
                : 'Faktor disimpan.'),
      );
    } on CarbonApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errors = e.fields;
      });
      showCarbonSnack(context, e.message, error: true);
    }
  }

  Future<void> _reset() async {
    final ok = await confirmCarbon(
      context,
      title: 'Kembalikan ke bawaan?',
      message: 'Semua faktor akan kembali ke nilai bawaan.',
      confirmLabel: 'Kembalikan',
      cancelLabel: 'Batal',
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() => _saving = true);
    try {
      final fresh = await widget.api.resetFactors();
      if (!mounted) return;
      _saving = false;
      _apply(fresh);
      showCarbonSnack(context, 'Faktor dikembalikan ke bawaan.');
    } on CarbonApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showCarbonSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CarbonScroll(
      onRefresh: _load,
      children: [
        const PageHead(
          eyebrow: 'Ruang Analyzer',
          title: 'Faktor di balik',
          italicTitle: 'angka karbon.',
          lede: 'Ubah faktor emisi per bahan dan berat rata-rata per kategori. '
              'Perubahan dipakai untuk estimasi berikutnya.',
        ),
        const SizedBox(height: 32),
        ..._body(),
      ],
    );
  }

  List<Widget> _body() {
    if (_loading && _data == null) return const [CarbonLoading()];
    final error = _error;
    if (error != null && _data == null) {
      return [CarbonErrorView(error: error, onRetry: _load, retryLabel: 'Coba lagi')];
    }
    final data = _data;
    if (data == null) return const [];
    return [
      const SectionHeading(number: '01', title: 'Faktor emisi per bahan'),
      const SizedBox(height: 16),
      _grid(data.materials, 'm:', 'kg CO₂e per kg'),
      const SizedBox(height: 36),
      const SectionHeading(number: '02', title: 'Berat rata-rata per kategori'),
      const SizedBox(height: 16),
      _grid(data.categories, 'c:', 'kg'),
      const SizedBox(height: 28),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        activeColor: CarbonColors.ink,
        value: _recalculate,
        onChanged: _saving ? null : (v) => setState(() => _recalculate = v ?? false),
        title: Text(
          'Hitung ulang ${data.offlineCount} estimasi offline',
          style: CarbonText.body(15),
        ),
        subtitle: Text(
          'Estimasi dari Climatiq tidak berubah.',
          style: CarbonText.body(13, color: CarbonColors.inkSoft),
        ),
      ),
      const SizedBox(height: 16),
      Wrap(spacing: 16, runSpacing: 12, children: [
        PillButton(label: 'Simpan faktor', loading: _saving, onPressed: _save),
        PillButton(
          label: 'Kembalikan bawaan',
          outline: true,
          danger: true,
          onPressed: _saving ? null : _reset,
        ),
      ]),
    ];
  }

  Widget _grid(List<FactorRow> rows, String prefix, String unit) => FieldGrid(
        children: [
          for (final r in rows)
            CarbonField(
              label: r.changed ? '${r.label} · diubah' : r.label,
              controller: _controller('$prefix${r.key}', r.value),
              errorText: _errors['$prefix${r.key}'],
              helper: 'Bawaan ${plainNumber(r.defaultValue)} $unit',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
              onChanged: (_) {
                if (_errors.containsKey('$prefix${r.key}')) {
                  setState(() => _errors =
                      Map<String, String>.of(_errors)..remove('$prefix${r.key}'));
                }
              },
            ),
        ],
      );
}
