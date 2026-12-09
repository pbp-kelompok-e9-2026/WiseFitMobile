import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:wisefit_mobile/models/dashboard.dart';
import 'api_config.dart';

/// Error dari API Dashboard, pesan siap tampil ke user.
class DashboardApiException implements Exception {
  const DashboardApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;

  @override
  String toString() => message;
}

/// Klien HTTP Modul 5 Dashboard, Profile & Eco Challenge.
///
/// Token diambil dari sesi bersama (hasil login `WorthToBuyApi`), jadi user
/// cukup login sekali. Format error mengikuti `{success, code, message, errors}`.
class DashboardApi extends ChangeNotifier {
  DashboardApi({String? baseUrl, http.Client? client, String? token})
    : baseUrl = (baseUrl ?? _defaultBaseUrl()).replaceAll(RegExp(r'/+$'), ''),
      _client = client ?? http.Client(),
      _token = (token == null || token.isEmpty) ? null : token;

  static const _summary = '/api/dashboard/summary/';
  static const _profile = '/api/dashboard/profile/detail/';
  static const _challenges = '/api/dashboard/challenges/';

  final String baseUrl;
  final http.Client _client;
  String? _token;

  String? get token => _token;
  bool get isLoggedIn => _token != null;

  static String _defaultBaseUrl() => apiBaseUrl();

  // --- READ ---
  Future<DashboardSummary> summary() async {
    final data = await _send('GET', _summary) as Json;
    return DashboardSummary.fromJson(data);
  }

  Future<UserProfile> profile() async {
    final data = await _send('GET', _profile) as Json;
    return UserProfile.fromJson(data);
  }
  
  Future<List<EcoChallenge>> challenges({bool joinedOnly = false}) async {
    final query = joinedOnly ? '?joined=1' : '';
    final data = await _send('GET', '$_challenges$query');
    final list = data is List ? data : (data as Json)['results'] as List;
    return list
        .map((e) => EcoChallenge.fromJson(e as Json))
        .where((c) => !joinedOnly || c.joined)
        .toList(growable: false);
  }

  // --- WRITE ---
  Future<UserProfile> updateProfile(ProfileInput input) async {
    final data = await _send('PATCH', _profile, body: input.toJson()) as Json;
    final payload = (data['data'] as Json?) ?? data;
    return UserProfile.fromJson(payload);
  }

    Future<void> deleteAccount(String password) async {
    await _send(
      'DELETE',
      '/api/dashboard/profile/delete/',
      body: {'password': password},
    );
  }

  Future<EcoChallenge> createChallenge(EcoChallengeInput input) async {
    final data = await _send('POST', _challenges, body: input.toJson()) as Json;
    return EcoChallenge.fromJson(data);
  }

  Future<EcoChallenge> joinChallenge(int id) async {
    final data = await _send('POST', '$_challenges$id/join/') as Json;
    return EcoChallenge.fromJson(data);
  }

  Future<EcoChallenge> updateProgress(int id, int progress) async {
    final data = await _send(
      'PATCH',
      '$_challenges$id/progress/',
      body: {'progress': progress},
    ) as Json;
    return EcoChallenge.fromJson(data);
  }

  Future<void> leaveChallenge(int id) async {
    await _send('DELETE', '$_challenges$id/leave/');
  }

  // --- INTERNAL ---
  Future<dynamic> _send(
    String method,
    String path, {
    Json? body,
  }) async {
    if (_token == null) {
      throw const DashboardApiException(
        'Silakan login terlebih dahulu.',
        statusCode: 401,
      );
    }
    final request = http.Request(method, Uri.parse('$baseUrl$path'));
    request.headers['Accept'] = 'application/json';
    request.headers['Authorization'] = 'Token $_token';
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
      throw const DashboardApiException(
        'Server belum merespons. Coba lagi sebentar.',
      );
    } on http.ClientException {
      throw const DashboardApiException(
        'Tidak dapat terhubung ke server. Pastikan server Django berjalan.',
      );
    }

    if (response.statusCode == 204) return null;
    dynamic data;
    if (response.bodyBytes.isNotEmpty) {
      try {
        data = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        data = null;
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) return data;

    if (response.statusCode == 401) {
      _token = null;
      notifyListeners();
    }
    throw _errorFrom(response.statusCode, data);
  }

  DashboardApiException _errorFrom(int statusCode, dynamic data) {
    var message = 'Permintaan gagal ($statusCode).';
    final fieldErrors = <String, String>{};
    if (data is Json) {
      final serverMessage = data['message'] ?? data['detail'];
      if (serverMessage != null) message = serverMessage.toString();
      final errors = data['errors'];
      if (errors is Json) {
        errors.forEach((field, value) {
          final text = value is List && value.isNotEmpty
              ? value.first.toString()
              : value.toString();
          fieldErrors[field] = text;
        });
        final general = fieldErrors['non_field_errors'];
        if (general != null) message = general;
      }
    }
    return DashboardApiException(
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
