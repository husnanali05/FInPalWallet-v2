/// Resolves the backend API base URL consistently across Web and Native platforms.
class ApiConfig {
  ApiConfig._();

  static const String defaultWebBaseUrl = 'http://localhost:3000';
  static const String defaultNativeBaseUrl = 'http://10.0.2.2:3000';

  static String resolveBaseUrl({
    required bool isWeb,
    required String currentOrigin,
    required String configuredServerUrl,
  }) {
    final candidate = isWeb ? currentOrigin.trim() : configuredServerUrl.trim();
    if (candidate.startsWith('http://') || candidate.startsWith('https://')) {
      return candidate.replaceFirst(RegExp(r'/+$'), '');
    }
    return isWeb ? defaultWebBaseUrl : defaultNativeBaseUrl;
  }
}
