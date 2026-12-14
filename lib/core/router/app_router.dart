// lib/core/router/app_router.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:sonathix_cyber_console/core/auth/auth_gate.dart';
import 'package:sonathix_cyber_console/core/config/env.dart';
import 'package:sonathix_cyber_console/core/features/alerts/alerts_page.dart';
import 'package:sonathix_cyber_console/core/features/auth/login_page.dart';
import 'package:sonathix_cyber_console/core/features/auth/mfa_pages.dart';
import 'package:sonathix_cyber_console/core/features/dashboard/dashboard_page.dart';
import 'package:sonathix_cyber_console/core/features/dashboard/soc_data.dart';
import 'package:sonathix_cyber_console/core/features/devices/devices_page.dart';
import 'package:sonathix_cyber_console/core/features/incidents/incidents_page.dart';
import 'package:sonathix_cyber_console/core/features/shell/app_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen<AuthGate>(authGateProvider, (_, __) => refresh.value++);
  ref.listen<SocMode>(socModeProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  Page<void> page(Widget child) => NoTransitionPage<void>(child: child);

  return GoRouter(
    initialLocation: '/dashboard',
    refreshListenable: refresh,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final demo =
          !Env.isConfigured || ref.read(socModeProvider) == SocMode.demo;
      if (demo) {
        return (loc == '/login' || loc.startsWith('/mfa')) ? '/dashboard' : null;
      }
      final gate = ref.read(authGateProvider);
      final target = switch (gate) {
        AuthGate.signedOut => '/login',
        AuthGate.needsMfaEnroll => '/mfa/enroll',
        AuthGate.needsMfaVerify => '/mfa/verify',
        AuthGate.ready =>
          (loc == '/login' || loc.startsWith('/mfa')) ? '/dashboard' : loc,
      };
      return target == loc ? null : target;
    },
    routes: [
      GoRoute(path: '/login', pageBuilder: (c, s) => page(const LoginPage())),
      GoRoute(
          path: '/mfa/enroll',
          pageBuilder: (c, s) => page(const MfaEnrollPage())),
      GoRoute(
          path: '/mfa/verify',
          pageBuilder: (c, s) => page(const MfaVerifyPage())),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
              path: '/dashboard',
              pageBuilder: (c, s) => page(const DashboardPage())),
          GoRoute(
              path: '/alerts', pageBuilder: (c, s) => page(const AlertsPage())),
          GoRoute(
              path: '/incidents',
              pageBuilder: (c, s) => page(const IncidentsPage())),
          GoRoute(
              path: '/devices',
              pageBuilder: (c, s) => page(const DevicesPage())),
        ],
      ),
    ],
  );
});
