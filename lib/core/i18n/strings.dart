import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppLang { fr, en }

class LangNotifier extends Notifier<AppLang> {
  @override
  AppLang build() => AppLang.fr;

  void toggle() => state = state == AppLang.fr ? AppLang.en : AppLang.fr;
}

final langProvider = NotifierProvider<LangNotifier, AppLang>(LangNotifier.new);

// [fr, en]
const Map<String, List<String>> _t = {
  'app_title': ['SONATHIX Cyber Console', 'SONATHIX Cyber Console'],
  'dashboard': ['Tableau de bord', 'Dashboard'],
  'alerts': ['Alertes', 'Alerts'],
  'incidents': ['Incidents', 'Incidents'],
  'devices': ['Appareils', 'Devices'],
  'sign_in': ['Se connecter', 'Sign in'],
  'sign_out': ['Se déconnecter', 'Sign out'],
  'email': ['E-mail', 'Email'],
  'password': ['Mot de passe', 'Password'],
  'required': ['Champ requis', 'Required field'],
  'bad_credentials': ['Identifiants invalides', 'Invalid credentials'],
  'too_many': [
    'Trop de tentatives. Réessayez dans 30 secondes.',
    'Too many attempts. Retry in 30 seconds.'
  ],
  'network_error': ['Erreur réseau', 'Network error'],
  'locked_inactivity': [
    'Session verrouillée après inactivité.',
    'Session locked after inactivity.'
  ],
  'mfa_verify_title': ['Vérification en deux étapes', 'Two-step verification'],
  'mfa_enroll_title': ['Activer le MFA', 'Enable MFA'],
  'mfa_enroll_help': [
    'Scannez le QR code avec votre application d\'authentification, puis saisissez le code à 6 chiffres.',
    'Scan the QR code with your authenticator app, then enter the 6-digit code.'
  ],
  'mfa_code': ['Code à 6 chiffres', '6-digit code'],
  'mfa_invalid': ['Code invalide', 'Invalid code'],
  'verify': ['Vérifier', 'Verify'],
  'secret_key': ['Clé secrète', 'Secret key'],
  'new_alerts': ['Nouvelles alertes', 'New alerts'],
  'critical_open': ['Critiques ouvertes', 'Open critical'],
  'open_incidents': ['Incidents ouverts', 'Open incidents'],
  'device_issues': ['Appareils à surveiller', 'Devices at risk'],
  'recent_alerts': ['Alertes récentes', 'Recent alerts'],
  'severity_dist': ['Répartition par gravité', 'Severity breakdown'],
  'create_incident': ['Créer un incident', 'Create incident'],
  'false_positive': ['Faux positif', 'False positive'],
  'assign_me': ['M\'assigner', 'Assign to me'],
  'triaged': ['Qualifiée', 'Triaged'],
  'in_progress': ['En cours', 'In progress'],
  'resolved': ['Résolue', 'Resolved'],
  'confirm': ['Confirmer', 'Confirm'],
  'cancel': ['Annuler', 'Cancel'],
  'confirm_status': [
    'Confirmer ce changement de statut ?',
    'Confirm this status change?'
  ],
  'confirm_incident': [
    'Créer un incident à partir de cette alerte ?',
    'Create an incident from this alert?'
  ],
  'confirm_close': ['Clôturer cet incident ?', 'Close this incident?'],
  'retry': ['Réessayer', 'Retry'],
  'no_data': ['Aucune donnée', 'No data'],
  'all': ['Tous', 'All'],
  'no_org_title': ['Aucune organisation', 'No organization'],
  'no_org_help': [
    'Créez votre première organisation pour commencer.',
    'Create your first organization to get started.'
  ],
  'org_name': ['Nom de l\'organisation', 'Organization name'],
  'org_slug': ['Identifiant (a-z, 0-9, -)', 'Identifier (a-z, 0-9, -)'],
  'create_org': ['Créer l\'organisation', 'Create organization'],
  'slug_invalid': ['3 à 50 caractères : a-z, 0-9, -', '3-50 chars: a-z, 0-9, -'],
  'search_host': ['Rechercher un appareil', 'Search a device'],
  'last_seen': ['Dernière activité', 'Last seen'],
  'never': ['Jamais', 'Never'],
  'stale': ['Inactif', 'Stale'],
  'compliant': ['Conforme', 'Compliant'],
  'non_compliant': ['Non conforme', 'Non-compliant'],
  'unknown': ['Inconnu', 'Unknown'],
  'investigating': ['Investigation', 'Investigating'],
  'contained': ['Contenu', 'Contained'],
  'closed': ['Clôturé', 'Closed'],
  'open': ['Ouvert', 'Open'],
};

extension Tr on WidgetRef {
  /// Traduit une clé (réactif au changement de langue).
  String t(String key) {
    final lang = watch(langProvider);
    return _t[key]?[lang.index] ?? key;
  }
}
