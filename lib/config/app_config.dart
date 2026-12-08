/// Ilova sozlamalari. Hech qanday maxfiy kalit bu yerda YO'Q —
/// faqat o'z backendimiz manzili.
///
/// Manzilni build vaqtida berish:
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
///   flutter build apk --release --dart-define=API_BASE_URL=https://api.sizning-domen.uz
class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    // Android emulyatoridan kompyuterdagi localhost:8000 ga
    defaultValue: 'http://10.0.2.2:8000',
  );

  static const String apiPrefix = '/api/v1';
  static const Duration requestTimeout = Duration(seconds: 90);
  static const String appName = 'Farid AI';
}
