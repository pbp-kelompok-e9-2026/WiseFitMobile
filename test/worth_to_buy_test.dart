import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wisefit_mobile/main.dart';
import 'package:wisefit_mobile/models/worth_to_buy.dart';
import 'package:wisefit_mobile/services/worth_to_buy_api.dart';

import 'fixtures.dart';

Future<void> visible(WidgetTester tester, Finder finder) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find
        .byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down &&
              widget.restorationId != 'editable',
        )
        .last,
    maxScrolls: 35,
  );
  await tester.pumpAndSettle();
}

Future<void> fill(WidgetTester tester, String name, String text) async {
  final finder = find.byKey(ValueKey(name));
  await visible(tester, finder);
  await tester.enterText(finder, text);
}

Future<void> choose(WidgetTester tester, String name, String label) async {
  final finder = find.byKey(ValueKey(name));
  await visible(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets(
    'shared registration validates, shows server field errors, and opens module',
    (tester) async {
      phoneSize(tester);
      var registrations = 0;
      final api = WorthToBuyApi(
        client: MockClient((request) async {
          if (request.url.path == '/api/auth/register/') {
            registrations++;
            expect(request.method, 'POST');
            expect(request.headers['Authorization'], isNull);
            final data = jsonDecode(request.body) as Json;
            expect(
              data.keys,
              unorderedEquals(['username', 'password', 'password_confirm']),
            );
            expect(data['password_confirm'], data['password']);
            if (registrations == 1) {
              expect(data['username'], 'Nafisah');
              return http.Response(
                jsonEncode({
                  'message': 'Data yang dikirim tidak valid.',
                  'errors': {
                    'username': ['Username sudah dipakai.'],
                    'password': ['Password terlalu umum.'],
                  },
                }),
                400,
              );
            }
            expect(data['username'], 'Akunbaru');
            expect(data['password'], 'Leaf-thread-9462!');
            return http.Response(
              jsonEncode({
                'token': 'registered-token',
                'user': {
                  'id': 7,
                  'username': 'Akunbaru',
                  'role': 'user',
                  'can_open_analyzer': false,
                },
              }),
              201,
            );
          }
          expect(request.headers['Authorization'], 'Token registered-token');
          if (request.url.path.endsWith('/options/')) {
            return http.Response(jsonEncode(optionsData), 200);
          }
          return http.Response(
            jsonEncode({'count': 0, 'next': null, 'results': []}),
            200,
          );
        }),
      );
      addTearDown(api.dispose);
      await tester.pumpWidget(MyApp(api: api));
      await tester.pumpAndSettle();
      await visible(tester, find.text('Daftar akun'));
      await tester.tap(find.text('Daftar akun'));
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi password'), findsOneWidget);

      Future<void> submitRegistration() async {
        await visible(tester, find.text('Daftar'));
        await tester.tap(find.text('Daftar'));
        await tester.pumpAndSettle();
      }

      await submitRegistration();
      expect(find.text('Isi username.'), findsOneWidget);
      expect(find.text('Ulangi password.'), findsOneWidget);
      expect(registrations, 0);
      await fill(tester, 'login-username', ' Nafisah ');
      await fill(tester, 'login-password', 'short');
      await fill(tester, 'register-password-confirm', 'short');
      await submitRegistration();
      expect(find.text('Password minimal 8 karakter.'), findsOneWidget);
      expect(registrations, 0);
      await fill(tester, 'login-password', 'abcdefgh');
      await fill(tester, 'register-password-confirm', 'different');
      await submitRegistration();
      expect(find.text('Konfirmasi password tidak sama.'), findsOneWidget);
      expect(registrations, 0);
      await fill(tester, 'register-password-confirm', 'abcdefgh');
      await submitRegistration();
      expect(find.text('Username sudah dipakai.'), findsOneWidget);
      expect(find.text('Password terlalu umum.'), findsOneWidget);
      expect(registrations, 1);
      expect(api.hasSession, isFalse);
      await fill(tester, 'login-username', ' Akunbaru ');
      await fill(tester, 'login-password', 'Leaf-thread-9462!');
      await fill(tester, 'register-password-confirm', 'Leaf-thread-9462!');
      await submitRegistration();
      expect(registrations, 2);
      expect(api.hasSession, isTrue);
      expect(api.user!.username, 'Akunbaru');
      expect(api.user!.canManageReferences, isFalse);
      expect(api.sessionToken, 'registered-token');
      expect(find.text("The price isn't the whole story."), findsOneWidget);
      expect(find.text('Konfirmasi password'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'switching login and registration resets passwords and validation',
    (tester) async {
      phoneSize(tester);
      var calls = 0;
      final api = WorthToBuyApi(
        client: MockClient((request) async {
          calls++;
          return http.Response('{}', 500);
        }),
      );
      addTearDown(api.dispose);
      await tester.pumpWidget(MyApp(api: api));
      await tester.pumpAndSettle();
      await fill(tester, 'login-username', 'Nafisah');
      await fill(tester, 'login-password', 'existing-password');
      await visible(tester, find.text('Daftar akun'));
      await tester.tap(find.text('Daftar akun'));
      await tester.pumpAndSettle();
      final username = find.byKey(const ValueKey('login-username'));
      final password = find.byKey(const ValueKey('login-password'));
      expect(
        tester.widget<TextFormField>(username).controller!.text,
        'Nafisah',
      );
      expect(tester.widget<TextFormField>(password).controller!.text, isEmpty);
      await fill(tester, 'login-password', 'registration-password');
      await fill(tester, 'register-password-confirm', 'different-password');
      await visible(tester, find.text('Daftar'));
      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi password tidak sama.'), findsOneWidget);
      await visible(tester, find.text('Kembali ke login'));
      await tester.tap(find.text('Kembali ke login'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('register-password-confirm')),
        findsNothing,
      );
      expect(find.text('Konfirmasi password tidak sama.'), findsNothing);
      expect(
        tester.widget<TextFormField>(username).controller!.text,
        'Nafisah',
      );
      expect(tester.widget<TextFormField>(password).controller!.text, isEmpty);
      expect(find.text('Masuk'), findsOneWidget);
      expect(calls, 0);
      expect(tester.takeException(), isNull);
    },
  );

  for (final language in ['id', 'en', 'fr']) {
    testWidgets(
      'login fields provide Material localizations for $language browsers',
      (tester) async {
        tester.binding.platformDispatcher.localesTestValue = [Locale(language)];
        addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
        final api = WorthToBuyApi(
          client: MockClient((_) async => http.Response('{}', 500)),
        );
        addTearDown(api.dispose);
        await tester.pumpWidget(MyApp(api: api));
        await tester.pumpAndSettle();
        final field = find.byKey(const ValueKey('login-username'));
        final context = tester.element(field);
        expect(
          Localizations.localeOf(context).languageCode,
          language == 'en' ? 'en' : 'id',
        );
        expect(MaterialLocalizations.of(context).pasteButtonLabel, isNotEmpty);
        await tester.tap(field);
        await tester.enterText(field, 'Nafisah');
        await tester.tap(find.byTooltip('Tampilkan password'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Sembunyikan password'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'shared login validates, reports errors, opens module and logs out',
    (tester) async {
      phoneSize(tester);
      var calls = 0;
      final api = WorthToBuyApi(
        client: MockClient((request) async {
          calls++;
          if (request.url.path == '/api/auth/login/') {
            if ((jsonDecode(request.body) as Json)['password'] != 'correct') {
              return http.Response(
                jsonEncode({
                  'success': false,
                  'code': 'not_authenticated',
                  'message': 'Username atau password salah.',
                  'errors': null,
                }),
                401,
              );
            }
            return http.Response(
              jsonEncode({
                'token': 'shared-token',
                'user': {
                  'id': 1,
                  'username': 'Nafisah',
                  'role': 'user',
                  'can_open_analyzer': false,
                },
              }),
              200,
            );
          }
          expect(request.headers['Authorization'], 'Token shared-token');
          if (request.url.path.endsWith('/options/')) {
            return http.Response(jsonEncode(optionsData), 200);
          }
          if (request.url.path.endsWith('/logout/')) {
            return http.Response('', 204);
          }
          return http.Response(
            jsonEncode({'count': 0, 'next': null, 'results': []}),
            200,
          );
        }),
      );
      addTearDown(api.dispose);
      await tester.pumpWidget(MyApp(api: api));
      await tester.pumpAndSettle();
      final materialAppElement = tester.element(find.byType(MaterialApp));
      expect(find.text('Daftar akun'), findsOneWidget);
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Isi username.'), findsOneWidget);
      expect(calls, 0);
      await tester.enterText(
        find.byKey(const ValueKey('login-username')),
        'Nafisah',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login-password')),
        'wrong',
      );
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Username atau password salah.'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('login-password')),
        'correct',
      );
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      expect(find.text("The price isn't the whole story."), findsOneWidget);
      expect(
        tester.element(find.byType(MaterialApp)),
        same(materialAppElement),
      );
      expect(api.user!.canAnalyze, isTrue);
      expect(api.user!.canManageReferences, isFalse);
      await tester.tap(find.byTooltip('Akun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();
      expect(find.text('Masuk'), findsOneWidget);
      expect(
        tester.element(find.byType(MaterialApp)),
        same(materialAppElement),
      );
      expect(api.hasSession, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'shared role metadata, token restoration, and nested field errors',
    () async {
      final api = WorthToBuyApi(
        sessionToken: 'valid-token',
        client: MockClient((request) async {
          expect(request.headers['Authorization'], 'Token valid-token');
          if (request.url.path == '/api/auth/me/') {
            return http.Response(
              jsonEncode({
                'id': 2,
                'username': 'Analyzer',
                'role': 'analyzer',
                'can_open_analyzer': true,
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'success': false,
              'code': 'validation_error',
              'message': 'Data yang dikirim tidak valid.',
              'errors': {
                'price': ['Harga harus positif.'],
              },
            }),
            400,
          );
        }),
      );
      addTearDown(api.dispose);
      await api.restoreSession();
      expect(api.user!.canAnalyze, isFalse);
      expect(api.user!.canManageReferences, isTrue);
      try {
        await api.saveReference({'price': '0'});
        fail('Expected field validation failure');
      } on ApiException catch (error) {
        expect(error.statusCode, 400);
        expect(error.fields['price'], ['Harga harus positif.']);
        expect(error.message, 'Data yang dikirim tidak valid.');
      }
      expect(api.hasSession, isTrue);
    },
  );

  testWidgets(
    'off-screen required fields are validated before calling the API',
    (tester) async {
      phoneSize(tester);
      final api = FakeApi();
      addTearDown(api.dispose);
      await tester.pumpWidget(MyApp(api: api));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Analisis baru'));
      await tester.pumpAndSettle();
      await visible(tester, find.text('Simpan & lihat hasil'));
      await tester.tap(find.text('Simpan & lihat hasil'));
      await tester.pumpAndSettle();
      expect(api.submitted, isNull);
      expect(find.text('Wajib diisi.'), findsWidgets);
      expect(
        tester.getRect(find.byKey(const ValueKey('clothing_name'))).top,
        lessThan(400),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('revoked shared session returns to the shared login form', (
    tester,
  ) async {
    phoneSize(tester);
    final api = WorthToBuyApi(
      user: ApiUser.fromJson({
        'id': 1,
        'username': 'Nafisah',
        'can_analyze': true,
        'can_manage_references': false,
      }),
      sessionToken: 'shared-test-token',
      client: MockClient((request) async {
        if (request.url.path.endsWith('/options/')) {
          return http.Response(jsonEncode(optionsData), 200);
        }
        if (request.url.path.endsWith('/analyses/')) {
          return http.Response(
            jsonEncode({
              'count': 1,
              'next': null,
              'results': [analysisData()],
            }),
            200,
          );
        }
        return http.Response('{"detail":"Invalid token."}', 401);
      }),
    );
    addTearDown(api.dispose);
    await tester.pumpWidget(MyApp(api: api));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kemeja kuliah'));
    await tester.pumpAndSettle();
    await visible(tester, find.text('Perbarui estimasi karbon'));
    await tester.tap(find.text('Perbarui estimasi karbon'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('HASIL ANALISIS'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test(
    'API sends JSON, token, pagination and clears revoked session',
    () async {
      var revoke = false;
      final client = MockClient((request) async {
        expect(request.headers['Accept'], 'application/json');
        expect(request.headers['Authorization'], 'Token test-token');
        expect(request.url.queryParameters['page'], '2');
        return revoke
            ? http.Response('{"detail":"Invalid token."}', 401)
            : http.Response(
                jsonEncode({
                  'count': 13,
                  'next': null,
                  'results': [analysisData()],
                }),
                200,
              );
      });
      final api = WorthToBuyApi(
        baseUrl: 'https://example.test/',
        client: client,
        user: ApiUser.fromJson({
          'id': 1,
          'username': 'Nafisah',
          'can_analyze': true,
          'can_manage_references': false,
        }),
        sessionToken: 'test-token',
      );
      addTearDown(api.dispose);
      final page = await api.analyses(2);
      expect(page.count, 13);
      expect(page.items.single.result.costPerWear, '5000.00');
      revoke = true;
      await expectLater(api.analyses(2), throwsA(isA<ApiException>()));
      expect(api.user, isNull);
    },
  );

  testWidgets(
    'user creates, decides, edits and deletes an analysis on a phone',
    (tester) async {
      phoneSize(tester);
      final api = FakeApi();
      addTearDown(api.dispose);
      await tester.pumpWidget(MyApp(api: api));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada analisis.'), findsOneWidget);
      await tester.tap(find.text('Analisis baru'));
      await tester.pumpAndSettle();
      await fill(tester, 'clothing_name', 'Kemeja kuliah');
      await choose(tester, 'category', 'Atasan');
      await fill(tester, 'price', '300000');
      await fill(tester, 'budget', '400000');
      await choose(tester, 'existing_clothing', 'Belum ada');
      await choose(tester, 'purpose', 'Kebutuhan rutin');
      await fill(tester, 'expected_wears', '60');
      await fill(tester, 'target_cpw', '10000');
      await visible(tester, find.text('Simpan & lihat hasil'));
      await tester.tap(find.text('Simpan & lihat hasil'));
      await tester.pumpAndSettle();
      expect(api.submitted!['clothing_name'], 'Kemeja kuliah');
      expect(find.text('100/100'), findsOneWidget);
      await visible(tester, find.text('Simpan keputusan'));
      await tester.tap(find.text('Simpan keputusan'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Beli dengan rencana pemakaian').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Untuk kuliah');
      await tester.tap(find.text('Simpan keputusan'));
      await tester.pumpAndSettle();
      expect(api.saved!.decision, 'buy');
      await tester.tap(find.byTooltip('Edit analisis'));
      await tester.pumpAndSettle();
      await fill(tester, 'price', '350000');
      await visible(tester, find.text('Simpan & lihat hasil'));
      await tester.tap(find.text('Simpan & lihat hasil'));
      await tester.pumpAndSettle();
      expect(api.submitted!['price'], '350000');
      expect(api.saved!.decision, 'undecided');
      await tester.tap(find.byTooltip('Hapus analisis'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      expect(api.saved, isNull);
      expect(find.text('Belum ada analisis.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('catalogue prefills clothing while personal inputs stay empty', (
    tester,
  ) async {
    phoneSize(tester);
    final api = FakeApi();
    addTearDown(api.dispose);
    await tester.pumpWidget(MyApp(api: api));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Katalog'));
    await tester.pumpAndSettle();
    await visible(tester, find.text('Kemeja referensi'));
    await tester.tap(find.text('Kemeja referensi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gunakan untuk analisis'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('clothing_name')))
          .controller!
          .text,
      'Kemeja referensi',
    );
    await visible(tester, find.byKey(const ValueKey('budget')));
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('budget')))
          .controller!
          .text,
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('analyzer withdraws publication and edits references', (
    tester,
  ) async {
    phoneSize(tester);
    final api = FakeApi(analyzer: true);
    addTearDown(api.dispose);
    await tester.pumpWidget(MyApp(api: api));
    await tester.pumpAndSettle();
    expect(find.text('Analisis baru'), findsNothing);
    expect(find.text('Riwayat'), findsNothing);
    await visible(tester, find.byType(PopupMenuButton<String>));
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tarik dari katalog'));
    await tester.pumpAndSettle();
    expect(api.published, isFalse);
    await visible(tester, find.text('Kemeja referensi'));
    await tester.tap(find.text('Kemeja referensi'));
    await tester.pumpAndSettle();
    await fill(tester, 'clothing_name', 'Kemeja diperbarui');
    await visible(tester, find.text('Simpan referensi'));
    await tester.tap(find.text('Simpan referensi'));
    await tester.pumpAndSettle();
    expect(api.submitted!['clothing_name'], 'Kemeja diperbarui');
    expect(api.submitted!['is_published'], isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed list offers a working retry', (tester) async {
    final api = FakeApi()..fail = true;
    addTearDown(api.dispose);
    await tester.pumpWidget(MyApp(api: api));
    await tester.pumpAndSettle();
    expect(find.text('Koneksi terputus.'), findsOneWidget);
    api.fail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada analisis.'), findsOneWidget);
  });
}
