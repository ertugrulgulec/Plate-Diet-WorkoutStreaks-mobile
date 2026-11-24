import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import 'config.dart';

class ApiException implements Exception {
  ApiException(this.statusCode, [this.message]);
  final int statusCode;
  final String? message;

  bool get unauthorized => statusCode == 401;

  @override
  String toString() => 'ApiException($statusCode, $message)';
}

/// Yalnızca sunucumuzun sertifikasına güvenen HTTP istemcisi.
http.Client pinnedHttpClient() {
  final client = HttpClient(context: SecurityContext(withTrustedRoots: false))
    ..connectionTimeout = const Duration(seconds: 10)
    ..badCertificateCallback = (cert, host, port) =>
        host == AppConfig.apiHost &&
        port == AppConfig.apiPort &&
        sha256.convert(cert.der).toString() == AppConfig.certSha256;
  return IOClient(client);
}

/// Seri Takip sunucusunun API'si (server/seri_api.py).
class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? pinnedHttpClient();

  final http.Client _client;
  static final _base =
      Uri(scheme: 'https', host: AppConfig.apiHost, port: AppConfig.apiPort);

  Future<Map<String, dynamic>> _send(String method, String path,
      {Object? body, String? token}) async {
    final req = http.Request(method, _base.replace(path: path));
    req.headers['accept'] = 'application/json';
    if (token != null) req.headers['authorization'] = 'Bearer $token';
    if (body != null) {
      req.headers['content-type'] = 'application/json';
      req.body = jsonEncode(body);
    }
    final res = await http.Response.fromStream(
        await _client.send(req).timeout(const Duration(seconds: 20)));
    Map<String, dynamic> json;
    try {
      json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      json = const {};
    }
    if (res.statusCode != 200) {
      throw ApiException(res.statusCode, json['error']?.toString());
    }
    return json;
  }

  /// Google ID token'ıyla giriş; sunucu oturum anahtarı ve kullanıcıyı döner.
  Future<Map<String, dynamic>> loginWithGoogle(String idToken) =>
      _send('POST', '/v1/auth/google', body: {'idToken': idToken});

  Future<void> logout(String token) =>
      _send('POST', '/v1/auth/logout', body: const {}, token: token);

  Future<Map<String, dynamic>> getData(String token) =>
      _send('GET', '/v1/data', token: token);

  Future<void> putData(String token, Map<String, Object?> data) =>
      _send('PUT', '/v1/data', body: data, token: token);
}
