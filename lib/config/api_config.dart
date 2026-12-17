class ApiConfig {
  ApiConfig._();

  // Android emulator: http://10.0.2.2:8000/api
  // Override with --dart-define=API_BASE_URL=https://your-domain/api
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api',
  );

  static const Duration requestTimeout = Duration(seconds: 20);
}
