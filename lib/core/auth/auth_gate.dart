// lib/core/auth/auth_gate.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sonathix_cyber_console/core/config/env.dart';
import 'package:sonathix_cyber_console/core/supabase/supabase_providers.dart';

enum AuthGate { signedOut, needsMfaEnroll, needsMfaVerify, ready }

class AuthGateNotifier extends Notifier<AuthGate> {
  StreamSubscription<AuthState>? _sub;

  @override
  AuthGate build() {
    final client = ref.watch(supabaseProvider);
    _sub = client.auth.onAuthStateChange.listen((_) => refresh());
    ref.onDispose(() => _sub?.cancel());
    return _compute(client);
  }

  AuthGate _compute(SupabaseClient c) {
    if (c.auth.currentSession == null) return AuthGate.signedOut;

    // MFA désactivé (flag) : une session valide suffit -> accès direct.
    // Toute la logique MFA ci-dessous est conservée pour la réactivation.
    if (!Env.mfaEnabled) return AuthGate.ready;

    final aal = c.auth.mfa.getAuthenticatorAssuranceLevel();
    if (aal.currentLevel == AuthenticatorAssuranceLevels.aal2) {
      return AuthGate.ready;
    }
    if (aal.nextLevel == AuthenticatorAssuranceLevels.aal2) {
      return AuthGate.needsMfaVerify;
    }
    return AuthGate.needsMfaEnroll;
  }

  void refresh() {
    final next = _compute(ref.read(supabaseProvider));
    if (next != state) state = next;
  }
}

final authGateProvider =
    NotifierProvider<AuthGateNotifier, AuthGate>(AuthGateNotifier.new);
