// Canlı sunucuya karşı sertifika sabitlemeyi dener (ağ gerekir).
// Çalıştırma: flutter test tool/server_check_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:seri_takip/api_client.dart';
import 'package:seri_takip/config.dart';

void main() {
  test('sabitlenmiş istemci sunucuya bağlanır', () async {
    final res = await pinnedHttpClient().get(Uri.parse(
        'https://${AppConfig.apiHost}:${AppConfig.apiPort}/health'));
    expect(res.statusCode, 200);
    expect(res.body, contains('true'));
  });

  test('oturumsuz veri isteği 401 döner', () async {
    expect(
      () => ApiClient().getData('uydurma'),
      throwsA(isA<ApiException>().having((e) => e.unauthorized, '401', true)),
    );
  });

  test('normal istemci sertifikaya güvenmez', () async {
    expect(
      () => http.get(Uri.parse(
          'https://${AppConfig.apiHost}:${AppConfig.apiPort}/health')),
      throwsA(anything),
    );
  });
}
