/// App-wide settings.
class AppConfig {
  AppConfig._();
  static const appVersion = '6.5.0';
  static const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'https://dopaguard-backend-production.up.railway.app/api/v1');
}
