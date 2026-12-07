import 'package:material_ui/material_ui.dart';

import 'package:wisefit_mobile/screens/lifecycle_page.dart';

/// Entry point khusus untuk menjalankan Modul 4 (Lifecycle) sendirian:
/// `flutter run -d chrome -t lib/lifecycle_main.dart`.
void main() => runApp(const LifecycleApp());

class LifecycleApp extends StatelessWidget {
  const LifecycleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WiseFit · Lifecycle',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF4EFE6),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF626947),
          surface: const Color(0xFFF4EFE6),
        ),
      ),
      home: const LifecyclePage(),
    );
  }
}
