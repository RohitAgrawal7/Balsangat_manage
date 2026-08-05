/// Backend base URL (no trailing slash).
/// Override at build time:
/// `flutter run --dart-define=API_BASE=https://your-api.example.com`
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE',
    defaultValue: 'https://attendencebackend-production.up.railway.app',
  );

  /// Optional — must match Backend `API_KEY` if that is set.
  static const String apiKey = String.fromEnvironment('API_KEY');
}
