class ApiConfig {
  static const String emulatorBaseUrl = 'http://10.0.2.2:3000';
  static const String localhostBaseUrl = 'http://localhost:3000';
  static const String productionBaseUrl =
      'https://trusmebro-aoms-backend.onrender.com';

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: emulatorBaseUrl,
  );

  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 20);

  static String normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return baseUrl;
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }
}
