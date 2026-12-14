// lib/core/features/dashboard/soc_data.dart
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sonathix_cyber_console/core/features/ops/models.dart';
import 'package:sonathix_cyber_console/core/features/ops/ops_providers.dart';

final socSearchProvider = StateProvider<String>((ref) => '');
final socSeverityFilterProvider = StateProvider<String?>((ref) => null);

class IntelItem {
  const IntelItem(this.severity, this.text, this.at);
  final String severity;
  final String text;
  final DateTime at;
}

class StatusRow {
  const StatusRow(this.name, this.state, this.latencyMs);
  final String name;
  final String state; // ok | warn | off
  final int latencyMs;
}

class SocStats {
  const SocStats({
    required this.total, required this.criticalOpen, required this.openIncidents,
    required this.assets, required this.blocked, required this.openAlerts,
    required this.sTotal, required this.sCritical, required this.sIncidents,
    required this.sAssets, required this.sBlocked,
    required this.dTotal, required this.dCritical, required this.dIncidents,
    required this.dAssets, required this.dBlocked,
    required this.dist, required this.topSources, required this.types,
    required this.geoAlerts,
  });
  final int total, criticalOpen, openIncidents, assets, blocked, openAlerts, geoAlerts;
  final List<double> sTotal, sCritical, sIncidents, sAssets, sBlocked;
  final double dTotal, dCritical, dIncidents, dAssets, dBlocked;
  final Map<String, int> dist;
  final List<(String, int)> topSources;
  final List<(String, int)> types;
}

class SocSnapshot {
  const SocSnapshot({
    required this.alerts, required this.incidents, required this.devices,
    required this.stats, required this.intel, required this.status,
    required this.sources, required this.loading, required this.error,
  });
  final List<Alert> alerts;
  final List<Incident> incidents;
  final List<Device> devices;
  final SocStats stats;
  final List<IntelItem> intel;
  final List<StatusRow> status;
  final List<(String, bool)> sources;
  final bool loading;
  final String? error;
}

String classifyType(String title) {
  final s = title.toLowerCase();
  if (s.contains('brute') || s.contains('failed login')) return 'brute_force';
  if (s.contains('malware') || s.contains('ransom') || s.contains('c2')) {
    return 'malware';
  }
  if (s.contains('phish')) return 'phishing';
  if (s.contains('exploit') || s.contains('powershell') ||
      s.contains('credential') || s.contains('privilege')) {
    return 'exploitation';
  }
  return 'other';
}

List<double> _buckets(List<DateTime> times, DateTime now) {
  final out = List<double>.filled(24, 0);
  for (final t in times) {
    final h = now.difference(t).inHours;
    if (h >= 0 && h < 24) {
      out[23 - h] += 1;
    }
  }
  return out;
}

double _delta(List<double> s) {
  final a = s.sublist(0, 12).fold<double>(0, (x, y) => x + y);
  final b = s.sublist(12).fold<double>(0, (x, y) => x + y);
  if (a == 0) {
    return b == 0 ? 0 : 100;
  }
  return ((b - a) / a * 100).clamp(-99, 99).toDouble();
}

SocStats computeStats(
    List<Alert> alerts, List<Incident> incidents, List<Device> devices) {
  final now = DateTime.now();
  final open = alerts.where((a) => a.isOpen).toList();
  final sTotal = _buckets(alerts.map((a) => a.createdAt).toList(), now);
  final sCritical = _buckets(
      alerts.where((a) => a.severity == 'critical')
          .map((a) => a.createdAt).toList(), now);
  final sIncidents = _buckets(incidents.map((i) => i.openedAt).toList(), now);
  final sBlocked = _buckets(
      alerts.where((a) => !a.isOpen).map((a) => a.createdAt).toList(), now);
  final sAssets = _buckets(
      devices.where((d) => d.lastSeenAt != null)
          .map((d) => d.lastSeenAt!).toList(), now);

  final dist = <String, int>{
    for (final s in const ['critical', 'high', 'medium', 'low', 'info'])
      s: open.where((a) => a.severity == s).length,
  };

  final cm = <String, int>{};
  for (final a in alerts) {
    final k = a.sourceCountry ?? a.source ?? 'unknown';
    cm[k] = (cm[k] ?? 0) + 1;
  }
  final ce = cm.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  final top = [for (final x in ce.take(5)) (x.key, x.value)];

  final tm = <String, int>{};
  for (final a in alerts) {
    final k = classifyType(a.title);
    tm[k] = (tm[k] ?? 0) + 1;
  }
  final types = [
    for (final k in const ['brute_force', 'malware', 'phishing', 'exploitation', 'other'])
      (k, tm[k] ?? 0),
  ]..sort((a, b) => b.$2.compareTo(a.$2));

  return SocStats(
    total: alerts.length,
    criticalOpen: open.where((a) => a.severity == 'critical').length,
    openIncidents: incidents.where((i) => i.isOpen).length,
    assets: devices.length,
    blocked: alerts.where((a) => !a.isOpen).length,
    openAlerts: open.length,
    geoAlerts: alerts.where((a) => a.hasGeo).length,
    sTotal: sTotal, sCritical: sCritical, sIncidents: sIncidents,
    sAssets: sAssets, sBlocked: sBlocked,
    dTotal: _delta(sTotal), dCritical: _delta(sCritical),
    dIncidents: _delta(sIncidents), dAssets: _delta(sAssets),
    dBlocked: _delta(sBlocked),
    dist: dist, topSources: top, types: types,
  );
}

/// Snapshot 100 % réel : providers Supabase + santé mesurée.
final socSnapshotProvider = Provider.autoDispose<SocSnapshot>((ref) {
  final alertsAsync = ref.watch(recentAlertsProvider);
  final incidentsAsync = ref.watch(incidentsProvider);
  final devicesAsync = ref.watch(devicesProvider);
  final indicators =
      ref.watch(indicatorsProvider).valueOrNull ?? const <ThreatIndicator>[];
  final health = ref.watch(healthProvider).valueOrNull;

  final alerts = alertsAsync.valueOrNull ?? const <Alert>[];
  final incidents = incidentsAsync.valueOrNull ?? const <Incident>[];
  final devices = devicesAsync.valueOrNull ?? const <Device>[];

  final intel = <IntelItem>[
    for (final i in indicators)
      IntelItem(i.severity,
          '[${i.iocType.toUpperCase()}] ${i.value} — ${i.sourceFeed}'
          '${i.description != null ? ' · ${i.description}' : ''}', i.lastSeen),
    for (final a in alerts.where((a) => a.severity == 'critical').take(6))
      IntelItem(a.severity,
          '${a.title} — ${a.source ?? 'source inconnue'}', a.createdAt),
  ];

  final status = <StatusRow>[
    StatusRow('PostgREST API',
        health == null ? 'warn' : (health.apiOk ? 'ok' : 'off'),
        health?.apiMs ?? 0),
    StatusRow('Supabase Realtime', health?.realtime ?? 'off', 0),
    StatusRow('Auth (PKCE)', health != null && health.authOk ? 'ok' : 'off', 0),
    StatusRow('Agents / Heartbeat',
        devices.isEmpty ? 'off'
            : (health != null && health.agentsFresh > 0 ? 'ok' : 'warn'), 0),
    const StatusRow('AI Gateway', 'off', 0),
  ];

  final sources = <(String, bool)>[
    ('PostgREST', health?.apiOk ?? false),
    ('Realtime', (health?.realtime ?? 'off') == 'ok'),
    ('Auth', health?.authOk ?? false),
    ('Agents (${health?.agentsFresh ?? 0}/${health?.agentsTotal ?? 0})',
        (health?.agentsFresh ?? 0) > 0),
    ('Threat Feeds (${indicators.length})', indicators.isNotEmpty),
  ];

  return SocSnapshot(
    alerts: alerts, incidents: incidents, devices: devices,
    stats: computeStats(alerts, incidents, devices),
    intel: intel, status: status, sources: sources,
    loading: alertsAsync.isLoading && !alertsAsync.hasValue,
    error: alertsAsync.hasError ? '${alertsAsync.error}' : null,
  );
});

/// Arcs de corrélation réels : sources géolocalisées partageant une règle.
class GeoArc {
  const GeoArc(this.lat1, this.lon1, this.lat2, this.lon2, this.severity, this.phase);
  final double lat1, lon1, lat2, lon2;
  final String severity;
  final double phase;
}

List<GeoArc> buildGeoArcs(List<Alert> alerts) {
  final geo = alerts.where((a) => a.hasGeo).toList();
  final byRule = <String, List<Alert>>{};
  for (final a in geo) {
    byRule.putIfAbsent(a.ruleId ?? a.title, () => []).add(a);
  }
  final out = <GeoArc>[];
  for (final group in byRule.values) {
    for (var i = 0; i < group.length - 1 && out.length < 14; i++) {
      final a = group[i], b = group[i + 1];
      out.add(GeoArc(a.sourceLat!, a.sourceLon!, b.sourceLat!, b.sourceLon!,
          a.severity, (a.id.hashCode.abs() % 100) / 100));
    }
  }
  return out;
}

List<Alert> geoPoints(List<Alert> alerts) =>
    alerts.where((a) => a.hasGeo).take(60).toList();

double arcLift(double dist) => max(dist * 0.22, 12);
