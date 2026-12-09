import 'package:material_ui/material_ui.dart';

import 'package:wisefit_mobile/models/dashboard.dart';
import 'package:wisefit_mobile/services/dashboard_api.dart';
import 'package:wisefit_mobile/theme/wisefit_theme.dart';

class EcoChallengeFormScreen extends StatefulWidget {
  const EcoChallengeFormScreen({super.key, required this.api});

  final DashboardApi api;

  @override
  State<EcoChallengeFormScreen> createState() => _EcoChallengeFormScreenState();
}

class _EcoChallengeFormScreenState extends State<EcoChallengeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _target = TextEditingController(text: '30');
  final _start = TextEditingController();
  final _end = TextEditingController();
  String _unit = 'wears';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _target.dispose();
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) {
      controller.text =
          '${picked.year.toString().padLeft(4, '0')}-'
          '${picked.month.toString().padLeft(2, '0')}-'
          '${picked.day.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final created = await widget.api.createChallenge(
        EcoChallengeInput(
          title: _title.text.trim(),
          description: _description.text.trim(),
          target: int.parse(_target.text.trim()),
          unit: _unit,
          startDate: _start.text.trim(),
          endDate: _end.text.trim(),
        ),
      );
      if (mounted) Navigator.pop(context, created);
    } on DashboardApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Buat Eco Challenge')),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              TextFormField(
                controller: _title,
                enabled: !_busy,
                decoration: const InputDecoration(labelText: 'Judul'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Wajib diisi.' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _description,
                enabled: !_busy,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi (opsional)',
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _target,
                enabled: !_busy,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Target'),
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  if (n == null || n <= 0) return 'Angka > 0.';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _unit,
                decoration: const InputDecoration(labelText: 'Satuan'),
                items: challengeUnits
                    .map(
                      (u) => DropdownMenuItem(
                        value: u.value,
                        child: Text(u.label),
                      ),
                    )
                    .toList(),
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _unit = v ?? 'wears'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _start,
                readOnly: true,
                enabled: !_busy,
                decoration: const InputDecoration(
                  labelText: 'Tanggal mulai (YYYY-MM-DD)',
                ),
                onTap: () => _pickDate(_start),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Pilih tanggal.' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _end,
                readOnly: true,
                enabled: !_busy,
                decoration: const InputDecoration(
                  labelText: 'Tanggal selesai (YYYY-MM-DD)',
                ),
                onTap: () => _pickDate(_end),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Pilih tanggal.';
                  if (_start.text.isNotEmpty && v.compareTo(_start.text) < 0) {
                    return 'Harus setelah tanggal mulai.';
                  }
                  return null;
                },
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: Text(_busy ? 'Menyimpan…' : 'Simpan challenge'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}