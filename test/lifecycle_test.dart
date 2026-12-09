import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:wisefit_mobile/models/lifecycle.dart';
import 'package:wisefit_mobile/screens/lifecycle/lifecycle_theme.dart';
import 'package:wisefit_mobile/screens/lifecycle/lifecycle_widgets.dart';
import 'package:wisefit_mobile/screens/lifecycle_page.dart';
import 'package:wisefit_mobile/services/lifecycle_api.dart';

/// Backend palsu yang meniru `/api/auth/` dan `/api/lifecycle/records/`.
class FakeLifecycleBackend {
  FakeLifecycleBackend({List<Map<String, dynamic>>? records})
    : records = records ?? [];

  static const token = 'tok-123';

  final List<Map<String, dynamic>> records;
  final List<http.Request> requests = [];
  final clothing = [
    {'id': 'item-1', 'name': 'Celana Jeans', 'category': 'BOTTOM'},
    {'id': 'item-2', 'name': 'Kemeja Linen', 'category': 'TOP'},
  ];

  LifecycleApi api({bool loggedIn = true}) => LifecycleApi(
    baseUrl: 'http://test',
    client: MockClient(_handle),
    token: loggedIn ? token : null,
  );

  http.Response _json(Object? body, int status) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );

  String _recommend(String condition) => LifecycleChoices.recommend(condition);

  Map<String, dynamic> _decorate(Map<String, dynamic> record) {
    final itemName = clothing.firstWhere(
      (item) => item['id'] == record['item'],
    )['name'];
    return {
      ...record,
      'item_name': itemName,
      'condition_display': LifecycleChoices.labelOf(
        LifecycleChoices.conditions,
        record['condition'] as String,
      ),
      'recommendation': _recommend(record['condition'] as String),
      'recommendation_display': LifecycleChoices.labelOf(
        LifecycleChoices.recommendations,
        _recommend(record['condition'] as String),
      ),
      'status_display': LifecycleChoices.labelOf(
        LifecycleChoices.statuses,
        record['status'] as String,
      ),
    };
  }

  Future<http.Response> _handle(http.Request request) async {
    requests.add(request);
    final path = request.url.path;

    if (path == '/api/auth/login/') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (body['username'] == 'airel' && body['password'] == 'rahasia') {
        return _json({
          'token': token,
          'user': {'id': 1, 'username': 'airel'},
        }, 200);
      }
      return _json({
        'success': false,
        'code': 'not_authenticated',
        'message': 'Username atau password salah.',
        'errors': null,
      }, 401);
    }
    if (path == '/api/auth/logout/') {
      return http.Response('', 204);
    }

    if (request.headers['Authorization'] != 'Token $token') {
      return _json({
        'success': false,
        'code': 'not_authenticated',
        'message': 'Token tidak valid.',
        'errors': null,
      }, 401);
    }

    if (path == '/api/wardrobe/') {
      return _json(clothing, 200);
    }

    if (path == '/api/lifecycle/records/' && request.method == 'GET') {
      final filter = request.url.queryParameters['recommendation'];
      final results = records
          .map(_decorate)
          .where((r) => filter == null || r['recommendation'] == filter)
          .toList();
      return _json({
        'count': results.length,
        'page': 1,
        'page_size': 100,
        'total_pages': 1,
        'next': null,
        'previous': null,
        'results': results,
      }, 200);
    }

    if (path == '/api/lifecycle/records/' && request.method == 'POST') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if ((body['item'] as String?)?.isEmpty ?? true) {
        return _json({
          'success': false,
          'code': 'validation_error',
          'message': 'Data yang dikirim tidak valid.',
          'errors': {
            'item': ['Pakaian ini bukan milikmu.'],
          },
        }, 400);
      }
      final record = {'id': 'rec-${records.length + 1}', ...body};
      records.insert(0, record);
      return _json(_decorate(record), 201);
    }

    final match = RegExp(r'^/api/lifecycle/records/([^/]+)/$').firstMatch(path);
    if (match != null) {
      final index = records.indexWhere((r) => r['id'] == match.group(1));
      if (index < 0) {
        return _json({'success': false, 'message': 'Tidak ditemukan.'}, 404);
      }
      if (request.method == 'PATCH') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        records[index] = {...records[index], ...body};
        return _json(_decorate(records[index]), 200);
      }
      if (request.method == 'DELETE') {
        records.removeAt(index);
        return http.Response('', 204);
      }
    }
    return _json({'success': false, 'message': 'Not found'}, 404);
  }
}

Map<String, dynamic> _record(
  String id,
  String item,
  String condition, {
  String status = 'pending',
  String damage = '',
}) => {
  'id': id,
  'item': item,
  'condition': condition,
  'damage_description': damage,
  'notes': '',
  'status': status,
};

Future<void> _pumpPage(WidgetTester tester, LifecycleApi api) async {
  await tester.binding.setSurfaceSize(const Size(500, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(home: LifecyclePage(api: api)));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => LifecycleText.useGoogleFonts = false);

  group('LifecycleApi', () {
    test('login menyimpan token dan username', () async {
      final backend = FakeLifecycleBackend();
      final api = backend.api(loggedIn: false);

      await api.login('airel', 'rahasia');

      expect(api.isLoggedIn, isTrue);
      expect(api.token, FakeLifecycleBackend.token);
      expect(api.username, 'airel');
    });

    test('login salah melempar pesan dari server', () async {
      final api = FakeLifecycleBackend().api(loggedIn: false);

      await expectLater(
        api.login('airel', 'salah'),
        throwsA(
          isA<LifecycleApiException>().having(
            (e) => e.message,
            'message',
            'Username atau password salah.',
          ),
        ),
      );
      expect(api.isLoggedIn, isFalse);
    });

    test(
      'records membaca hasil paginasi dan mengirim token + filter',
      () async {
        final backend = FakeLifecycleBackend(
          records: [
            _record('rec-1', 'item-1', 'minor', damage: 'Kancing lepas'),
            _record('rec-2', 'item-2', 'good'),
          ],
        );
        final api = backend.api();

        final all = await api.records();
        final repair = await api.records(recommendation: 'repair');

        expect(all, hasLength(2));
        expect(all.first.summary, 'Rusak ringan · Kancing lepas');
        expect(repair.single.itemName, 'Celana Jeans');
        expect(
          backend.requests.last.headers['Authorization'],
          'Token ${FakeLifecycleBackend.token}',
        );
        expect(
          backend.requests.last.url.queryParameters['recommendation'],
          'repair',
        );
      },
    );

    test('createRecord hanya mengirim field yang boleh ditulis', () async {
      final backend = FakeLifecycleBackend();
      final api = backend.api();

      final created = await api.createRecord(
        const ConditionRecordInput(item: 'item-1', condition: 'worn_out'),
      );

      final body =
          jsonDecode(backend.requests.single.body) as Map<String, dynamic>;
      expect(
        body.keys,
        unorderedEquals([
          'item',
          'condition',
          'damage_description',
          'notes',
          'status',
        ]),
      );
      expect(created.recommendation, 'recycle');
    });

    test('error validasi diubah menjadi pesan per field', () async {
      final api = FakeLifecycleBackend().api();

      await expectLater(
        api.createRecord(
          const ConditionRecordInput(item: '', condition: 'good'),
        ),
        throwsA(
          isA<LifecycleApiException>().having(
            (e) => e.fieldErrors['item'],
            'item error',
            'Pakaian ini bukan milikmu.',
          ),
        ),
      );
    });

    test('token tidak berlaku (401) menghapus sesi', () async {
      final backend = FakeLifecycleBackend();
      final api = LifecycleApi(
        baseUrl: 'http://test',
        client: MockClient(backend._handle),
        token: 'token-lama',
      );

      await expectLater(api.records(), throwsA(isA<LifecycleApiException>()));
      expect(api.isLoggedIn, isFalse);
    });
  });

  group('LifecyclePage', () {
    testWidgets('belum login menampilkan form login, lalu daftar catatan', (
      tester,
    ) async {
      final backend = FakeLifecycleBackend(
        records: [_record('rec-1', 'item-1', 'minor')],
      );
      await _pumpPage(tester, backend.api(loggedIn: false));

      expect(find.text('Masuk dulu, ya.'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(0), 'airel');
      await tester.enterText(find.byType(TextFormField).at(1), 'rahasia');
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(find.text('Riwayat kondisi'), findsOneWidget);
      expect(find.text('Celana Jeans'), findsOneWidget);
      expect(find.text('Catat kondisi'), findsOneWidget);
    });

    testWidgets('menampilkan kartu, jumlah catatan, dan filter rekomendasi', (
      tester,
    ) async {
      final backend = FakeLifecycleBackend(
        records: [
          _record('rec-1', 'item-1', 'minor', damage: 'Kancing lepas'),
          _record('rec-2', 'item-2', 'good', status: 'in_progress'),
        ],
      );
      await _pumpPage(tester, backend.api());

      expect(find.text('2 catatan'), findsOneWidget);
      expect(find.text('Rusak ringan · Kancing lepas'), findsOneWidget);
      expect(find.text('REPAIR'), findsOneWidget);
      expect(find.text('REUSE'), findsOneWidget);
      expect(find.text('Sedang dikerjakan'), findsOneWidget);

      await tester.tap(find.widgetWithText(LifecyclePill, 'Repair'));
      await tester.pumpAndSettle();

      expect(
        backend.requests.last.url.queryParameters['recommendation'],
        'repair',
      );
      expect(find.text('1 catatan'), findsOneWidget);
      expect(find.text('Kemeja Linen'), findsNothing);
    });

    testWidgets('daftar kosong menampilkan ajakan mencatat', (tester) async {
      await _pumpPage(tester, FakeLifecycleBackend().api());

      expect(find.textContaining('Belum ada catatan kondisi'), findsOneWidget);
    });

    testWidgets('Catat kondisi membuka form dan menyimpan catatan baru', (
      tester,
    ) async {
      final backend = FakeLifecycleBackend();
      await _pumpPage(tester, backend.api());

      await tester.tap(find.text('Catat kondisi'));
      await tester.pumpAndSettle();
      expect(find.text('Catat kondisi pakaian'), findsOneWidget);

      // Simpan tanpa memilih pakaian ditolak validasi.
      await tester.tap(find.text('Simpan catatan'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih pakaian dulu.'), findsOneWidget);

      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kemeja Linen').last);
      await tester.pumpAndSettle();

      // Kondisi bawaan "Rusak ringan" -> ganti ke "Masih bagus" = REUSE.
      await tester.tap(find.text('Rusak ringan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Masih bagus').last);
      await tester.pumpAndSettle();
      expect(find.text('REUSE'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'Misal: kancing lepas, sobek di lengan',
        ),
        'Warna pudar',
      );
      await tester.tap(find.text('Simpan catatan'));
      await tester.pumpAndSettle();

      final post = backend.requests.firstWhere((r) => r.method == 'POST');
      final body = jsonDecode(post.body) as Map<String, dynamic>;
      expect(body['item'], 'item-2');
      expect(body['condition'], 'good');
      expect(body['damage_description'], 'Warna pudar');

      expect(find.text('Catat kondisi pakaian'), findsNothing);
      expect(find.text('Masih bagus · Warna pudar'), findsOneWidget);
      expect(find.text('1 catatan'), findsOneWidget);
    });

    testWidgets('mengubah status lewat pil status mengirim PATCH', (
      tester,
    ) async {
      final backend = FakeLifecycleBackend(
        records: [_record('rec-1', 'item-1', 'minor')],
      );
      await _pumpPage(tester, backend.api());

      await tester.tap(find.byTooltip('Ubah status'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Selesai').last);
      await tester.pumpAndSettle();

      final patch = backend.requests.firstWhere((r) => r.method == 'PATCH');
      expect(patch.url.path, '/api/lifecycle/records/rec-1/');
      expect(jsonDecode(patch.body), {'status': 'done'});
      expect(find.text('Selesai'), findsOneWidget);
    });

    testWidgets('Hapus meminta konfirmasi lalu mengirim DELETE', (
      tester,
    ) async {
      final backend = FakeLifecycleBackend(
        records: [_record('rec-1', 'item-1', 'minor')],
      );
      await _pumpPage(tester, backend.api());

      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus catatan?'), findsOneWidget);
      await tester.tap(find.text('Hapus').last);
      await tester.pumpAndSettle();

      expect(backend.requests.any((r) => r.method == 'DELETE'), isTrue);
      expect(find.text('Celana Jeans'), findsNothing);
      expect(find.textContaining('Belum ada catatan kondisi'), findsOneWidget);
    });
  });
}
