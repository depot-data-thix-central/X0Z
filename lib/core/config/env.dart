// lib/core/config/env.dart
class Env {
  const Env._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Verrouillage automatique après inactivité (minutes).
  static const inactivityMinutes =
      int.fromEnvironment('INACTIVITY_MINUTES', defaultValue: 15);

  /// MFA TOTP — désactivé temporairement (MVP).
  /// Réactiver : --dart-define=MFA_ENABLED=true
  /// (+ réactiver TOTP dans Supabase → Authentication → MFA).
  static const mfaEnabled =
      bool.fromEnvironment('MFA_ENABLED', defaultValue: false);

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
