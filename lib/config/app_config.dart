class AppConfig {
  static const _url = String.fromEnvironment('SUPABASE_URL');
  static const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static String get supabaseUrl => _url.replaceAll(RegExp(r'/+$'), '');

  static bool get isConfigured => _url.isNotEmpty && anonKey.isNotEmpty;
}
