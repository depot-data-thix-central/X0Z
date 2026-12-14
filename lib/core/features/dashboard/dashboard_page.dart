// lib/core/features/dashboard/dashboard_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:sonathix_cyber_console/core/features/dashboard/soc_data.dart';
import 'package:sonathix_cyber_console/core/features/dashboard/widgets/attack_map.dart';
import 'package:sonathix_cyber_console/core/features/dashboard/widgets/soc_widgets.dart';
import 'package:sonathix_cyber_console/core/features/ops/ops_providers.dart';
import 'package:sonathix_cyber_console/core/i18n/strings.dart';
import 'package:sonathix_cyber_console/core/theme/app_theme.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = Soc.of(context);
    final snap = ref.watch(socSnapshotProvider);
    final s = snap.stats;

    if (snap.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snap.error != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.cloud_off, size: 40, color: p.red),
          const SizedBox(height: 10),
          Text(ref.t('network_error'), style: TextStyle(color: p.ink)),
          const SizedBox(height: 6),
          Text(snap.error!, textAlign: TextAlign.center,
              style: TextStyle(color: p.muted, fontSize: 12)),
          const SizedBox(height: 14),
          FilledButton.tonal(
            onPressed: () {
              ref.invalidate(recentAlertsProvider);
              ref.invalidate(incidentsProvider);
              ref.invalidate(devicesProvider);
            },
            child: Text(ref.t('retry')),
          ),
        ]),
      );
    }

    final kpis = [
      (ref.t('total_alerts'), s.total, s.dTotal, s.sTotal, p.brand, Icons.notifications_active),
      (ref.t('critical_alerts'), s.criticalOpen, s.dCritical, s.sCritical, p.red, Icons.warning_amber_rounded),
      (ref.t('open_incidents'), s.openIncidents, s.dIncidents, s.sIncidents, p.violet, Icons.local_fire_department),
      (ref.t('assets_monitored'), s.assets, s.dAssets, s.sAssets, p.cyan, Icons.devices),
      (ref.t('threats_blocked'), s.blocked, s.dBlocked, s.sBlocked, p.green, Icons.verified_user),
    ];

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 1060;
      final mid = c.maxWidth >= 760;
      final kCols = c.maxWidth >= 1180 ? 5 : (c.maxWidth >= 760 ? 3 : 2);
      final kW = (c.maxWidth - 32 - (kCols - 1) * 12) / kCols;

      final mapPanel = SocPanel(
        index: 4,
        title: ref.t('attack_map'),
        action: Text(ref.t('map_sub'), style: TextStyle(color: p.muted, fontSize: 11)),
        child: SizedBox(
          height: 340,
          child: mid
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 230,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(ref.t('top_sources'),
                          style: TextStyle(color: p.muted, fontSize: 11, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      TopSourcesPanel(items: s.topSources, color: p.red),
                      const SizedBox(height: 14),
                      Text(ref.t('attack_types'),
                          style: TextStyle(color: p.muted, fontSize: 11, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      AttackTypesPanel(items: [for (final t in s.types) (ref.t(t.$1), t.$2)]),
                    ])),
                  const SizedBox(width: 16),
                  Expanded(child: AttackMap(alerts: snap.alerts, totalEvents: s.total)),
                ])
              : AttackMap(alerts: snap.alerts, totalEvents: s.total),
        ),
      );

      final rightCol = Column(children: [
        SocPanel(index: 5, title: ref.t('alert_distribution'),
            child: SeverityDonut(dist: s.dist)),
        const SizedBox(height: 12),
        SocPanel(index: 6, title: ref.t('system_status'),
            child: SystemStatusPanel(rows: snap.status)),
      ]);

      final alertsPanel = SocPanel(
        index: 7,
        title: ref.t('recent_alerts'),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        action: TextButton(
          onPressed: () => context.go('/alerts'),
          child: Text('${ref.t('view_all_alerts')} →',
              style: TextStyle(color: p.brand, fontSize: 11.5)),
        ),
        child: RecentAlertsTable(alerts: snap.alerts),
      );

      final casesPanel = SocPanel(
        index: 8,
        title: ref.t('recent_cases'),
        action: TextButton(
          onPressed: () => context.go('/incidents'),
          child: Text('${ref.t('view_all')} →', style: TextStyle(color: p.brand, fontSize: 11.5)),
        ),
        child: RecentCasesPanel(incidents: snap.incidents),
      );

      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Reveal(index: 0,
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(ref.t('overview'),
                    style: TextStyle(color: p.ink, fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(ref.t('soc_subtitle'), style: TextStyle(color: p.muted, fontSize: 12)),
              ])),
              IconButton(
                tooltip: ref.t('retry'),
                icon: Icon(Icons.refresh, color: p.muted),
                onPressed: () {
                  ref.invalidate(recentAlertsProvider);
                  ref.invalidate(incidentsProvider);
                  ref.invalidate(devicesProvider);
                  ref.invalidate(indicatorsProvider);
                },
              ),
            ])),
          const SizedBox(height: 12),
          Reveal(index: 1,
            child: Row(children: [
              Expanded(child: TextField(
                onChanged: (v) => ref.read(socSearchProvider.notifier).state = v.trim(),
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search, color: p.muted, size: 18),
                  hintText: ref.t('search_alerts'), isDense: true),
              )),
              const SizedBox(width: 10),
              for (final sev in const [null, 'critical', 'high', 'medium', 'low'])
                Padding(padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(sev == null ? ref.t('all') : ref.t(sev)),
                    selected: ref.watch(socSeverityFilterProvider) == sev,
                    onSelected: (_) => ref.read(socSeverityFilterProvider.notifier).state = sev,
                  )),
            ])),
          const SizedBox(height: 14),
          if (s.total == 0 && snap.devices.isEmpty)
            SocPanel(index: 3, title: ref.t('no_data'),
              child: Column(children: [
                Icon(Icons.sensors, size: 36, color: p.muted),
                const SizedBox(height: 10),
                Text(ref.t('empty_live'), textAlign: TextAlign.center,
                    style: TextStyle(color: p.muted, fontSize: 13)),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => context.go('/devices'),
                  icon: const Icon(Icons.devices, size: 16),
                  label: Text(ref.t('devices')),
                ),
              ]))
          else ...[
            Wrap(spacing: 12, runSpacing: 12, children: [
              for (var i = 0; i < kpis.length; i++)
                SizedBox(width: kW,
                  child: SocKpiCard(
                    label: kpis[i].$1, value: kpis[i].$2, delta: kpis[i].$3,
                    series: kpis[i].$4, color: kpis[i].$5, icon: kpis[i].$6, index: i)),
            ]),
            const SizedBox(height: 12),
            if (wide)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 3, child: mapPanel),
                const SizedBox(width: 12),
                Expanded(flex: 2, child: rightCol),
              ])
            else ...[mapPanel, const SizedBox(height: 12), rightCol],
            const SizedBox(height: 12),
            if (wide)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 3, child: alertsPanel),
                const SizedBox(width: 12),
                Expanded(flex: 2, child: casesPanel),
              ])
            else ...[alertsPanel, const SizedBox(height: 12), casesPanel],
          ],
          const SizedBox(height: 8),
        ],
      );
    });
  }
}
