import 'package:material_ui/material_ui.dart';

import 'package:wisefit_mobile/models/lifecycle.dart';
import 'package:wisefit_mobile/screens/lifecycle/lifecycle_theme.dart';
import 'package:wisefit_mobile/screens/lifecycle/lifecycle_widgets.dart';
import 'package:wisefit_mobile/services/lifecycle_api.dart';

/// Membuka bottom sheet "Catat kondisi pakaian" (layar 08 Figma).
///
/// Jika [record] diisi, formulir dipakai untuk mengubah catatan tersebut.
/// Mengembalikan catatan yang tersimpan, atau `null` jika dibatalkan.
Future<ConditionRecord?> showLifecycleFormSheet(
  BuildContext context, {
  required LifecycleApi api,
  ConditionRecord? record,
}) {
  return showModalBottomSheet<ConditionRecord>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: LifecycleColors.ivory,
    barrierColor: const Color(0x731B1A17),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => LifecycleFormSheet(api: api, record: record),
  );
}

class LifecycleFormSheet extends StatefulWidget {
  const LifecycleFormSheet({required this.api, this.record, super.key});

  final LifecycleApi api;
  final ConditionRecord? record;

  @override
  State<LifecycleFormSheet> createState() => _LifecycleFormSheetState();
}

class _LifecycleFormSheetState extends State<LifecycleFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _damage;
  late final TextEditingController _notes;
  late Future<List<ClothingOption>> _itemsFuture;

  String? _item;
  late String _condition;
  late String _status;
  bool _saving = false;
  Map<String, String> _fieldErrors = const {};

  bool get _isEdit => widget.record != null;

  @override
  void initState() {
    super.initState();
    final record = widget.record;
    _item = record?.item;
    _condition = record?.condition ?? LifecycleChoices.conditions[1].value;
    _status = record?.status ?? LifecycleChoices.statuses.first.value;
    _damage = TextEditingController(text: record?.damageDescription ?? '');
    _notes = TextEditingController(text: record?.notes ?? '');
    _itemsFuture = widget.api.clothingItems();
  }

  @override
  void dispose() {
    _damage.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final input = ConditionRecordInput(
      item: _item!,
      condition: _condition,
      damageDescription: _damage.text.trim(),
      notes: _notes.text.trim(),
      status: _status,
    );
    setState(() {
      _saving = true;
      _fieldErrors = const {};
    });
    try {
      final saved = _isEdit
          ? await widget.api.updateRecord(widget.record!.id, input.toJson())
          : await widget.api.createRecord(input);
      if (mounted) {
        Navigator.pop(context, saved);
      }
    } on LifecycleApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _fieldErrors = error.fieldErrors);
      if (error.fieldErrors.isEmpty ||
          error.fieldErrors.containsKey('non_field_errors')) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _dropdown({
    required String? value,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
    String? hint,
    String? errorText,
    FormFieldValidator<String>? validator,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      items: items,
      onChanged: _saving ? null : onChanged,
      validator: validator,
      isExpanded: true,
      icon: Text('▾', style: LifecycleText.sans(13, weight: FontWeight.w500)),
      style: LifecycleText.sans(15),
      dropdownColor: LifecycleColors.ivory,
      decoration: lifecycleInputDecoration(hint: hint, errorText: errorText),
    );
  }

  List<DropdownMenuItem<String>> _choiceItems(List<LifecycleChoice> choices) {
    return choices
        .map(
          (choice) => DropdownMenuItem<String>(
            value: choice.value,
            child: Text(choice.label),
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 44),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: LifecycleColors.line,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEdit
                          ? 'Ubah catatan kondisi'
                          : 'Catat kondisi pakaian',
                      style: LifecycleText.serif(28),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close,
                      color: LifecycleColors.inkSoft,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              LifecycleField(
                label: 'PAKAIAN',
                child: FutureBuilder<List<ClothingOption>>(
                  future: _itemsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: LinearProgressIndicator(
                          color: LifecycleColors.ink,
                          backgroundColor: LifecycleColors.line,
                        ),
                      );
                    }
                    if (snapshot.hasError) {
                      return Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Gagal memuat pakaian: ${snapshot.error}',
                              style: LifecycleText.sans(
                                13,
                                color: LifecycleColors.repairText,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() {
                              _itemsFuture = widget.api.clothingItems();
                            }),
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      );
                    }
                    final items = snapshot.data ?? const <ClothingOption>[];
                    if (items.isEmpty) {
                      return Text(
                        'Belum ada pakaian di Wardrobe. Tambahkan pakaian '
                        'dulu di modul Wardrobe.',
                        style: LifecycleText.sans(
                          13,
                          color: LifecycleColors.inkSoft,
                        ),
                      );
                    }
                    final known = items.any((item) => item.id == _item);
                    return _dropdown(
                      value: known ? _item : null,
                      hint: 'Pilih pakaian',
                      errorText: _fieldErrors['item'],
                      items: items
                          .map(
                            (item) => DropdownMenuItem<String>(
                              value: item.id,
                              child: Text(item.name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() => _item = value),
                      validator: (value) =>
                          value == null ? 'Pilih pakaian dulu.' : null,
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              LifecycleField(
                label: 'KONDISI',
                child: _dropdown(
                  value: _condition,
                  errorText: _fieldErrors['condition'],
                  items: _choiceItems(LifecycleChoices.conditions),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _condition = value);
                    }
                  },
                ),
              ),
              const SizedBox(height: 16),
              LifecycleField(
                label: 'JENIS KERUSAKAN',
                child: TextFormField(
                  controller: _damage,
                  enabled: !_saving,
                  maxLength: 255,
                  style: LifecycleText.sans(15),
                  decoration: lifecycleInputDecoration(
                    hint: 'Misal: kancing lepas, sobek di lengan',
                    errorText: _fieldErrors['damage_description'],
                  ).copyWith(counterText: ''),
                ),
              ),
              const SizedBox(height: 16),
              LifecycleField(
                label: 'CATATAN',
                child: TextFormField(
                  controller: _notes,
                  enabled: !_saving,
                  minLines: 1,
                  maxLines: 4,
                  style: LifecycleText.sans(15),
                  decoration: lifecycleInputDecoration(
                    hint: 'Opsional',
                    errorText: _fieldErrors['notes'],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              LifecycleField(
                label: 'STATUS TINDAK LANJUT',
                child: _dropdown(
                  value: _status,
                  errorText: _fieldErrors['status'],
                  items: _choiceItems(LifecycleChoices.statuses),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _status = value);
                    }
                  },
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: LifecycleColors.recommendationBox,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Rekomendasi otomatis dari kondisi',
                        style: LifecycleText.sans(13),
                      ),
                    ),
                    RecommendationBadge(
                      recommendation: LifecycleChoices.recommend(_condition),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: LifecycleColors.ink,
                  foregroundColor: LifecycleColors.ivory,
                  minimumSize: const Size.fromHeight(52),
                  shape: const StadiumBorder(),
                ),
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: LifecycleColors.ivory,
                        ),
                      )
                    : Text(
                        'Simpan catatan',
                        style: LifecycleText.sans(
                          15,
                          color: LifecycleColors.ivory,
                          weight: FontWeight.w500,
                        ),
                      ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _saving ? null : () => Navigator.pop(context),
                child: Text(
                  'Batal',
                  style: LifecycleText.sans(
                    14,
                    color: LifecycleColors.inkSoft,
                    weight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
