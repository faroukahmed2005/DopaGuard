/// App-wide settings.
class AppConfig {
  AppConfig._();

  static const appVersion = '1.0.0';

  /// The DopaGuard server (FastAPI on Railway). Another server: `--dart-define=API_URL=https://…/api/v1`.
  static const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'https://dopaguard-backend-production.up.railway.app/api/v1');
}
