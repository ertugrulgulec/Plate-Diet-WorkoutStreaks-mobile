import 'api_client.dart';
import 'auth.dart';
import 'habit_store.dart';

/// Kullanıcının bulut kaydı.
abstract class CloudBackend {
  Future<Map<String, dynamic>?> load(String uid);
  Future<void> save(String uid, Map<String, Object?> data);
}

/// Kendi sunucumuzdaki kayıt (server/seri_api.py, /v1/data).
class ApiBackend implements CloudBackend {
  ApiBackend(this.api, this.auth);
  final ApiClient api;
  final SessionAuth auth;

  Future<T> _withToken<T>(Future<T> Function(String token) f) async {
    final token = auth.sessionToken;
    if (token == null) throw ApiException(401);
    try {
      return await f(token);
    } on ApiException catch (e) {
      if (e.unauthorized) await auth.sessionExpired();
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>?> load(String uid) => _withToken((t) async {
        final data = await api.getData(t);
        return data.isEmpty ? null : data;
      });

  @override
  Future<void> save(String uid, Map<String, Object?> data) =>
      _withToken((t) => api.putData(t, data));
}

/// Yerel tikleri Google hesabına yedekler.
///
/// Girişte buluttaki kayıt yereldekiyle birleştirilir (iki taraftaki
/// tüm günler korunur); sonra her değişiklik buluta yazılır. Buluttan
/// okuma başarısız olursa (ör. internet yok) buluttaki veriyi ezmemek
/// için hiçbir şey yazılmaz; uygulama tekrar açıldığında yeniden denenir.
class CloudSync {
  CloudSync(this.store, this.backend);

  final HabitStore store;
  final CloudBackend backend;
  String? _uid;
  bool _loaded = false;

  bool get isActive => _uid != null && _loaded;

  /// Girişten sonra ve her açılışta çağrılır. Yerel veri değiştiyse true.
  Future<bool> attach(String uid) async {
    if (_uid != uid) {
      _uid = uid;
      _loaded = false;
    }
    store.onChanged = push;
    Map<String, dynamic>? remote;
    try {
      remote = await backend.load(uid);
    } catch (_) {
      return false;
    }
    _loaded = true;
    final changed = remote != null && await store.mergeFrom(remote);
    await push();
    return changed;
  }

  Future<void> push() async {
    final uid = _uid;
    if (uid == null || !_loaded) return;
    try {
      await backend.save(uid, store.exportData());
    } catch (_) {
      // Bir sonraki değişiklikte ya da açılışta tekrar yazılır.
    }
  }

  void detach() {
    _uid = null;
    _loaded = false;
    store.onChanged = null;
  }
}
