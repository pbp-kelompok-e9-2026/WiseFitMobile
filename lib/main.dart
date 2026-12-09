import 'package:material_ui/material_ui.dart';

import 'screens/menu.dart';
import 'screens/worth_to_buy_screen.dart';
import 'screens/session_login_screen.dart';
import 'services/carbon_api.dart' show SecureTokenStore, TokenStore;
import 'services/worth_to_buy_api.dart';
import 'theme/wisefit_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  WiseFitStyle.registerFontLicenses();
  // Aplikasi sebenarnya membuka menu utama setelah login.
  runApp(MyApp(homeBuilder: (api) => MainMenu(api: api)));
}

/// Aplikasi utama. Login dilakukan sekali di [SessionLoginScreen]; token
/// disimpan aman di perangkat dan dibagikan ke semua modul lewat [MainMenu].
class MyApp extends StatefulWidget {
  const MyApp({super.key, this.api, this.tokenStore, this.homeBuilder});

  /// Untuk test: klien API yang sudah jadi.
  final WorthToBuyApi? api;

  /// Penyimpanan token. Bawaannya penyimpanan aman perangkat. Jika [api]
  /// diberikan tanpa [tokenStore], token tidak disimpan.
  final TokenStore? tokenStore;

  /// Layar setelah login. Bawaannya [WorthToBuyScreen] (dipakai test modul itu);
  /// `main()` memakai [MainMenu] agar semua modul terjangkau.
  final Widget Function(WorthToBuyApi api)? homeBuilder;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  WorthToBuyApi? _api;
  TokenStore? _store;
  late final Future<void> _boot = _start();
  GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  int? _navigatorUserId;
  Object? _restoreError;

  Future<void> _start() async {
    final injected = widget.api;
    _store = widget.tokenStore ??
        (injected == null ? const SecureTokenStore() : null);

    String? saved;
    try {
      saved = await _store?.read();
    } catch (_) {
      saved = null; // penyimpanan tidak bisa dibaca: lanjut sebagai belum login
    }

    final api = injected ?? WorthToBuyApi(sessionToken: saved);
    _api = api;
    api.addListener(_persistToken);
    try {
      await api.restoreSession();
    } on ApiException catch (e) {
      _restoreError = e.message;
    }
  }

  /// Menyimpan token setiap kali sesi berubah (login, keluar, atau 401).
  void _persistToken() {
    final store = _store;
    final api = _api;
    if (store == null || api == null) return;
    store.write(api.sessionToken).catchError((Object _) {});
  }

  @override
  void dispose() {
    _api?.removeListener(_persistToken);
    if (widget.api == null) _api?.dispose();
    super.dispose();
  }

  MaterialApp _app({required Widget home, GlobalKey<NavigatorState>? key}) =>
      MaterialApp(
        navigatorKey: key,
        title: 'WiseFit',
        debugShowCheckedModeBanner: false,
        theme: WiseFitStyle.theme(),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('id'), Locale('en')],
        home: home,
      );

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
        future: _boot,
        builder: (context, snapshot) {
          final api = _api;
          if (snapshot.connectionState != ConnectionState.done || api == null) {
            return _app(
              home: const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              ),
            );
          }
          return ListenableBuilder(
            listenable: api,
            builder: (context, _) {
              // Navigator baru setiap akun berganti, agar halaman yang
              // terbuka dari akun sebelumnya tidak tertinggal.
              if (_navigatorUserId != api.user?.id) {
                _navigatorUserId = api.user?.id;
                _navigatorKey = GlobalKey<NavigatorState>();
              }
              return _app(
                key: _navigatorKey,
                home: api.hasSession
                    ? (widget.homeBuilder?.call(api) ??
                        WorthToBuyScreen(api: api))
                    : SessionLoginScreen(
                        api: api,
                        initialError: _restoreError?.toString(),
                      ),
              );
            },
          );
        },
      );
}