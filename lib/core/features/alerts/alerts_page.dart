// lib/core/features/alerts/alerts_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sonathix_cyber_console/core/features/ops/models.dart';
import 'package:sonathix_cyber_console/core/features/ops/ops_providers.dart';
import 'package:sonathix_cyber_console/core/features/org/org_providers.dart';
import 'package:sonathix_cyber_console/core/i18n/strings.dart';
import 'package:sonathix_cyber_console/core/widgets/common.dart';

class AlertsPage extends ConsumerStatefulWidget {
  const AlertsPage({super.key});

  @override
  ConsumerState<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends ConsumerState<AlertsPage> {
  String? _severity;
  String? _status;

  static const _severities = ['critical', 'high', 'medium', 'low'];
  static const _statuses = [
    'new',
    'triaged',
    'in_progress',
    'resolved',
    'false_positive'
  ];

  Widget _chips(List<String> values, String? current, void Function(String?) on) {
    return Wrap(
      spacing: 6,
      children: [
        ChoiceChip(
          label: Text(ref.t('all')),
          selected: current == null,
          onSelected: (_) => on(null),
        ),
        for (final v in values)
          ChoiceChip(
            label: Text(v),
            selected: current == v,
            onSelected: (_) => on(v),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(alertsProvider);
    final canOp =
        ref.watch(currentMembershipProvider).valueOrNull?.canOperate ?? false;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _chips(_severities, _severity, (v) => setState(() => _severity = v)),
              const SizedBox(height: 6),
              _chips(_statuses, _status, (v) => setState(() => _status = v)),
            ],
          ),
        ),
        Expanded(
          child: AsyncBody<List<Alert>>(
            value: async,
            onRetry: () => ref.invalidate(alertsProvider),
            builder: (list) {
              final f = list
                  .where((a) =>
                      (_severity == null || a.severity == _severity) &&
                      (_status == null || a.status == _status))
                  .toList();
              if (f.isEmpty) return Center(child: Text(ref.t('no_data')));
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: f.length,
                itemBuilder: (_, i) => _AlertTile(alert: f[i], canOp: canOp),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AlertTile extends ConsumerWidget {
  const _AlertTile({required this.alert, required this.canOp});
  final Alert alert;
  final bool canOp;

  Future<void> _onAction(
      BuildContext context, WidgetRef ref, String action) async {
    final n = ref.read(alertsProvider.notifier);
    switch (action) {
      case 'triaged':
      case 'in_progress':
        await guarded(context, () => n.setStatus(alert, action));
      case 'resolved':
      case 'false_positive':
        final ok = await confirmDialog(context, ref, ref.t('confirm_status'));
        if (!ok || !context.mounted) return;
        await guarded(context, () => n.setStatus(alert, action));
      case 'assign':
        await guarded(context, () => n.assignToMe(alert));
      case 'incident':
        final ok = await confirmDialog(context, ref, ref.t('confirm_incident'));
        if (!ok || !context.mounted) return;
        await guarded(context, () => n.createIncident(alert));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: ListTile(
        leading: SeverityChip(alert.severity),
        title:
            Text(alert.title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
            '${fmtDate(alert.createdAt)} · ${alert.status}${alert.incidentId != null ? ' · incident' : ''}'),
        trailing: canOp
            ? PopupMenuButton<String>(
                onSelected: (v) => _onAction(context, ref, v),
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'triaged', child: Text(ref.t('triaged'))),
                  PopupMenuItem(
                      value: 'in_progress', child: Text(ref.t('in_progress'))),
                  PopupMenuItem(value: 'assign', child: Text(ref.t('assign_me'))),
                  if (alert.incidentId == null)
                    PopupMenuItem(
                        value: 'incident',
                        child: Text(ref.t('create_incident'))),
                  const PopupMenuDivider(),
                  PopupMenuItem(
                      value: 'resolved', child: Text(ref.t('resolved'))),
                  PopupMenuItem(
                      value: 'false_positive',
                      child: Text(ref.t('false_positive'))),
                ],
              )
            : null,
      ),
    );
  }
}
