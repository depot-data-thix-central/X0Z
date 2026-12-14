// lib/core/features/incidents/incidents_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sonathix_cyber_console/core/features/ops/models.dart';
import 'package:sonathix_cyber_console/core/features/ops/ops_providers.dart';
import 'package:sonathix_cyber_console/core/features/org/org_providers.dart';
import 'package:sonathix_cyber_console/core/i18n/strings.dart';
import 'package:sonathix_cyber_console/core/widgets/common.dart';

class IncidentsPage extends ConsumerWidget {
  const IncidentsPage({super.key});

  static const _statuses = [
    'open',
    'investigating',
    'contained',
    'resolved',
    'closed'
  ];

  Future<void> _change(
      BuildContext context, WidgetRef ref, Incident i, String status) async {
    if (status == 'closed') {
      final ok = await confirmDialog(context, ref, ref.t('confirm_close'));
      if (!ok || !context.mounted) return;
    }
    await guarded(context, () async {
      await ref.read(opsRepositoryProvider).setIncidentStatus(i, status);
      ref.invalidate(incidentsProvider);
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(incidentsProvider);
    final canOp =
        ref.watch(currentMembershipProvider).valueOrNull?.canOperate ?? false;

    return AsyncBody<List<Incident>>(
      value: async,
      onRetry: () => ref.invalidate(incidentsProvider),
      builder: (list) {
        if (list.isEmpty) return Center(child: Text(ref.t('no_data')));
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(incidentsProvider),
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (_, idx) {
              final i = list[idx];
              return Card(
                child: ListTile(
                  leading: SeverityChip(i.severity),
                  title: Text(i.title,
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(fmtDate(i.openedAt)),
                  trailing: canOp && i.status != 'closed'
                      ? DropdownButton<String>(
                          value: i.status,
                          underline: const SizedBox.shrink(),
                          items: [
                            for (final s in _statuses)
                              DropdownMenuItem(value: s, child: Text(ref.t(s))),
                          ],
                          onChanged: (s) {
                            if (s != null && s != i.status) {
                              _change(context, ref, i, s);
                            }
                          },
                        )
                      : Text(ref.t(i.status)),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
