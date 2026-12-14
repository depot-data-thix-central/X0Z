// lib/core/features/dashboard/dashboard_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sonathix_cyber_console/core/features/ops/models.dart';
import 'package:sonathix_cyber_console/core/features/ops/ops_providers.dart';
import 'package:sonathix_cyber_console/core/i18n/strings.dart';
import 'package:sonathix_cyber_console/core/widgets/common.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertsAsync = ref.watch(alertsProvider);
    final incidentsAsync = ref.watch(incidentsProvider);
    final devicesAsync = ref.watch(devicesProvider);

    final alerts = alertsAsync.valueOrNull ?? const <Alert>[];
    final incidents = incidentsAsync.valueOrNull ?? const <Incident>[];
    final devices = devicesAsync.valueOrNull ?? const <Device>[];

    if (alertsAsync.isLoading && !alertsAsync.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }

    final openAlerts = alerts.where((a) => a.isOpen).toList();
    final kNew = alerts.where((a) => a.status == 'new').length;
    final kCritical =
        openAlerts.where((a) => a.severity == 'critical').length;
    final kIncidents = incidents.where((i) => i.isOpen).length;
    final kDevices = devices.where((d) => d.needsAttention).length;

    final dist = <String, int>{
      for (final s in ['critical', 'high', 'medium', 'low'])
        s: openAlerts.where((a) => a.severity == s).length,
    };
    final maxDist = dist.values.fold<int>(0, (a, b) => a > b ? a : b);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(alertsProvider);
        ref.invalidate(incidentsProvider);
        ref.invalidate(devicesProvider);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          LayoutBuilder(builder: (context, c) {
            final cols = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 520 ? 2 : 1);
            final w = (c.maxWidth - (cols - 1) * 12) / cols;
            final cards = [
              KpiCard(
                  label: ref.t('new_alerts'),
                  value: kNew,
                  icon: Icons.notifications_active,
                  color: const Color(0xFF4DA3FF)),
              KpiCard(
                  label: ref.t('critical_open'),
                  value: kCritical,
                  icon: Icons.warning_amber_rounded,
                  color: severityColor('critical')),
              KpiCard(
                  label: ref.t('open_incidents'),
                  value: kIncidents,
                  icon: Icons.local_fire_department,
                  color: severityColor('high')),
              KpiCard(
                  label: ref.t('device_issues'),
                  value: kDevices,
                  icon: Icons.devices,
                  color: severityColor('medium')),
            ];
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [for (final k in cards) SizedBox(width: w, child: k)],
            );
          }),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ref.t('severity_dist'),
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  for (final e in dist.entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          SizedBox(width: 80, child: SeverityChip(e.key)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: maxDist == 0 ? 0 : e.value / maxDist,
                                minHeight: 10,
                                color: severityColor(e.key),
                                // Piste visible sur fond clair (charte).
                                backgroundColor: const Color(0xFFE6EAF2),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                              width: 32,
                              child: Text('${e.value}',
                                  textAlign: TextAlign.end)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(ref.t('recent_alerts'),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (alerts.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(child: Text(ref.t('no_data'))),
            )
          else
            for (final a in alerts.take(6))
              Card(
                child: ListTile(
                  leading: SeverityChip(a.severity),
                  title: Text(a.title,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${fmtDate(a.createdAt)} · ${a.status}'),
                ),
              ),
        ],
      ),
    );
  }
}
