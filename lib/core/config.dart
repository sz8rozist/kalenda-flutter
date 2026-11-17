/// Build-idejű beállítások: `flutter run --dart-define=API_BASE_URL=https://kalenda.example`.
class AppConfig {
  /// Az Android emulátorból a gép localhostja a 10.0.2.2.
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8080');

  /// A webes felület alapcíme (az előfizetés kezeléséhez); alapból az API címe.
  static const webBaseUrl = String.fromEnvironment('WEB_BASE_URL', defaultValue: apiBaseUrl);

  /// Az API-nak küldött kliensverzió (minimum-verzió ellenőrzéshez).
  static const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');
}
