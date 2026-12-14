// lib/app.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sonathix_cyber_console/core/router/app_router.dart';
import 'package:sonathix_cyber_console/core/session/inactivity_guard.dart';
import 'package:sonathix_cyber_console/core/theme/app_theme.dart';

class CyberConsoleApp extends ConsumerWidget {
  const CyberConsoleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'SONATHIX Cyber Console',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: router,
      builder: (context, child) =>
          InactivityGuard(child: child ?? const SizedBox.shrink()),
    );
  }
}
