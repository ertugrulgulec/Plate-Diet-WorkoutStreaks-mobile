import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:seri_takip/api_client.dart';
import 'package:seri_takip/auth.dart';
import 'package:seri_takip/cloud_sync.dart';
import 'package:seri_takip/habit_store.dart';
import 'package:seri_takip/hevy_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sunucuyu taklit eder (server/seri_api.py ile aynı sözleşme).
class FakeServer {
  final data = <String, Map<String, dynamic>>{};
  final sessions = <String, String>{'gecerli': 'g-1'};
  final calls = <String>[];

  late final client = MockClient((r) async {
    calls.add('${r.method} ${r.url.path}');
    expect(r.url.scheme, 'https');
    expect(r.url.host, '161.35.78.22');
    expect(r.url.port, 8443);
    final auth = r.headers['authorization'] ?? '';
    final sub = sessions[auth.replaceFirst('Bearer ', '')];
    if (r.url.path == '/v1/data') {
      if (sub == null) return http.Response('{"error":"oturum yok"}', 401);
      if (r.method == 'GET') {
        return http.Response(jsonEncode(data[sub] ?? {}), 200);
      }
      data[sub] = jsonDecode(r.body) as Map<String, dynamic>;
      return http.Response('{"ok":true}', 200);
    }
    return http.Response('{}', 404);
  });
}

class FakeSessionAuth implements SessionAuth {
  FakeSessionAuth(this.sessionToken);
  @override
  String? sessionToken;
  bool expired = false;

  @override
  AppUser? get current => null;
  @override
  Stream<AppUser?> changes() => const Stream.empty();
  @override
  Future<AppUser?> signInWithGoogle() async => null;
  @override
  Future<void> signOut() async {}
  @override
  Future<void> sessionExpired() async {
    expired = true;
    sessionToken = null;
  }
}

void main() {
  test('yedekleme sunucuya yazar ve okur', () async {
    SharedPreferences.setMockInitialValues({
      'diyet_gunleri': ['2026-11-24'],
    });
    final store = HabitStore(await SharedPreferences.getInstance());
    final server = FakeServer()
      ..data['g-1'] = {
        'diet': ['2026-11-20'],
        'workout': ['2026-11-21'],
        'start': '2026-11-20',
      };
    final auth = FakeSessionAuth('gecerli');
    final sync =
        CloudSync(store, ApiBackend(ApiClient(client: server.client), auth));

    expect(await sync.attach('g-1'), isTrue);
    expect(store.days(Habit.diet), {'2026-11-20', '2026-11-24'});
    expect(server.data['g-1']!['diet'], ['2026-11-20', '2026-11-24']);
    expect(server.calls, ['GET /v1/data', 'PUT /v1/data']);

    await store.markDone(Habit.workout, DateTime(2026, 11, 24));
    await Future<void>.delayed(Duration.zero);
    expect(server.data['g-1']!['workout'], ['2026-11-21', '2026-11-24']);
  });

  test('sunucu oturumu reddederse oturum kapanır, veri ezilmez', () async {
    SharedPreferences.setMockInitialValues({});
    final store = HabitStore(await SharedPreferences.getInstance());
    final server = FakeServer()
      ..data['g-1'] = {
        'diet': ['2026-11-20'],
      };
    final auth = FakeSessionAuth('suresi-dolmus');
    final sync =
        CloudSync(store, ApiBackend(ApiClient(client: server.client), auth));

    expect(await sync.attach('g-1'), isFalse);
    expect(auth.expired, isTrue);
    expect(server.calls, ['GET /v1/data']); // PUT yok
    expect(server.data['g-1']!['diet'], ['2026-11-20']);
  });

  test('kayıtlı oturum açılışta yüklenir, bozuk kayıt yok sayılır', () async {
    final api = ApiClient(client: MockClient((_) async => http.Response('', 500)));
    final saved = MemorySecretStore(jsonEncode({
      'token': 't1',
      'user': {'uid': 'g-1', 'name': 'Ali', 'email': 'a@x.com', 'picture': null},
    }));
    final auth = await ServerAuthService.load(api, saved);
    expect(auth.sessionToken, 't1');
    expect(auth.current?.name, 'Ali');

    final broken = await ServerAuthService.load(api, MemorySecretStore('{bozuk'));
    expect(broken.current, isNull);
    expect(broken.sessionToken, isNull);

    // Oturum düşünce kayıt silinir.
    await auth.sessionExpired();
    expect(auth.current, isNull);
    expect(await saved.read(), isNull);
  });
}
