// lib/app.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sonathix_cyber_console/core/config/env.dart';
import 'package:sonathix_cyber_console/core/router/app_router.dart';
import 'package:sonathix_cyber_console/core/session/inactivity_guard.dart';
import 'package:sonathix_cyber_console/core/theme/app_theme.dart';

class CyberConsoleApp extends ConsumerWidget {
  const CyberConsoleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!Env.isConfigured) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const _ConfigErrorPage(),
      );
    }
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'SONATHIX Cyber Console',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light, // Charte claire / glassmorphism lumineux.
      routerConfig: router,
      builder: (context, child) =>
          InactivityGuard(child: child ?? const SizedBox.shrink()),
    );
  }
}

class _ConfigErrorPage extends StatelessWidget {
  const _ConfigErrorPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Configuration manquante.\n\n'
            'Compilez avec :\n'
            '--dart-define=SUPABASE_URL=...\n'
            '--dart-define=SUPABASE_ANON_KEY=...',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
