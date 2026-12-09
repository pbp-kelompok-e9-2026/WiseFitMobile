import 'package:material_ui/material_ui.dart';

import 'package:wisefit_mobile/models/dashboard.dart';
import 'package:wisefit_mobile/services/dashboard_api.dart';
import 'package:wisefit_mobile/theme/wisefit_theme.dart';

class DashboardFormScreen extends StatefulWidget {
  const DashboardFormScreen({
    super.key,
    required this.api,
    required this.initial,
  });

  final DashboardApi api;
  final UserProfile initial;

  @override
  State<DashboardFormScreen> createState() => _DashboardFormScreenState();
}

class _DashboardFormScreenState extends State<DashboardFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  bool _busy = false;
  Map<String, String> _fieldErrors = const {};
  String? _error;

  @override
  void initState() {
    super.initState();
    _firstName = TextEditingController(text: widget.initial.firstName);
    _lastName = TextEditingController(text: widget.initial.lastName);
    _email = TextEditingController(text: widget.initial.email);
    _phone = TextEditingController(text: widget.initial.phone);
    _address = TextEditingController(text: widget.initial.address);
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _error = null;
      _fieldErrors = const {};
    });
    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);
    try {
      final updated = await widget.api.updateProfile(
        ProfileInput(
          firstName: _firstName.text.trim(),
          lastName: _lastName.text.trim(),
          email: _email.text.trim(),
          phone: _phone.text.trim(),
          address: _address.text.trim(),
        ),
      );
      if (mounted) Navigator.pop(context, updated);
    } on DashboardApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _fieldErrors = error.fieldErrors;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _fieldError(String name) => _fieldErrors[name];

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Edit Profil')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text('Data akun', style: WiseFitStyle.display(26)),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _firstName,
                    enabled: !_busy,
                    decoration: InputDecoration(
                      labelText: 'Nama depan',
                      errorText: _fieldError('first_name'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _lastName,
                    enabled: !_busy,
                    decoration: InputDecoration(
                      labelText: 'Nama belakang',
                      errorText: _fieldError('last_name'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _email,
                    enabled: !_busy,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Email',
                      errorText: _fieldError('email'),
                    ),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return null;
                      final uri = Uri.tryParse('mailto:$text');
                      if (uri == null || !text.contains('@')) {
                        return 'Email tidak valid.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  Text('Kontak', style: WiseFitStyle.display(26)),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phone,
                    enabled: !_busy,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Nomor telepon',
                      errorText: _fieldError('phone'),
                    ),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return null;
                      final ok = RegExp(r'^\+?[0-9 ()-]{7,20}$').hasMatch(text);
                      return ok ? null : 'Gunakan angka, spasi, dan + opsional.';
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _address,
                    enabled: !_busy,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Alamat',
                      errorText: _fieldError('address'),
                    ),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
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
                    child: Text(_busy ? 'Menyimpan…' : 'Simpan perubahan'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}