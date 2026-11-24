import 'dart:async';
import 'dart:convert';

import 'package:google_sign_in/google_sign_in.dart';

import 'api_client.dart';
import 'config.dart';
import 'hevy_sync.dart' show SecretStore;

/// Giriş yapmış kullanıcı.
class AppUser {
  const AppUser({required this.uid, this.name, this.email, this.photoUrl});
  final String uid;
  final String? name;
  final String? email;
  final String? photoUrl;

  Map<String, Object?> toJson() =>
      {'uid': uid, 'name': name, 'email': email, 'picture': photoUrl};

  static AppUser fromJson(Map<String, dynamic> j) => AppUser(
        uid: j['uid'] as String,
        name: j['name'] as String?,
        email: j['email'] as String?,
        photoUrl: j['picture'] as String?,
      );
}

abstract class AuthService {
  AppUser? get current;
  Stream<AppUser?> changes();

  /// Google hesabı seçtirip giriş yapar. Kullanıcı vazgeçerse null döner.
  Future<AppUser?> signInWithGoogle();
  Future<void> signOut();
}

/// Oturumu sunucunun verdiği anahtarı tutar (yedekleme bunu kullanır).
abstract class SessionAuth implements AuthService {
  String? get sessionToken;

  /// Sunucu oturumu geçersiz sayarsa (401) çağrılır.
  Future<void> sessionExpired();
}

/// Google hesap seçici + kendi sunucumuz.
///
/// Google'dan alınan ID token sunucuya gönderilir; sunucu Google ile
/// doğrulayıp kendi oturum anahtarını verir. Anahtar ve kullanıcı bilgisi
/// telefonun şifreli deposunda saklanır.
class ServerAuthService implements SessionAuth {
  ServerAuthService._(this._api, this._secrets, this._token, this._user);

  static Future<ServerAuthService> load(
      ApiClient api, SecretStore secrets) async {
    String? token;
    AppUser? user;
    try {
      final raw = await secrets.read();
      if (raw != null) {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        token = j['token'] as String?;
        user = AppUser.fromJson(j['user'] as Map<String, dynamic>);
      }
    } catch (_) {
      // bozuk kayıt: girişsiz başla
    }
    return ServerAuthService._(api, secrets, token, token == null ? null : user);
  }

  final ApiClient _api;
  final SecretStore _secrets;
  String? _token;
  AppUser? _user;
  final _ctrl = StreamController<AppUser?>.broadcast();
  final _google = GoogleSignIn.instance;
  Future<void>? _init;

  Future<void> _ensureInit() => _init ??= _google.initialize(
      serverClientId: AppConfig.googleWebClientId.isEmpty
          ? null
          : AppConfig.googleWebClientId);

  @override
  AppUser? get current => _user;

  @override
  String? get sessionToken => _token;

  @override
  Stream<AppUser?> changes() => _ctrl.stream;

  @override
  Future<AppUser?> signInWithGoogle() async {
    if (AppConfig.googleWebClientId.isEmpty) {
      throw StateError('GOOGLE_WEB_CLIENT_ID ayarlanmamış');
    }
    await _ensureInit();
    final GoogleSignInAccount account;
    try {
      account = await _google.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
    final idToken = account.authentication.idToken;
    if (idToken == null) throw StateError('Google ID token gelmedi');

    final res = await _api.loginWithGoogle(idToken);
    final token = res['token'] as String;
    final user = AppUser.fromJson(res['user'] as Map<String, dynamic>);
    await _secrets.write(jsonEncode({'token': token, 'user': user.toJson()}));
    _token = token;
    _user = user;
    _ctrl.add(user);
    return user;
  }

  Future<void> _clear() async {
    _token = null;
    _user = null;
    await _secrets.write(null);
  }

  @override
  Future<void> signOut() async {
    final token = _token;
    await _clear();
    if (token != null) {
      try {
        await _api.logout(token);
      } catch (_) {
        // çevrimdışıysa oturum sunucuda süresi dolunca silinir
      }
    }
    try {
      await _ensureInit();
      await _google.signOut();
    } catch (_) {}
  }

  @override
  Future<void> sessionExpired() async {
    await _clear();
    _ctrl.add(null);
  }
}
