import 'package:material_ui/material_ui.dart';

import 'package:wisefit_mobile/services/dashboard_api.dart';
import 'package:wisefit_mobile/screens/dashboard_page.dart';

/// Entry point Modul 5 Dashboard, Profile & Eco Challenge.
///
/// Menerima [sessionToken] dari sesi login bersama (`WorthToBuyApi`).
/// Kalau token kosong, halaman menampilkan pesan bahwa sesi belum aktif
/// (bukan form login kedua, karena login utama ada di `SessionLoginScreen`).
class DashboardMain extends StatefulWidget {
  const DashboardMain({super.key, required this.sessionToken});

  final String? sessionToken;

  @override
  State<DashboardMain> createState() => _DashboardMainState();
}

class _DashboardMainState extends State<DashboardMain> {
  late DashboardApi _api;
  late String? _token;

  @override
  void initState() {
    super.initState();
    _token = widget.sessionToken;
    _api = DashboardApi(token: _token);
  }

  @override
  void didUpdateWidget(covariant DashboardMain oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sessionToken != widget.sessionToken) {
      _api.dispose();
      _token = widget.sessionToken;
      _api = DashboardApi(token: _token);
    }
  }

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_token == null || _token!.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('MY DASHBOARD')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Sesi login belum aktif. Masuk dulu lewat halaman login WiseFit.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    return DashboardPage(api: _api);
  }
}