import 'package:material_ui/material_ui.dart';

import 'package:flutter/services.dart';

import '../../services/carbon_api.dart';
import 'carbon_module_widgets.dart';
import 'carbon_theme.dart';

/// Layar masuk dan daftar. Setelah berhasil, [CarbonApi] memberi tahu pendengarnya
/// (lihat `CarbonFootprintHomePage`) dan layar ini otomatis diganti.
class CarbonLoginPage extends StatefulWidget {
  const CarbonLoginPage({super.key, required this.api});

  final CarbonApi api;

  @override
  State<CarbonLoginPage> createState() => _CarbonLoginPageState();
}

class _CarbonLoginPageState extends State<CarbonLoginPage> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _register = false;
  bool _busy = false;
  bool _showPassword = false;
  String? _formError;
  Map<String, String> _errors = const <String, String>{};

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _toggleMode() {
    setState(() {
      _register = !_register;
      _formError = null;
      _errors = const <String, String>{};
    });
  }

  Future<void> _submit() async {
    final errors = <String, String>{};
    final username = _username.text.trim();
    if (username.isEmpty) errors['username'] = 'Username wajib diisi.';
    if (_password.text.isEmpty) errors['password'] = 'Password wajib diisi.';
    if (_register) {
      if (_password.text.isNotEmpty && _password.text.length < 8) {
        errors['password'] = 'Password minimal 8 karakter.';
      }
      if (_confirm.text != _password.text) {
        errors['password_confirm'] = 'Konfirmasi password tidak sama.';
      }
    }
    if (errors.isNotEmpty) {
      setState(() {
        _errors = errors;
        _formError = null;
      });
      return;
    }

    setState(() {
      _busy = true;
      _errors = const <String, String>{};
      _formError = null;
    });
    try {
      if (_register) {
        await widget.api.register(username, _password.text, _confirm.text);
      } else {
        await widget.api.login(username, _password.text);
      }
      // Berhasil: halaman induk mendengarkan CarbonApi dan menggantikan layar ini.
    } on CarbonApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _errors = e.fields;
        _formError = e.fields.isEmpty ? e.message : null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _register ? 'Create your account.' : 'Welcome back.';
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  border: Border.all(color: CarbonColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('WiseFit', style: CarbonText.display(30)),
                    const SizedBox(height: 28),
                    Text(
                      'CARBON FOOTPRINT',
                      style: CarbonText.eyebrow(color: CarbonColors.inkSoft),
                    ),
                    const SizedBox(height: 8),
                    Text(title, style: CarbonText.display(42)),
                    const SizedBox(height: 28),
                    CarbonField(
                      label: 'Username',
                      controller: _username,
                      errorText: _errors['username'],
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.username],
                      onChanged: (_) => _clear('username'),
                    ),
                    const SizedBox(height: 22),
                    CarbonField(
                      label: 'Password',
                      controller: _password,
                      obscure: !_showPassword,
                      errorText: _errors['password'],
                      textInputAction:
                          _register ? TextInputAction.next : TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onChanged: (_) => _clear('password'),
                      suffix: IconButton(
                        tooltip: _showPassword ? 'Sembunyikan' : 'Tampilkan',
                        icon: Icon(
                          _showPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 20,
                        ),
                        onPressed: () =>
                            setState(() => _showPassword = !_showPassword),
                      ),
                    ),
                    if (_register) ...[
                      const SizedBox(height: 22),
                      CarbonField(
                        label: 'Konfirmasi password',
                        controller: _confirm,
                        obscure: !_showPassword,
                        errorText: _errors['password_confirm'],
                        textInputAction: TextInputAction.done,
                        onChanged: (_) => _clear('password_confirm'),
                      ),
                    ],
                    if (_formError != null) ...[
                      const SizedBox(height: 18),
                      Text(
                        _formError!,
                        style: CarbonText.body(14, color: CarbonColors.clay),
                      ),
                    ],
                    const SizedBox(height: 28),
                    PillButton(
                      label: _register ? 'Daftar' : 'Masuk',
                      loading: _busy,
                      expand: true,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          _register ? 'Sudah punya akun? ' : 'Belum punya akun? ',
                          style: CarbonText.body(14, color: CarbonColors.inkSoft),
                        ),
                        LinkAction(
                          label: _register ? 'Masuk' : 'Daftar',
                          onTap: _busy ? null : _toggleMode,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _clear(String key) {
    if (_errors.containsKey(key) || _formError != null) {
      setState(() {
        _errors = Map<String, String>.of(_errors)..remove(key);
        _formError = null;
      });
    }
  }
}
