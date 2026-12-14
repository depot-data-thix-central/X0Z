class Env {
  const Env._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Verrouillage automatique après inactivité (minutes).
  static const inactivityMinutes =
      int.fromEnvironment('INACTIVITY_MINUTES', defaultValue: 15);

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
