/// All build-time configuration in one place.
///
/// Values come from `--dart-define-from-file=env.json`, so secrets are never
/// hard-coded in source. `String.fromEnvironment` must be called with a
/// constant name, which is why each value is listed explicitly.
class Config {
  Config._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const googleApiKey = String.fromEnvironment('GOOGLE_API_KEY');
  static const androidPackage = String.fromEnvironment('ANDROID_PACKAGE');
  static const androidCertSha1 = String.fromEnvironment('ANDROID_CERT_SHA1');
  static const iosBundleId = String.fromEnvironment('IOS_BUNDLE_ID');

  /// Fails fast with a readable message instead of letting Supabase crash
  /// later with an obscure error when the app was started without env.json.
  static void assertConfigured() {
    final missing = <String>[
      if (supabaseUrl.isEmpty) 'SUPABASE_URL',
      if (supabaseAnonKey.isEmpty) 'SUPABASE_ANON_KEY',
    ];
    if (missing.isNotEmpty) {
      throw ConfigurationException(
        'Missing configuration: ${missing.join(', ')}.\n'
        'Run with --dart-define-from-file=env.json '
        '(copy env.example.json to env.json and fill in the values).',
      );
    }
  }
}

class ConfigurationException implements Exception {
  ConfigurationException(this.message);

  final String message;

  @override
  String toString() => message;
}
