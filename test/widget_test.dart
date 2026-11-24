import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:seri_takip/auth.dart';
import 'package:seri_takip/cloud_sync.dart';
import 'package:seri_takip/habit_store.dart';
import 'package:seri_takip/hevy_sync.dart';
import 'package:seri_takip/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(HabitStore, HevySync)> _setup(Map<String, Object> prefsData,
    {http.Client? client, String? key, DateTime? now}) async {
  SharedPreferences.setMockInitialValues(prefsData);
  final prefs = await SharedPreferences.getInstance();
  final store = HabitStore(prefs);
  final hevy = HevySync(
    store: store,
    secrets: MemorySecretStore(key),
    prefs: prefs,
    client: client ?? MockClient((_) async => http.Response('', 500)),
    now: now == null ? null : () => now,
  );
  return (store, hevy);
}

class FakeAuth implements AuthService {
  FakeAuth({this.user, this.nextUser});
  AppUser? user;
  AppUser? nextUser; // signInWithGoogle'ın döndüreceği hesap
  bool fail = false;
  final _ctrl = StreamController<AppUser?>.broadcast();

  @override
  AppUser? get current => user;
  @override
  Stream<AppUser?> changes() => _ctrl.stream;
  @override
  Future<AppUser?> signInWithGoogle() async {
    if (fail) throw Exception('ağ yok');
    user = nextUser;
    return user;
  }

  @override
  Future<void> signOut() async => user = null;
}

class MemoryCloud implements CloudBackend {
  final docs = <String, Map<String, dynamic>>{};
  bool offline = false;
  int saves = 0;

  @override
  Future<Map<String, dynamic>?> load(String uid) async {
    if (offline) throw Exception('çevrimdışı');
    return docs[uid];
  }

  @override
  Future<void> save(String uid, Map<String, Object?> data) async {
    saves++;
    docs[uid] = Map.of(data);
  }
}

const _ali = AppUser(uid: 'u1', name: 'Ali', email: 'ali@example.com');

Widget _app(HabitStore store, HevySync hevy,
        {AuthService? auth, CloudBackend? cloud, Locale? locale}) =>
    SeriTakipApp(
      store: store,
      hevy: hevy,
      auth: auth ?? FakeAuth(),
      cloud: CloudSync(store, cloud ?? MemoryCloud()),
      now: () => DateTime(2026, 11, 24, 9),
      locale: locale ?? const Locale('tr'),
    );

Future<void> _pumpFor(WidgetTester tester, [int ms = 1000]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  group('seri hesaplama', () {
    final today = DateTime(2026, 11, 24);

    test('boşken 0', () {
      expect(currentStreak({}, today), 0);
      expect(bestStreak({}), 0);
    });

    test('bugün işaretli değilse dünden saymaya devam eder', () {
      final days = {'2026-11-21', '2026-11-22', '2026-11-23'};
      expect(currentStreak(days, today), 3);
    });

    test('bugün dahil sayar, ay geçişinde çalışır', () {
      final days = {'2026-10-31', '2026-11-01', '2026-11-02'};
      expect(currentStreak(days, DateTime(2026, 11, 2)), 3);
    });

    test('boşluk seriyi bozar, en uzun seri korunur', () {
      final days = {
        '2026-11-10', '2026-11-11', '2026-11-12', '2026-11-13',
        '2026-11-23', '2026-11-24',
      };
      expect(currentStreak(days, today), 2);
      expect(bestStreak(days), 4);
    });
  });

  group('HabitStore', () {
    test('günde yalnızca bir kez işaretlenir', () async {
      final (store, _) = await _setup({});
      final d = DateTime(2026, 11, 24, 15, 30);
      expect(await store.markDone(Habit.diet, d), isTrue);
      expect(await store.markDone(Habit.diet, DateTime(2026, 11, 24, 23)),
          isFalse);
      expect(store.days(Habit.diet), {'2026-11-24'});
      expect(store.isDone(Habit.workout, d), isFalse);
      await store.unmark(Habit.diet, d);
      expect(store.days(Habit.diet), isEmpty);
    });

    test('başlangıç günü en eski işaretli güne uzar', () async {
      final (store, _) = await _setup({
        'baslangic_gunu': '2026-11-20',
        'antrenman_gunleri': ['2026-11-15'],
      });
      expect(store.startDate(DateTime(2026, 11, 24)), DateTime(2026, 11, 15));
      expect(daysBetween(DateTime(2026, 10, 20), DateTime(2026, 11, 24)), 35);
    });
  });

  group('Hevy', () {
    final now = DateTime(2026, 11, 24, 18);

    Map<String, Object> workout(String start) =>
        {'id': start, 'title': 'Push', 'start_time': start};

    test('geçersiz anahtar kaydedilmez', () async {
      final (_, hevy) = await _setup({},
          client: MockClient((r) async => http.Response('', 401)), now: now);
      final r = await hevy.connect('yanlis');
      expect(r.status, HevyStatus.invalidKey);
      expect(await hevy.isConnected(), isFalse);
    });

    test('son 30 günün antrenmanlarını işaretler, eskileri atlar', () async {
      final requests = <Uri>[];
      final client = MockClient((r) async {
        requests.add(r.url);
        expect(r.headers['api-key'], 'anahtar');
        if (r.url.path == '/v1/workouts/count') {
          return http.Response('{"workout_count": 3}', 200);
        }
        final page = int.parse(r.url.queryParameters['page']!);
        final workouts = page == 1
            ? [
                workout('2026-11-23T17:00:00Z'),
                workout('2026-11-23T08:00:00Z'), // aynı gün, tek tik
                workout('2026-11-20T10:00:00Z'),
              ]
            : [workout('2026-09-01T10:00:00Z')]; // 30 günden eski
        return http.Response(
            jsonEncode({'page': page, 'page_count': 2, 'workouts': workouts}),
            200);
      });
      final (store, hevy) = await _setup({}, client: client, now: now);

      final r = await hevy.connect('  anahtar ');
      expect(r.status, HevyStatus.ok);
      expect(r.added, 2);
      expect(store.days(Habit.workout), {'2026-11-23', '2026-11-20'});
      expect(store.days(Habit.diet), isEmpty);
      expect(await hevy.isConnected(), isTrue);
      expect(hevy.lastSync, now);
      expect(requests.last.queryParameters['pageSize'], '10');

      // Tekrar eşitlemek aynı günleri bir daha eklemez.
      expect((await hevy.sync()).added, 0);

      await hevy.disconnect();
      expect(await hevy.isConnected(), isFalse);
    });

    test('ağ hatası tikleri bozmaz', () async {
      final (store, hevy) = await _setup({},
          client: MockClient((_) => throw Exception('çevrimdışı')),
          key: 'anahtar',
          now: now);
      expect((await hevy.sync()).status, HevyStatus.networkError);
      expect(store.days(Habit.workout), isEmpty);
      expect(hevy.lastSync, isNull);
    });
  });

  testWidgets('butona basınca tik atılır ve tekrar basılamaz', (tester) async {
    final (store, hevy) = await _setup({
      'giris_atlandi': true,
      'diyet_gunleri': ['2026-11-22', '2026-11-23'],
    });
    await tester.pumpWidget(_app(store, hevy));
    await _pumpFor(tester, 300);

    // Yol 22 Kasım'da başlar: bugün 3. gün.
    expect(find.byKey(const ValueKey('path_map')), findsOneWidget);
    expect(find.text('Gün 3'), findsOneWidget);
    expect(find.text('BUGÜN'), findsOneWidget);
    expect(find.text('🥗 DİYET'), findsOneWidget);
    expect(find.text('💪 ANTRENMAN'), findsOneWidget);
    expect(
        tester.widget<Text>(find.byKey(const ValueKey('streak_diet'))).data,
        '2');

    await tester.tap(find.byKey(const ValueKey('btn_diet')));
    await _pumpFor(tester, 500);

    expect(store.isDone(Habit.diet, DateTime(2026, 11, 24)), isTrue);
    expect(find.text('✓ DİYET'), findsOneWidget);
    expect(find.textContaining('Diyet serin 3 gün'), findsOneWidget);
    expect(
        tester.widget<Text>(find.byKey(const ValueKey('streak_diet'))).data,
        '3');

    // İkinci dokunuş hiçbir şey değiştirmez.
    await tester.tap(find.byKey(const ValueKey('btn_diet')));
    await _pumpFor(tester, 500);
    expect(store.days(Habit.diet).length, 3);

    // İkisi de yapılınca altın "mükemmel gün".
    await tester.tap(find.byKey(const ValueKey('btn_workout')));
    await _pumpFor(tester);
    expect(store.isDone(Habit.workout, DateTime(2026, 11, 24)), isTrue);
    expect(find.textContaining('Mükemmel gün'), findsOneWidget);
  });

  testWidgets('İngilizce dilde metinler İngilizce', (tester) async {
    final (store, hevy) = await _setup({'giris_atlandi': true});
    await tester.pumpWidget(_app(store, hevy, locale: const Locale('en')));
    await _pumpFor(tester, 300);
    expect(find.text("Don't break the streak!"), findsOneWidget);
    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('Day 1'), findsOneWidget);
    expect(find.text('🥗 DIET'), findsOneWidget);
    expect(find.text('Tuesday, November 24'), findsOneWidget);

    // Ayarlar -> Hevy ayar sayfası açılır.
    await tester.tap(find.byKey(const ValueKey('settings_button')));
    await _pumpFor(tester, 600);
    expect(find.text('Not signed in: your checks are only on this phone'),
        findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('settings_hevy')));
    await _pumpFor(tester, 800);
    expect(find.text('Hevy connection'), findsOneWidget);
    expect(find.byKey(const ValueKey('hevy_key_field')), findsOneWidget);
  });

  group('Google girişi ve bulut yedekleme', () {
    testWidgets('ilk açılışta giriş ekranı, atlayınca ana ekran',
        (tester) async {
      final (store, hevy) = await _setup({});
      await tester.pumpWidget(_app(store, hevy));
      await _pumpFor(tester, 300);
      expect(find.text('GOOGLE İLE DEVAM ET'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('skip_login')));
      await _pumpFor(tester, 300);
      expect(find.text('BUGÜN'), findsOneWidget);
      expect(store.loginSkipped, isTrue);
    });

    testWidgets('Google ile girişte bulut ve yerel tikler birleşir',
        (tester) async {
      final (store, hevy) = await _setup({
        'antrenman_gunleri': ['2026-11-24'],
      });
      final cloud = MemoryCloud()
        ..docs['u1'] = {
          'diet': ['2026-11-22', '2026-11-23'],
          'workout': <String>[],
          'start': '2026-11-22',
        };
      final auth = FakeAuth(nextUser: _ali);
      await tester.pumpWidget(_app(store, hevy, auth: auth, cloud: cloud));
      await _pumpFor(tester, 300);

      await tester.tap(find.byKey(const ValueKey('google_login')));
      await _pumpFor(tester, 500);

      // Ana ekran açıldı, buluttaki diyet serisi geldi, yerel tik korundu.
      expect(find.text('Gün 3'), findsOneWidget);
      expect(store.days(Habit.diet), {'2026-11-22', '2026-11-23'});
      expect(store.days(Habit.workout), {'2026-11-24'});
      expect(cloud.docs['u1']!['workout'], ['2026-11-24']);

      // Yeni tik buluta yazılır.
      await tester.tap(find.byKey(const ValueKey('btn_diet')));
      await _pumpFor(tester, 500);
      expect(cloud.docs['u1']!['diet'],
          ['2026-11-22', '2026-11-23', '2026-11-24']);

      // Çıkış: veriler hesapta kalır, telefondan silinir, giriş ekranı döner.
      await tester.tap(find.byKey(const ValueKey('settings_button')));
      await _pumpFor(tester, 600);
      expect(find.text('ali@example.com'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('settings_sign_out')));
      await _pumpFor(tester, 600);
      await tester.tap(find.byKey(const ValueKey('confirm_sign_out')));
      await _pumpFor(tester, 600);
      expect(auth.user, isNull);
      expect(store.days(Habit.diet), isEmpty);
      expect(cloud.docs['u1']!['diet'], hasLength(3));
      expect(find.text('GOOGLE İLE DEVAM ET'), findsOneWidget);
    });

    testWidgets('giriş başarısız olursa hata gösterilir', (tester) async {
      final (store, hevy) = await _setup({});
      final auth = FakeAuth(nextUser: _ali)..fail = true;
      await tester.pumpWidget(_app(store, hevy, auth: auth));
      await _pumpFor(tester, 300);
      await tester.tap(find.byKey(const ValueKey('google_login')));
      await _pumpFor(tester, 300);
      expect(find.textContaining('Giriş yapılamadı'), findsOneWidget);
    });

    test('buluttan okunamazsa buluttaki veri ezilmez', () async {
      final (store, _) = await _setup({
        'diyet_gunleri': ['2026-11-24'],
      });
      final cloud = MemoryCloud()
        ..offline = true
        ..docs['u1'] = {
          'diet': ['2026-11-01'],
        };
      final sync = CloudSync(store, cloud);
      expect(await sync.attach('u1'), isFalse);
      await store.markDone(Habit.workout, DateTime(2026, 11, 24));
      expect(cloud.saves, 0);
      expect(cloud.docs['u1']!['diet'], ['2026-11-01']);

      // İnternet gelince birleştirip yazar.
      cloud.offline = false;
      expect(await sync.attach('u1'), isTrue);
      expect(cloud.docs['u1']!['diet'], ['2026-11-01', '2026-11-24']);
      expect(store.startDate(DateTime(2026, 11, 24)), DateTime(2026, 11, 1));
    });
  });
}
