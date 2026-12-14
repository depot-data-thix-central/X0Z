import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_gate.dart';
import '../config/env.dart';
import '../supabase/supabase_providers.dart';

/// Vrai si la dernière déconnexion vient d'une inactivité.
final inactivityLockProvider = StateProvider<bool>((ref) => false);

class InactivityGuard extends ConsumerStatefulWidget {
  const InactivityGuard({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<InactivityGuard> createState() => _InactivityGuardState();
}

class _InactivityGuardState extends ConsumerState<InactivityGuard> {
  Timer? _timer;

  bool _onKey(KeyEvent event) {
    _reset();
    return false;
  }

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    _reset();
  }

  void _reset() {
    _timer?.cancel();
    _timer = Timer(Duration(minutes: Env.inactivityMinutes), _lock);
  }

  Future<void> _lock() async {
    if (ref.read(authGateProvider) == AuthGate.signedOut) return;
    ref.read(inactivityLockProvider.notifier).state = true;
    await ref.read(supabaseProvider).auth.signOut();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _reset(),
      onPointerMove: (_) => _reset(),
      onPointerSignal: (_) => _reset(),
      child: widget.child,
    );
  }
}
