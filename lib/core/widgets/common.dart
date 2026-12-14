import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../i18n/strings.dart';

Color severityColor(String s) => switch (s) {
      'critical' => const Color(0xFFFF4D5E),
      'high' => const Color(0xFFFF8A3D),
      'medium' => const Color(0xFFFFC24B),
      'low' => const Color(0xFF4DA3FF),
      _ => const Color(0xFF8A94A6),
    };

String fmtDate(DateTime? d) =>
    d == null ? '-' : DateFormat('dd/MM HH:mm').format(d.toLocal());

class SeverityChip extends StatelessWidget {
  const SeverityChip(this.severity, {super.key});
  final String severity;

  @override
  Widget build(BuildContext context) {
    final c = severityColor(severity);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withAlpha(40),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: c.withAlpha(130)),
      ),
      child: Text(
        severity.toUpperCase(),
        style: TextStyle(
          color: c,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: .6,
        ),
      ),
    );
  }
}

class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withAlpha(40),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$value',
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AsyncBody<T> extends ConsumerWidget {
  const AsyncBody({
    super.key,
    required this.value,
    required this.builder,
    required this.onRetry,
  });
  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return value.when(
      data: builder,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline,
                size: 40, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 8),
            Text(e is PostgrestException ? e.message : ref.t('network_error'),
                textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.tonal(
                onPressed: onRetry, child: Text(ref.t('retry'))),
          ],
        ),
      ),
    );
  }
}

/// Dialogue de confirmation pour toute action à fort impact.
Future<bool> confirmDialog(
    BuildContext context, WidgetRef ref, String message) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (dc) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dc, false),
            child: Text(ref.t('cancel'))),
        FilledButton(
            onPressed: () => Navigator.pop(dc, true),
            child: Text(ref.t('confirm'))),
      ],
    ),
  );
  return r ?? false;
}

/// Exécute une action et affiche l'erreur éventuelle sans planter l'UI.
Future<void> guarded(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
  } on PostgrestException catch (e) {
    if (context.mounted) _toast(context, e.message);
  } catch (e) {
    if (context.mounted) _toast(context, '$e');
  }
}

void _toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}
