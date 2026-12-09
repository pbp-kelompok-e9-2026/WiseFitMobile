/// Alamat server bersama untuk semua modul.
///
/// Bawaannya server PWS. Untuk server lokal, ganti lewat `--dart-define`, misalnya
/// `--dart-define=API_BASE_URL=http://10.0.2.2:8000` (emulator Android) atau
/// `--dart-define=API_BASE_URL=http://127.0.0.1:8000` (Windows/Chrome).
const String productionApiUrl = 'https://zidan-fauzan-wearwise.pws.cs.ui.ac.id';

String apiBaseUrl() {
  const configured = String.fromEnvironment('API_BASE_URL');
  return configured.isNotEmpty ? configured : productionApiUrl;
}
