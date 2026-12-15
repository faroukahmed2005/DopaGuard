/// App-wide settings.
class AppConfig {
  AppConfig._();

  static const appVersion = '1.0.0';

  /// Server URL used until the user changes it in Settings → Server URL.
  /// Build with `--dart-define=API_URL=https://<your-tunnel>/api/v1`.
  static const defaultApiUrl = String.fromEnvironment('API_URL');

  /// Optional fixed device id (a demo build tied to data prepared on the server).
  /// Build with `--dart-define=DEVICE_ID=<uuid>`; empty = a random id on first launch.
  static const fixedDeviceId = String.fromEnvironment('DEVICE_ID');
}
