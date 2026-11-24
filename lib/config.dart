/// Sunucu ve Google girişi ayarları.
class AppConfig {
  static const apiHost = '161.35.78.22';
  static const apiPort = 8443;

  /// Sunucunun kendi ürettiğimiz TLS sertifikasının SHA-256 parmak izi.
  /// Uygulama yalnızca bu sertifikaya güvenir (sertifika sabitleme).
  /// Sunucuda: openssl x509 -in /opt/seri-takip/tls/cert.pem -noout
  ///           -fingerprint -sha256
  static const certSha256 =
      '107bf62e7f31535d9956047076b9c329e128b9ea9e28bc83d0560e98bc812ea0';

  /// Google Cloud Console'daki "Web application" türü OAuth istemci
  /// kimliği. Google giriş token'ı bu kimlik için üretilir; sunucudaki
  /// GOOGLE_CLIENT_IDS ile aynı olmalıdır.
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue:
        '198189044563-l0gm1ph3u30rk246t269oavq8tdt0o7n.apps.googleusercontent.com',
  );
}
