import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../models/carbon.dart';

/// Error dari API. Backend memakai satu format untuk semua error:
/// `{"success": false, "code": "...", "message": "...", "errors": {...}}`.
class CarbonApiException implements Exception {
  const CarbonApiException(
    this.message, {
    this.code,
    this.statusCode,
    this.fields = const <String, String>{},
  });

  /// Pesan yang aman ditampilkan ke user.
  final String message;

  /// Misalnya `validation_error`, `not_authenticated`, `permission_denied`, `throttled`.
  final String? code;
  final int? statusCode;

  /// Error per field (`{"weight_kg": "Pastikan nilai ini lebih besar dari 0."}`).
  final Map<String, String> fields;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;

  @override
  String toString() => message;
}

/// Tempat token disimpan. Bisa diganti saat test.
abstract class TokenStore {
  Future<String?> read();
  Future<void> write(String? token);
}

class SecureTokenStore implements TokenStore {
  const SecureTokenStore();

  static const _key = 'wisefit_auth_token';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      return null; // penyimpanan tidak tersedia: anggap belum login
    }
  }

  @override
  Future<void> write(String? token) async {
    try {
      if (token == null) {
        await _storage.delete(key: _key);
      } else {
        await _storage.write(key: _key, value: token);
      }
    } catch (_) {
      // Gagal menyimpan token tidak boleh membuat aplikasi error.
    }
  }
}

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this._token]);
  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String? token) async {
    _token = token;
  }
}

/// Klien REST API untuk modul Carbon Footprint dan autentikasi token.
///
/// Alamat server: `--dart-define=API_BASE_URL=http://10.0.2.2:8000` untuk server lokal
/// dari emulator Android. Tanpa itu, dipakai server deployment di PWS.
class CarbonApi extends ChangeNotifier {
  CarbonApi({String? baseUrl, http.Client? client, TokenStore? tokenStore})
      : baseUrl = (baseUrl ?? _defaultBaseUrl()).replaceAll(RegExp(r'/+$'), ''),
        _client = client ?? http.Client(),
        _store = tokenStore ?? const SecureTokenStore();

  static const String productionUrl =
      'https://zidan-fauzan-wearwise.pws.cs.ui.ac.id';

  static String _defaultBaseUrl() {
    const configured = String.fromEnvironment('API_BASE_URL');
    return configured.isNotEmpty ? configured : productionUrl;
  }

  final String baseUrl;
  final http.Client _client;
  final TokenStore _store;

  String? _token;
  bool _disposed = false;
  CarbonOptions? _options;

  /// User yang sedang login (null kalau belum login).
  CarbonUser? user;

  /// True sampai pengecekan token tersimpan selesai.
  bool isRestoring = true;

  /// Terisi kalau pengecekan token gagal karena jaringan (bukan karena token salah).
  CarbonApiException? restoreError;

  bool get isLoggedIn => user != null;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  // ------------------------------------------------------------ autentikasi

  /// Membaca token tersimpan lalu memverifikasinya ke `/api/auth/me/`.
  Future<void> restore() async {
    isRestoring = true;
    restoreError = null;
    _notify();
    try {
      final saved = await _store.read();
      if (saved != null && saved.isNotEmpty) {
        _token = saved;
        final data = await _send('GET', '/api/auth/me/') as CarbonJson;
        user = CarbonUser.fromJson(data);
      }
    } on CarbonApiException catch (e) {
      // 401 sudah membersihkan sesi di _send. Selain itu (jaringan), token dipertahankan.
      if (!e.isUnauthorized) restoreError = e;
    } finally {
      isRestoring = false;
      _notify();
    }
  }

  Future<CarbonUser> login(String username, String password) async {
    final data = await _send(
      'POST',
      '/api/auth/login/',
      body: {'username': username.trim(), 'password': password},
      auth: false,
    ) as CarbonJson;
    return _startSession(data);
  }

  Future<CarbonUser> register(
    String username,
    String password,
    String passwordConfirm,
  ) async {
    final data = await _send(
      'POST',
      '/api/auth/register/',
      body: {
        'username': username.trim(),
        'password': password,
        'password_confirm': passwordConfirm,
      },
      auth: false,
    ) as CarbonJson;
    return _startSession(data);
  }

  Future<void> logout() async {
    try {
      await _send('POST', '/api/auth/logout/', dropSessionOn401: false);
    } on CarbonApiException {
      // Token tetap dibuang di perangkat walau server tidak terjangkau.
    }
    await _clearSession();
  }

  Future<CarbonUser> _startSession(CarbonJson data) async {
    final token = data['token'];
    final userJson = data['user'];
    if (token is! String || userJson is! Map<String, dynamic>) {
      throw const CarbonApiException('Respons login tidak lengkap.');
    }
    _token = token;
    await _store.write(token);
    final loggedIn = CarbonUser.fromJson(userJson);
    user = loggedIn;
    restoreError = null;
    _notify();
    return loggedIn;
  }

  Future<void> _clearSession() async {
    _token = null;
    user = null;
    _options = null;
    await _store.write(null);
    _notify();
  }

  // -------------------------------------------------------------- Carbon API

  /// Pilihan dropdown. Disimpan di memori supaya tidak diminta berulang kali.
  Future<CarbonOptions> options({bool refresh = false}) async {
    final cached = _options;
    if (cached != null && !refresh) return cached;
    final data = await _send('GET', '/api/carbon/options/') as CarbonJson;
    final fresh = CarbonOptions.fromJson(data);
    _options = fresh;
    return fresh;
  }

  Future<NumbersData> numbers({int? itemId}) async {
    final data = await _send(
      'GET',
      '/api/carbon/numbers/',
      query: itemId == null ? null : {'item': '$itemId'},
    ) as CarbonJson;
    return NumbersData.fromJson(data);
  }

  Future<CarbonPage<CarbonEstimate>> estimates({
    int page = 1,
    int pageSize = 10,
    String query = '',
    String material = '',
    String sort = 'newest',
  }) async {
    final params = <String, String>{
      'page': '$page',
      'page_size': '$pageSize',
      'sort': sort,
    };
    if (query.trim().isNotEmpty) params['q'] = query.trim();
    if (material.isNotEmpty) params['material'] = material;
    final data =
        await _send('GET', '/api/carbon/estimates/', query: params) as CarbonJson;
    return CarbonPage.fromJson(data, CarbonEstimate.fromJson);
  }

  Future<CarbonEstimate> createEstimate(CarbonJson values) async {
    final data =
        await _send('POST', '/api/carbon/estimates/', body: values) as CarbonJson;
    return CarbonEstimate.fromJson(data);
  }

  Future<CarbonEstimate> updateEstimate(int id, CarbonJson values) async {
    final data = await _send('PATCH', '/api/carbon/estimates/$id/', body: values)
        as CarbonJson;
    return CarbonEstimate.fromJson(data);
  }

  Future<void> deleteEstimate(int id) async {
    await _send('DELETE', '/api/carbon/estimates/$id/');
  }

  Future<CarbonPreview> preview(CarbonJson values) async {
    final data = await _send('POST', '/api/carbon/estimates/preview/',
        body: values) as CarbonJson;
    return CarbonPreview.fromJson(data);
  }

  Future<CarbonAnalysis> analysis({
    String material = '',
    String category = '',
    String source = '',
  }) async {
    final params = <String, String>{
      if (material.isNotEmpty) 'material': material,
      if (category.isNotEmpty) 'category': category,
      if (source.isNotEmpty) 'source': source,
    };
    final data = await _send('GET', '/api/carbon/analyzer/analysis/',
        query: params) as CarbonJson;
    return CarbonAnalysis.fromJson(data);
  }

  Future<CarbonFactors> factors() async {
    final data = await _send('GET', '/api/carbon/analyzer/factors/') as CarbonJson;
    return CarbonFactors.fromJson(data);
  }

  Future<CarbonFactors> saveFactors({
    required Map<String, double> materials,
    required Map<String, double> categories,
    required bool recalculate,
  }) async {
    final data = await _send('PUT', '/api/carbon/analyzer/factors/', body: {
      'materials': materials,
      'categories': categories,
      'recalculate': recalculate,
    }) as CarbonJson;
    _options = null; // berat default kategori bisa ikut berubah
    return CarbonFactors.fromJson(data);
  }

  Future<CarbonFactors> resetFactors() async {
    final data =
        await _send('POST', '/api/carbon/analyzer/factors/reset/') as CarbonJson;
    _options = null;
    return CarbonFactors.fromJson(data);
  }

  // ---------------------------------------------------------------- inti HTTP

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool auth = true,
    bool dropSessionOn401 = true,
  }) async {
    var uri = Uri.parse('$baseUrl$path');
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: query);
    }
    final request = http.Request(method, uri);
    request.headers['Accept'] = 'application/json';
    if (auth && _token != null) {
      request.headers['Authorization'] = 'Token $_token';
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    http.Response response;
    try {
      final streamed =
          await _client.send(request).timeout(const Duration(seconds: 30));
      response = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const CarbonApiException('Server belum merespons. Coba lagi sebentar.');
    } on http.ClientException {
      throw const CarbonApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet kamu.',
      );
    } on Exception {
      throw const CarbonApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet kamu.',
      );
    }

    final ok = response.statusCode >= 200 && response.statusCode < 300;
    dynamic data;
    if (response.bodyBytes.isNotEmpty) {
      try {
        data = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        data = null;
        if (ok) {
          throw const CarbonApiException(
            'Respons server tidak valid. Coba lagi nanti.',
          );
        }
      }
    }
    if (ok) return data;

    if (response.statusCode == 401 && auth && dropSessionOn401) {
      await _clearSession();
    }
    throw _toException(response.statusCode, data);
  }

  CarbonApiException _toException(int status, dynamic data) {
    String? message;
    String? code;
    var fields = const <String, String>{};
    if (data is Map<String, dynamic>) {
      final m = data['message'];
      if (m is String && m.isNotEmpty) message = m;
      final c = data['code'];
      if (c is String) code = c;
      fields = _flattenErrors(data['errors']);
    }
    message ??= switch (status) {
      401 => 'Sesi kamu berakhir. Silakan login lagi.',
      403 => 'Kamu tidak punya izin untuk membuka ini.',
      404 => 'Data tidak ditemukan.',
      429 => 'Terlalu banyak permintaan. Coba lagi sebentar.',
      >= 500 => 'Terjadi kesalahan pada server.',
      _ => 'Permintaan tidak dapat diproses.',
    };
    return CarbonApiException(
      message,
      code: code,
      statusCode: status,
      fields: fields,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _client.close();
    super.dispose();
  }
}

Map<String, String> _flattenErrors(Object? errors) {
  final out = <String, String>{};
  if (errors is Map) {
    errors.forEach((key, value) {
      final text = _errorText(value);
      if (text.isNotEmpty) out[key.toString()] = text;
    });
  }
  return out;
}

String _errorText(Object? value) {
  if (value is String) return value;
  if (value is List) {
    return value.map(_errorText).where((t) => t.isNotEmpty).join(' ');
  }
  if (value is Map) {
    return value.entries
        .map((e) => '${e.key}: ${_errorText(e.value)}')
        .join(' ');
  }
  return '';
}
