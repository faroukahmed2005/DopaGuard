/// App-wide settings.
class AppConfig {
  AppConfig._();

  static const appVersion = '1.0.0';

  /// Server URL used until the user changes it in Settings → Server URL.
  /// Build with `--dart-define=API_URL=https://<your-tunnel>/api/v1`.
  static const defaultApiUrl = String.fromEnvironment('API_URL');
}
