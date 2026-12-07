import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:wisefit_mobile/services/carbon_api.dart';
import 'package:wisefit_mobile/screens/carbon_footprint/carbon_format.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

CarbonApi _api(MockClientHandler handler, [MemoryTokenStore? store]) => CarbonApi(
      baseUrl: 'https://example.test',
      client: MockClient(handler),
      tokenStore: store ?? MemoryTokenStore(),
    );

void main() {
  test('login menyimpan token dan mengirim header Authorization', () async {
    String? auth;
    final api = _api((request) async {
      if (request.url.path == '/api/auth/login/') {
        return _json({
          'token': 'abc',
          'user': {'id': 1, 'username': 'zidan', 'role': 'user', 'can_open_analyzer': false},
        });
      }
      auth = request.headers['Authorization'];
      return _json({'materials': [], 'categories': [], 'sorts': [], 'sources': [], 'currency': 'Rp'});
    });
    final user = await api.login('zidan', 'rahasia123');
    expect(user.username, 'zidan');
    await api.options();
    expect(auth, 'Token abc');
  });

  test('error global dipetakan ke pesan dan error per field', () async {
    final api = _api((_) async => _json({
          'success': false,
          'code': 'validation_error',
          'message': 'Data tidak valid.',
          'errors': {'weight_kg': ['Harus lebih besar dari 0.']},
        }, 400));
    try {
      await api.createEstimate({'name': 'x'});
      fail('seharusnya melempar');
    } on CarbonApiException catch (e) {
      expect(e.statusCode, 400);
      expect(e.fields['weight_kg'], 'Harus lebih besar dari 0.');
    }
  });

  test('401 membersihkan sesi', () async {
    final store = MemoryTokenStore();
    await store.write('lama');
    final api = _api((_) async => _json({
          'success': false,
          'code': 'not_authenticated',
          'message': 'Token tidak valid.',
        }, 401), store);
    await api.restore();
    expect(api.user, isNull);
    expect(await store.read(), isNull);
  });

  test('pagination membaca count dan next', () async {
    final api = _api((request) async {
      expect(request.url.queryParameters['page'], '2');
      return _json({
        'count': 12,
        'page': 2,
        'page_size': 10,
        'total_pages': 2,
        'next': null,
        'previous': 'x',
        'results': [],
      });
    });
    final page = await api.estimates(page: 2);
    expect(page.count, 12);
    expect(page.hasNext, isFalse);
  });

  test('format angka', () {
    expect(formatNumber(3333), '3,333');
    expect(formatNumber(0.9, decimals: 1, id: true), '0,9');
    expect(parseDecimal('1,5'), 1.5);
    expect(decimalPlaces('1.234'), 3);
  });
}
