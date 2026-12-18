import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_flutter/core/constants/app_constants.dart';
import 'package:mobile_flutter/core/notifications/push_config.dart';

void main() {
  String release(String url) =>
      AppConstants.resolveApiUrl(url, release: true, androidEmulator: false);

  test('development targets an emulator or a loopback server', () {
    for (final android in [true, false]) {
      final url = AppConstants.resolveApiUrl(
        '',
        release: false,
        androidEmulator: android,
      );
      expect(Uri.parse(url).host, android ? '10.0.2.2' : '127.0.0.1');
      expect(Uri.parse(url).path, '/api/');
    }
  });

  test(
    'release URLs are explicit HTTPS roots without embedded credentials',
    () {
      expect(release('https://example.test/api'), 'https://example.test/api/');
      for (final url in [
        '',
        'http://example.test/api',
        'https://example.test',
        'https://user@example.test/api/',
        'https://example.test/api/?a=1',
      ]) {
        expect(() => release(url), throwsStateError);
      }
    },
  );

  test('a fresh checkout does not need Firebase', () {
    expect(PushConfig.enabled, isFalse);
    expect(PushConfig.ready, isFalse);
  });
}
