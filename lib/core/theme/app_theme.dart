// lib/core/theme/app_theme.dart
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Mode de thème global (Ops sombre par défaut, clair disponible).
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.dark);

/// Palette SOC dérivée du domaine cyberdéfense : encre/navy, bleu électrique,
/// rouge critique, ambre, vert opérationnel, cyan info, violet corrélation.
class SocColors {
  const SocColors({
    required this.bg,
    required this.surface,
    required this.panel,
    required this.line,
    required this.ink,
    required this.muted,
    required this.brand,
    required this.cyan,
    required this.violet,
    required this.red,
    required this.orange,
    required this.amber,
    required this.green,
    required this.magenta,
    required this.low,
    required this.info,
  });

  final Color bg, surface, panel, line, ink, muted;
  final Color brand, cyan, violet, red, orange, amber, green, magenta, low, info;

  List<Color> get severityRamp => [red, orange, amber, low, info];
}

class Soc {
  const Soc._();

  static const _dark = SocColors(
    bg: Color(0xFF070B14),
    surface: Color(0xFF0C1322),
    panel: Color(0xFF101A2E),
    line: Color(0xFF21304C),
    ink: Color(0xFFE8EEF9),
    muted: Color(0xFF8FA0BC),
    brand: Color(0xFF2F6BFF),
    cyan: Color(0xFF22D3EE),
    violet: Color(0xFF7A5CFF),
    red: Color(0xFFFF4D5E),
    orange: Color(0xFFFF8A3D),
    amber: Color(0xFFFFC24B),
    green: Color(0xFF2BD98F),
    magenta: Color(0xFFFF5CA8),
    low: Color(0xFF4DA3FF),
    info: Color(0xFF8A94A6),
  );

  static const _light = SocColors(
    bg: Color(0xFFF4F6FB),
    surface: Colors.white,
    panel: Colors.white,
    line: Color(0xFFE3E9F4),
    ink: Color(0xFF101828),
    muted: Color(0xFF5B6472),
    brand: Color(0xFF2F6BFF),
    cyan: Color(0xFF0891B2),
    violet: Color(0xFF6D4AE8),
    red: Color(0xFFE11D48),
    orange: Color(0xFFEA6A1F),
    amber: Color(0xFFB7791F),
    green: Color(0xFF0E9F6E),
    magenta: Color(0xFFDB2777),
    low: Color(0xFF2563EB),
    info: Color(0xFF64748B),
  );

  static SocColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;
}

class AppTheme {
  const AppTheme._();
  static const brand = Color(0xFF2F6BFF);

  static ThemeData get dark => _build(Brightness.dark, Soc._dark);
  static ThemeData get light => _build(Brightness.light, Soc._light);

  static ThemeData _build(Brightness b, SocColors p) {
    final scheme = ColorScheme.fromSeed(seedColor: brand, brightness: b)
        .copyWith(surface: p.surface, error: p.red);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.bg,
      visualDensity: VisualDensity.compact,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: p.ink,
      ),
      cardTheme: CardThemeData(
        color: p.panel,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.line),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.line, thickness: 1),
      scrollbarTheme: ScrollbarThemeData(
        thickness: WidgetStatePropertyAll(6),
        radius: const Radius.circular(99),
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.hovered) ? p.brand : p.line,
        ),
        trackColor: WidgetStatePropertyAll(p.surface),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        indicatorColor: p.brand.withAlpha(46),
        labelTextStyle: WidgetStatePropertyAll(
            TextStyle(fontSize: 11, color: p.ink, fontWeight: FontWeight.w600)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        hintStyle: TextStyle(color: p.muted),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.brand, width: 1.4),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.panel,
        contentTextStyle: TextStyle(color: p.ink),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: p.line),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: p.line),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.panel,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.panel,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: p.line),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.brand.withAlpha(46),
        side: BorderSide(color: p.line),
        labelStyle: TextStyle(color: p.ink, fontSize: 12),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.brand,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      ),
      textTheme: Typography.englishLike2021.apply(
        bodyColor: p.ink,
        displayColor: p.ink,
      ),
      iconTheme: IconThemeData(color: p.muted),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.panel,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: p.line),
        ),
        textStyle: TextStyle(color: p.ink, fontSize: 12),
      ),
    );
  }
}

/// Carte en verre dépoli (s'adapte au thème).
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 20,
  });
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = Soc.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: dark ? p.panel.withAlpha(190) : Colors.white.withAlpha(179),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
                color: dark ? p.line : Colors.white.withAlpha(230)),
            boxShadow: [
              BoxShadow(
                color: p.brand.withAlpha(dark ? 26 : 18),
                blurRadius: 32,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
