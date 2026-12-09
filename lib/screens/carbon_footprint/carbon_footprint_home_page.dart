import 'package:material_ui/material_ui.dart';


import '../../services/carbon_api.dart';
import 'carbon_login_page.dart';
import 'carbon_module_widgets.dart';
import 'carbon_shell.dart';
import 'carbon_theme.dart';

/// Pintu masuk modul Carbon Footprint. Memulihkan sesi, lalu menampilkan layar
/// masuk atau kerangka modul. Buka dari menu dengan:
/// `Navigator.push(context, MaterialPageRoute(builder: (_) => const CarbonFootprintHomePage()))`.
class CarbonFootprintHomePage extends StatefulWidget {
  const CarbonFootprintHomePage({
    super.key,
    this.api,
    this.sessionToken,
    this.onLogout,
  });

  /// Opsional: untuk test atau jika modul lain sudah punya instance [CarbonApi].
  final CarbonApi? api;

  /// Token dari login bersama aplikasi. Jika ada, modul ini tidak meminta login lagi.
  final String? sessionToken;

  /// Dipanggil saat user memilih keluar. Pada aplikasi utama ini mengakhiri
  /// sesi bersama, sehingga semua modul kembali ke layar login.
  final Future<void> Function()? onLogout;

  @override
  State<CarbonFootprintHomePage> createState() => _CarbonFootprintHomePageState();
}

class _CarbonFootprintHomePageState extends State<CarbonFootprintHomePage> {
  late final CarbonApi _api = widget.api ??
      CarbonApi(
        tokenStore: (widget.sessionToken ?? '').isNotEmpty
            ? MemoryTokenStore(widget.sessionToken)
            : null,
      );
  late final bool _ownsApi = widget.api == null;

  @override
  void initState() {
    super.initState();
    if (_api.isRestoring && _api.user == null) _api.restore();
  }

  @override
  void dispose() {
    if (_ownsApi) _api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CarbonThemeScope(
      child: ListenableBuilder(
        listenable: _api,
        builder: (context, _) {
          final user = _api.user;
          if (user != null) {
            return CarbonShell(
              key: ValueKey<int>(user.id),
              api: _api,
              user: user,
              onLogout: widget.onLogout,
            );
          }
          if (_api.isRestoring) {
            return const Scaffold(body: Center(child: CarbonLoading()));
          }
          final error = _api.restoreError;
          if (error != null) {
            return Scaffold(
              body: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: CarbonErrorView(error: error, onRetry: _api.restore),
                  ),
                ),
              ),
            );
          }
          return CarbonLoginPage(api: _api);
        },
      ),
    );
  }
}
