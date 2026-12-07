import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'services/worth_to_buy_api.dart';
import 'screens/worth_to_buy_screen.dart';
import 'screens/session_login_screen.dart';
import 'theme/wisefit_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  WiseFitStyle.registerFontLicenses();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.api});
  final WorthToBuyApi? api;
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final WorthToBuyApi api = widget.api ?? WorthToBuyApi();
  late final Future<void> sessionReady = api.restoreSession();
  GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  int? navigatorUserId;
  @override
  void dispose() {
    if (widget.api == null) api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: api,
    builder: (context, _) {
      if (navigatorUserId != api.user?.id) {
        navigatorUserId = api.user?.id;
        navigatorKey = GlobalKey<NavigatorState>();
      }
      return MaterialApp(
        navigatorKey: navigatorKey,
        title: 'WiseFit',
        debugShowCheckedModeBanner: false,
        theme: WiseFitStyle.theme(),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('id'), Locale('en')],
        home: FutureBuilder<void>(
          future: sessionReady,
          builder: (context, snapshot) {
            if (api.hasSession) return WorthToBuyScreen(api: api);
            if (snapshot.connectionState != ConnectionState.done) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            return SessionLoginScreen(
              api: api,
              initialError: snapshot.hasError
                  ? snapshot.error.toString()
                  : null,
            );
          },
        ),
      );
    },
  );
}
