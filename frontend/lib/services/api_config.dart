class ApiConfig {
  ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'FMS_API_URL',
    defaultValue: 'http://127.0.0.1:5000',
  );
}
