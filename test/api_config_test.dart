import 'package:flutter_test/flutter_test.dart';
import 'package:gen_z_personal_finance_tracker/utils/api_config.dart';

void main() {
  group('ApiConfig (ERR-011 regression)', () {
    test('uses browser origin on Web and strips trailing slash', () {
      expect(
        ApiConfig.resolveBaseUrl(
          isWeb: true,
          currentOrigin: 'https://finpal-v2.vercel.app/',
          configuredServerUrl: 'http://10.0.2.2:3000',
        ),
        'https://finpal-v2.vercel.app',
      );

      expect(
        ApiConfig.resolveBaseUrl(
          isWeb: true,
          currentOrigin: 'file://',
          configuredServerUrl: 'http://10.0.2.2:3000',
        ),
        'http://localhost:3000',
      );
    });

    test('uses configured server URL on Native/Mobile and falls back cleanly', () {
      expect(
        ApiConfig.resolveBaseUrl(
          isWeb: false,
          currentOrigin: 'http://localhost',
          configuredServerUrl: 'https://finpal-v2.vercel.app/',
        ),
        'https://finpal-v2.vercel.app',
      );

      expect(
        ApiConfig.resolveBaseUrl(
          isWeb: false,
          currentOrigin: 'http://localhost',
          configuredServerUrl: '',
        ),
        'http://10.0.2.2:3000',
      );
    });
  });
}
