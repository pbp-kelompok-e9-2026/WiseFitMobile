import 'package:material_ui/material_ui.dart';

import '../services/worth_to_buy_api.dart';
import '../theme/wisefit_theme.dart';
import '../widgets/module_design.dart';

class SessionLoginScreen extends StatefulWidget {
  const SessionLoginScreen({super.key, required this.api, this.initialError});
  final WorthToBuyApi api;
  final String? initialError;

  @override
  State<SessionLoginScreen> createState() => _SessionLoginScreenState();
}

class _SessionLoginScreenState extends State<SessionLoginScreen> {
  var form = GlobalKey<FormState>();
  final username = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();
  bool registering = false;
  Map<String, String> fieldErrors = {};
  bool busy = false;
  bool obscure = true;
  late String? error = widget.initialError;

  @override
  void dispose() {
    username.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  void toggleMode() {
    if (busy) return;
    FocusScope.of(context).unfocus();
    password.clear();
    confirmPassword.clear();
    setState(() {
      registering = !registering;
      form = GlobalKey<FormState>();
      obscure = true;
      error = null;
      fieldErrors = {};
    });
  }

  void clearError(String field) {
    if (error == null && !fieldErrors.containsKey(field)) return;
    setState(() {
      error = null;
      fieldErrors.remove(field);
    });
  }

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
      fieldErrors = {};
    });
    try {
      if (registering) {
        await widget.api.register(
          username.text,
          password.text,
          confirmPassword.text,
        );
      } else {
        await widget.api.signIn(username.text, password.text);
      }
      if (mounted) {
        password.clear();
        confirmPassword.clear();
      }
    } on ApiException catch (exception) {
      if (mounted) {
        setState(() {
          error = exception.message;
          fieldErrors = exception.fields.map(
            (key, value) => MapEntry(
              key,
              value is List ? value.join('\n') : value.toString(),
            ),
          );
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('WiseFit', style: WiseFitStyle.display(25))),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: AutofillGroup(
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ModuleIntro(
                      label: registering ? 'Akun — Daftar' : 'Akun — Masuk',
                      title: registering
                          ? 'Mulai belanja\nlebih bijak.'
                          : 'Beli lebih bijak.\nPakai lebih lama.',
                      description: registering
                          ? 'Buat akun WiseFit untuk menyimpan analisis pembelianmu.'
                          : 'Masuk dengan akun WiseFit untuk melanjutkan analisis pembelianmu.',
                    ),
                    const SizedBox(height: 28),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('login-username'),
                      controller: username,
                      enabled: !busy,
                      decoration: InputDecoration(
                        labelText: 'Username',
                        errorText: fieldErrors['username'],
                      ),
                      onChanged: (_) => clearError('username'),
                      autofillHints: const [AutofillHints.username],
                      textInputAction: TextInputAction.next,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Isi username.'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const ValueKey('login-password'),
                      controller: password,
                      enabled: !busy,
                      obscureText: obscure,
                      autofillHints: [
                        registering
                            ? AutofillHints.newPassword
                            : AutofillHints.password,
                      ],
                      textInputAction: registering
                          ? TextInputAction.next
                          : TextInputAction.done,
                      onFieldSubmitted: registering ? null : (_) => submit(),
                      onChanged: (_) => clearError('password'),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        helperText: registering
                            ? 'Gunakan minimal 8 karakter.'
                            : null,
                        errorText: fieldErrors['password'],
                        suffixIcon: IconButton(
                          tooltip: obscure
                              ? 'Tampilkan password'
                              : 'Sembunyikan password',
                          onPressed: busy
                              ? null
                              : () => setState(() {
                                  obscure = !obscure;
                                }),
                          icon: Icon(
                            obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Isi password.';
                        }
                        if (registering && value.length < 8) {
                          return 'Password minimal 8 karakter.';
                        }
                        return null;
                      },
                    ),
                    if (registering) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const ValueKey('register-password-confirm'),
                        controller: confirmPassword,
                        enabled: !busy,
                        obscureText: obscure,
                        autofillHints: const [AutofillHints.newPassword],
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => submit(),
                        onChanged: (_) => clearError('password_confirm'),
                        decoration: InputDecoration(
                          labelText: 'Konfirmasi password',
                          errorText: fieldErrors['password_confirm'],
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Ulangi password.';
                          }
                          return value == password.text
                              ? null
                              : 'Konfirmasi password tidak sama.';
                        },
                      ),
                    ],
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 20),
                        child: Text(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: busy ? null : submit,
                      child: Text(
                        busy
                            ? 'Memproses…'
                            : (registering ? 'Daftar' : 'Masuk'),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      registering ? 'Sudah punya akun?' : 'Belum punya akun?',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: busy ? null : toggleMode,
                      child: Text(
                        registering ? 'Kembali ke login' : 'Daftar akun',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
