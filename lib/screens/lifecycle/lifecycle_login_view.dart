import 'package:material_ui/material_ui.dart';

import 'package:wisefit_mobile/screens/lifecycle/lifecycle_theme.dart';
import 'package:wisefit_mobile/screens/lifecycle/lifecycle_widgets.dart';
import 'package:wisefit_mobile/services/lifecycle_api.dart';

/// Form login singkat untuk Modul Lifecycle, dipakai selama aplikasi belum
/// punya halaman login bersama. Setelah berhasil, [LifecycleApi] memberi tahu
/// pendengarnya dan halaman Lifecycle otomatis berganti ke daftar catatan.
class LifecycleLoginView extends StatefulWidget {
  const LifecycleLoginView({required this.api, super.key});

  final LifecycleApi api;

  @override
  State<LifecycleLoginView> createState() => _LifecycleLoginViewState();
}

class _LifecycleLoginViewState extends State<LifecycleLoginView> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.login(_username.text.trim(), _password.text);
    } on LifecycleApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
      children: [
        Text('05 — AFTER THE PURCHASE', style: LifecycleText.caps(11)),
        const SizedBox(height: 18),
        Text('Masuk dulu, ya.', style: LifecycleText.serif(40)),
        const SizedBox(height: 18),
        Text(
          'Riwayat kondisi pakaian tersimpan di akun WiseFit-mu. '
          'Login untuk melihat dan mencatatnya.',
          style: LifecycleText.sans(
            15,
            color: LifecycleColors.inkSoft,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LifecycleField(
                label: 'USERNAME',
                child: TextFormField(
                  controller: _username,
                  style: LifecycleText.sans(15),
                  textInputAction: TextInputAction.next,
                  decoration: lifecycleInputDecoration(hint: 'Username'),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Username wajib diisi.'
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              LifecycleField(
                label: 'PASSWORD',
                child: TextFormField(
                  controller: _password,
                  obscureText: true,
                  style: LifecycleText.sans(15),
                  decoration: lifecycleInputDecoration(hint: 'Password'),
                  onFieldSubmitted: (_) => _submit(),
                  validator: (value) => (value == null || value.isEmpty)
                      ? 'Password wajib diisi.'
                      : null,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  style: LifecycleText.sans(
                    13,
                    color: LifecycleColors.repairText,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: LifecycleColors.ink,
                  foregroundColor: LifecycleColors.ivory,
                  minimumSize: const Size.fromHeight(52),
                  shape: const StadiumBorder(),
                ),
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: LifecycleColors.ivory,
                        ),
                      )
                    : Text(
                        'Masuk',
                        style: LifecycleText.sans(
                          15,
                          color: LifecycleColors.ivory,
                          weight: FontWeight.w500,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
