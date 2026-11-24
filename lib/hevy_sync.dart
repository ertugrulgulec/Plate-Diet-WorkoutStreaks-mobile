import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'habit_store.dart';

/// Hevy API anahtarının saklandığı yer.
abstract class SecretStore {
  Future<String?> read();
  Future<void> write(String? value);
}

/// Android Keystore ile şifreli saklama.
class SecureSecretStore implements SecretStore {
  SecureSecretStore([this._key = 'hevy_api_key']);
  final String _key;
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String? value) => value == null
      ? _storage.delete(key: _key)
      : _storage.write(key: _key, value: value);
}

/// Testler için bellekte saklama.
class MemorySecretStore implements SecretStore {
  MemorySecretStore([this._value]);
  String? _value;

  @override
  Future<String?> read() async => _value;

  @override
  Future<void> write(String? value) async => _value = value;
}

enum HevyStatus { ok, invalidKey, networkError }

class HevyResult {
  const HevyResult(this.status, [this.added = 0]);
  final HevyStatus status;

  /// Yeni işaretlenen antrenman günü sayısı.
  final int added;
}

/// Hevy'de kaydedilen antrenmanları "Antrenman" tikine çevirir.
/// Hevy Pro kullanıcısının kişisel API anahtarıyla çalışır:
/// https://developers.hevy.com/docs
class HevySync {
  HevySync({
    required this.store,
    required this.secrets,
    required this.prefs,
    http.Client? client,
    DateTime Function()? now,
  })  : _client = client ?? http.Client(),
        _now = now ?? DateTime.now;

  final HabitStore store;
  final SecretStore secrets;
  final SharedPreferences prefs;
  final http.Client _client;
  final DateTime Function() _now;

  static const _host = 'api.hevyapp.com';
  static const _lastSyncKey = 'hevy_son_esitleme';

  /// İlk bağlanışta geriye doğru kaç günlük antrenman alınacağı.
  static const firstSyncDays = 30;

  /// Hevy listeleme uç noktasının izin verdiği en büyük sayfa boyutu.
  static const _pageSize = 10;
  static const _maxPages = 30;

  Future<bool> isConnected() async =>
      (await secrets.read())?.isNotEmpty ?? false;

  DateTime? get lastSync {
    final s = prefs.getString(_lastSyncKey);
    return s == null ? null : DateTime.tryParse(s);
  }

  Future<http.Response> _get(
          String key, String path, Map<String, String> query) =>
      _client
          .get(Uri.https(_host, path, query),
              headers: {'api-key': key, 'accept': 'application/json'})
          .timeout(const Duration(seconds: 15));

  static bool _unauthorized(int code) => code == 401 || code == 403;

  /// Anahtarı doğrular, kaydeder ve ilk eşitlemeyi yapar.
  Future<HevyResult> connect(String rawKey) async {
    final key = rawKey.trim();
    if (key.isEmpty) return const HevyResult(HevyStatus.invalidKey);
    try {
      final r = await _get(key, '/v1/workouts/count', const {});
      if (_unauthorized(r.statusCode)) {
        return const HevyResult(HevyStatus.invalidKey);
      }
      if (r.statusCode != 200) {
        return const HevyResult(HevyStatus.networkError);
      }
    } catch (_) {
      return const HevyResult(HevyStatus.networkError);
    }
    await secrets.write(key);
    await prefs.remove(_lastSyncKey);
    return sync();
  }

  Future<void> disconnect() async {
    await secrets.write(null);
    await prefs.remove(_lastSyncKey);
  }

  /// Son eşitlemeden bu yana (ilk seferde son 30 gün) yapılan
  /// antrenmanların günlerini işaretler. Silinen Hevy antrenmanları
  /// buradaki tiki kaldırmaz.
  Future<HevyResult> sync() async {
    final key = await secrets.read();
    if (key == null || key.isEmpty) {
      return const HevyResult(HevyStatus.invalidKey);
    }
    final now = _now();
    final last = lastSync;
    final cutoff = last != null
        ? last.subtract(const Duration(days: 2))
        : now.subtract(const Duration(days: firstSyncDays));

    var added = 0;
    try {
      for (var page = 1; page <= _maxPages; page++) {
        final r = await _get(key, '/v1/workouts',
            {'page': '$page', 'pageSize': '$_pageSize'});
        if (_unauthorized(r.statusCode)) {
          return const HevyResult(HevyStatus.invalidKey);
        }
        if (r.statusCode == 404) break; // hiç antrenman yok
        if (r.statusCode != 200) {
          return const HevyResult(HevyStatus.networkError);
        }
        final body = jsonDecode(r.body) as Map<String, dynamic>;
        final workouts = (body['workouts'] as List?) ?? const [];

        // Liste yeniden eskiye sıralı; bu sayfada sınırdan yeni antrenman
        // kalmadıysa daha eski sayfalara bakmaya gerek yok.
        var anyRecent = false;
        for (final w in workouts) {
          final start = DateTime.tryParse(
              (w as Map<String, dynamic>)['start_time']?.toString() ?? '');
          if (start == null) continue;
          final local = start.toLocal();
          if (local.isBefore(cutoff)) continue;
          anyRecent = true;
          if (await store.markDone(Habit.workout, local)) added++;
        }
        final pageCount = (body['page_count'] as num?)?.toInt() ?? page;
        if (!anyRecent || page >= pageCount) break;
      }
    } catch (_) {
      return const HevyResult(HevyStatus.networkError);
    }
    await prefs.setString(_lastSyncKey, now.toIso8601String());
    return HevyResult(HevyStatus.ok, added);
  }
}
