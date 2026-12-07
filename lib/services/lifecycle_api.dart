import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:wisefit_mobile/models/lifecycle.dart';

/// Error dari API Lifecycle, sudah dalam bentuk pesan yang ramah pengguna.
class LifecycleApiException implements Exception {
  const LifecycleApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  final String message;
  final int? statusCode;

  /// Pesan per field dari error validasi, misalnya `{'item': '...'}`.
  final Map<String, String> fieldErrors;

  @override
  String toString() => message;
}

/// Klien HTTP untuk Modul 4 Lifecycle.
///
/// Memakai token dari `/api/auth/login/` (header `Authorization: Token ...`)
/// dan format error kelompok `{success, code, message, errors}`.
class LifecycleApi extends ChangeNotifier {
  LifecycleApi({String? baseUrl, http.Client? client, String? token})
    : baseUrl = (baseUrl ?? _defaultBaseUrl()).replaceAll(RegExp(r'/+$'), ''),
      _client = client ?? http.Client(),
      _token = (token == null || token.isEmpty) ? null : token;

  static const _records = '/api/lifecycle/records/';

  final String baseUrl;
  final http.Client _client;
  String? _token;
  String? _username;

  String? get token => _token;
  String? get username => _username;
  bool get isLoggedIn => _token != null;

  static String _defaultBaseUrl() {
    const configured = String.fromEnvironment('API_BASE_URL');
    if (configured.isNotEmpty) {
      return configured;
    }
    return !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8000'
        : 'http://127.0.0.1:8000';
  }

  /// Login dan menyimpan token untuk request berikutnya.
  Future<void> login(String username, String password) async {
    final data = await _send(
      'POST',
      '/api/auth/login/',
      body: {'username': username, 'password': password},
      withToken: false,
    ) as Map<String, dynamic>;
    _token = data['token'] as String?;
    final user = data['user'];
    _username = user is Map<String, dynamic>
        ? user['username'] as String?
        : username;
    notifyListeners();
  }

  /// Mencabut token di server lalu menghapus sesi lokal.
  Future<void> logout() async {
    try {
      if (_token != null) {
        await _send('POST', '/api/auth/logout/');
      }
    } on LifecycleApiException {
      // Sesi lokal tetap dihapus walaupun server gagal dihubungi.
    } finally {
      _token = null;
      _username = null;
      notifyListeners();
    }
  }

  /// Daftar catatan kondisi; [recommendation] opsional untuk filter.
  Future<List<ConditionRecord>> records({String? recommendation}) async {
    final query = {
      'page_size': '100',
      if (recommendation != null && recommendation.isNotEmpty)
        'recommendation': recommendation,
    };
    final data = await _send(
      'GET',
      '$_records?${Uri(queryParameters: query).query}',
    );
    final results = data is Map<String, dynamic>
        ? data['results'] as List<dynamic>
        : data as List<dynamic>;
    return results
        .map((item) => ConditionRecord.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<ConditionRecord> createRecord(ConditionRecordInput input) async {
    final data = await _send('POST', _records, body: input.toJson());
    return ConditionRecord.fromJson(data as Map<String, dynamic>);
  }

  Future<ConditionRecord> updateRecord(
    String id,
    Map<String, dynamic> fields,
  ) async {
    final data = await _send('PATCH', '$_records$id/', body: fields);
    return ConditionRecord.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteRecord(String id) async {
    await _send('DELETE', '$_records$id/');
  }

  /// Pakaian milik pengguna dari modul Wardrobe, untuk dropdown formulir.
  Future<List<ClothingOption>> clothingItems() async {
    final data = await _send('GET', '/api/wardrobe/');
    final results = data is Map<String, dynamic>
        ? data['results'] as List<dynamic>
        : data as List<dynamic>;
    return results
        .map((item) => ClothingOption.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool withToken = true,
  }) async {
    if (withToken && _token == null) {
      throw const LifecycleApiException(
        'Silakan login terlebih dahulu.',
        statusCode: 401,
      );
    }
    final request = http.Request(method, Uri.parse('$baseUrl$path'));
    request.headers['Accept'] = 'application/json';
    if (withToken) {
      request.headers['Authorization'] = 'Token $_token';
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=UTF-8';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 30));
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const LifecycleApiException(
        'Server belum merespons. Coba lagi sebentar.',
      );
    } on http.ClientException {
      throw const LifecycleApiException(
        'Tidak dapat terhubung ke server. Pastikan server Django berjalan.',
      );
    }

    if (response.statusCode == 204) {
      return null;
    }
    dynamic data;
    if (response.bodyBytes.isNotEmpty) {
      try {
        data = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        data = null;
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    if (response.statusCode == 401 && withToken) {
      // Token sudah tidak berlaku: hapus sesi supaya halaman kembali ke login.
      _token = null;
      _username = null;
      notifyListeners();
    }
    throw _errorFrom(response.statusCode, data);
  }

  LifecycleApiException _errorFrom(int statusCode, dynamic data) {
    var message = 'Permintaan gagal ($statusCode).';
    final fieldErrors = <String, String>{};
    if (data is Map<String, dynamic>) {
      final serverMessage = data['message'] ?? data['detail'];
      if (serverMessage != null) {
        message = serverMessage.toString();
      }
      final errors = data['errors'];
      if (errors is Map<String, dynamic>) {
        errors.forEach((field, value) {
          final text = value is List && value.isNotEmpty
              ? value.first.toString()
              : value.toString();
          fieldErrors[field] = text;
        });
        final general = fieldErrors['non_field_errors'];
        if (general != null) {
          message = general;
        }
      }
    }
    return LifecycleApiException(
      message,
      statusCode: statusCode,
      fieldErrors: fieldErrors,
    );
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }
}
