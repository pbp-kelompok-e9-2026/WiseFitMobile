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
  final form = GlobalKey<FormState>();
  final username = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  bool obscure = true;
  late String? error = widget.initialError;

  @override
  void dispose() {
    username.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.api.signIn(username.text, password.text);
      if (mounted) password.clear();
    } on ApiException catch (exception) {
      if (mounted) {
        setState(() {
          error = exception.message;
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
                    const ModuleIntro(
                      label: 'Akun — Masuk',
                      title: 'Beli lebih bijak.\nPakai lebih lama.',
                      description: 'Masuk dengan akun WiseFit untuk melanjutkan analisis pembelianmu.',
                    ),
                    const SizedBox(height: 28),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('login-username'),
                      controller: username,
                      enabled: !busy,
                      decoration: const InputDecoration(labelText: 'Username'),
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
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => submit(),
                      decoration: InputDecoration(
                        labelText: 'Password',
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
                      validator: (value) => value == null || value.isEmpty
                          ? 'Isi password.'
                          : null,
                    ),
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
                      child: Text(busy ? 'Memproses…' : 'Masuk'),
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
