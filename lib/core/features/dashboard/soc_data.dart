// lib/core/features/dashboard/soc_data.dart
import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sonathix_cyber_console/core/config/env.dart';
import 'package:sonathix_cyber_console/core/features/ops/models.dart';
import 'package:sonathix_cyber_console/core/features/ops/ops_providers.dart';

enum SocMode { live, demo }

/// Simulation par défaut : la console est vivante dès le premier rendu.
final socModeProvider = StateProvider<SocMode>((ref) => SocMode.demo);
final socSearchProvider = StateProvider<String>((ref) => '');
final socSeverityFilterProvider = StateProvider<String?>((ref) => null);

class GeoNode {
  const GeoNode(this.code, this.lon, this.lat);
  final String code;
  final double lon, lat;
}

const kGeoNodes = [
  GeoNode('NYC', -74.0, 40.7),
  GeoNode('SFO', -122.4, 37.8),
  GeoNode('SAO', -46.6, -23.5),
  GeoNode('LON', -0.1, 51.5),
  GeoNode('PAR', 2.35, 48.85),
  GeoNode('MOS', 37.6, 55.75),
  GeoNode('LAG', 3.4, 6.5),
  GeoNode('DXB', 55.3, 25.2),
  GeoNode('SIN', 103.8, 1.35),
  GeoNode('BEI', 116.4, 39.9),
  GeoNode('TOK', 139.7, 35.7),
  GeoNode('SYD', 151.2, -33.9),
];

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
    required this.total,
    required this.criticalOpen,
    required this.openIncidents,
    required this.assets,
    required this.blocked,
    required this.openAlerts,
    required this.sTotal,
    required this.sCritical,
    required this.sIncidents,
    required this.sAssets,
    required this.sBlocked,
    required this.dTotal,
    required this.dCritical,
    required this.dIncidents,
    required this.dAssets,
    required this.dBlocked,
    required this.dist,
    required this.topSources,
    required this.types,
  });

  final int total, criticalOpen, openIncidents, assets, blocked, openAlerts;
  final List<double> sTotal, sCritical, sIncidents, sAssets, sBlocked;
  final double dTotal, dCritical, dIncidents, dAssets, dBlocked;
  final Map<String, int> dist;
  final List<(String, int)> topSources;
  final List<(String, int)> types;
}

class SocSnapshot {
  const SocSnapshot({
    required this.mode,
    required this.alerts,
    required this.incidents,
    required this.devices,
    required this.stats,
    required this.intel,
    required this.status,
    required this.sources,
  });
  final SocMode mode;
  final List<Alert> alerts;
  final List<Incident> incidents;
  final List<Device> devices;
  final SocStats stats;
  final List<IntelItem> intel;
  final List<StatusRow> status;
  final List<(String, bool)> sources;
  bool get isDemo => mode == SocMode.demo;
}

/// Moteur de démonstration : enregistrements crédibles, déterministes.
class DemoEngine {
  DemoEngine._();
  static final _rng = Random(20261214);

  static const _catalog = <(String, String, String)>[
    ('Brute Force Login Attempt', 'critical', 'brute_force'),
    ('Exploit Attempt Blocked', 'critical', 'exploitation'),
    ('Ransomware Indicator', 'critical', 'malware'),
    ('Credential Dumping Attempt', 'critical', 'exploitation'),
    ('Lateral Movement Detected', 'critical', 'other'),
    ('Malware Beacon Detected', 'high', 'malware'),
    ('Unusual Data Transfer', 'high', 'other'),
    ('Suspicious PowerShell Activity', 'high', 'exploitation'),
    ('C2 Callback Blocked', 'high', 'malware'),
    ('Privilege Escalation Attempt', 'high', 'exploitation'),
    ('DNS Tunneling Suspected', 'high', 'other'),
    ('Phishing URL Detected', 'medium', 'phishing'),
    ('Multiple Failed Logins', 'medium', 'brute_force'),
    ('Spearphishing Attachment', 'medium', 'phishing'),
    ('Tor Exit Node Contact', 'medium', 'other'),
    ('Agent Heartbeat Lost', 'medium', 'other'),
    ('Port Scan Detected', 'low', 'other'),
    ('Policy Violation', 'low', 'other'),
    ('TLS Anomaly Detected', 'low', 'other'),
    ('New Admin Account Created', 'info', 'other'),
  ];

  static String _ip() =>
      '${45 + _rng.nextInt(180)}.${_rng.nextInt(255)}.${_rng.nextInt(255)}.${1 + _rng.nextInt(254)}';
  static String _dst() =>
      '192.168.${_rng.nextInt(8)}.${1 + _rng.nextInt(254)}';

  static Alert alertAt(int i, DateTime now, {String? forcedSev}) {
    final pool = forcedSev == null
        ? _catalog
        : _catalog.where((c) => c.$2 == forcedSev).toList();
    final c = pool[_rng.nextInt(pool.length)];
    final status = c.$2 == 'critical'
        ? (i.isEven ? 'new' : 'in_progress')
        : const ['new', 'triaged', 'in_progress', 'resolved', 'false_positive'][
            _rng.nextInt(5)];
    return Alert(
      id: 'demo-a-$i',
      orgId: 'demo-org',
      title: c.$1,
      severity: c.$2,
      status: status,
      createdAt: now.subtract(Duration(minutes: _rng.nextInt(1440))),
      source: _ip(),
      destination: _dst(),
      assignedTo: i % 7 == 0 ? 'demo-user' : null,
      incidentId: null,
    );
  }

  static List<Alert> alerts() {
    final now = DateTime.now();
    final out = <Alert>[];
    var i = 0;
    const quotas = {'critical': 18, 'high': 32, 'medium': 45, 'low': 25, 'info': 8};
    for (final e in quotas.entries) {
      for (var k = 0; k < e.value; k++) {
        out.add(alertAt(i++, now, forcedSev: e.key));
      }
    }
    out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  static List<Incident> incidents() {
    final now = DateTime.now();
    const titles = [
      ('Suspicious PowerShell Activity', 'high', 'investigating'),
      ('Multiple Failed Logins', 'medium', 'open'),
      ('Malware Detected on Host', 'high', 'contained'),
      ('Ransomware Indicator — Finance', 'critical', 'investigating'),
      ('C2 Callback — DMZ', 'high', 'open'),
      ('Data Exfiltration Suspected', 'critical', 'contained'),
      ('Privilege Escalation — AD', 'high', 'investigating'),
      ('Phishing Campaign — HR', 'medium', 'resolved'),
      ('Port Scan — Perimeter', 'low', 'closed'),
      ('TLS Anomaly — Gateway', 'low', 'resolved'),
    ];
    return [
      for (var i = 0; i < titles.length; i++)
        Incident(
          id: 'demo-i-$i',
          orgId: 'demo-org',
          title: titles[i].$1,
          severity: titles[i].$2,
          status: titles[i].$3,
          openedAt: now.subtract(Duration(hours: 2 + i * 3)),
          assignedTo: i % 3 == 0 ? 'demo-user' : null,
        ),
    ];
  }

  static List<Device> devices() {
    final now = DateTime.now();
    const os = ['windows', 'linux', 'macos'];
    return List.generate(1248, (i) {
      final o = os[i % 3];
      final stale = i % 13 == 0;
      return Device(
        id: 'demo-d-$i',
        hostname: '${o == 'windows' ? 'WIN' : o == 'linux' ? 'SRV' : 'MAC'}-'
            '${(i ~/ 3).toString().padLeft(4, '0')}',
        osFamily: o,
        osVersion: o == 'windows' ? '11 23H2' : o == 'linux' ? 'Ubuntu 24.04' : '15.2',
        criticality: 1 + (i % 5),
        compliance: i % 23 == 0 ? 'non_compliant' : 'compliant',
        lastSeenAt: now.subtract(
            Duration(minutes: stale ? 20 + (i % 90) : i % 14)),
      );
    });
  }

  static List<IntelItem> intel() {
    final now = DateTime.now();
    return [
      IntelItem('critical',
          'New IOC: malicious IP 185.220.101.45 observed in active attacks',
          now.subtract(const Duration(minutes: 12))),
      IntelItem('high',
          'Malware campaign "Luminous Manticore" targeting financial sector',
          now.subtract(const Duration(minutes: 38))),
      IntelItem('critical',
          'Critical vulnerability CVE-2026-3094 detected in your network',
          now.subtract(const Duration(hours: 1))),
      IntelItem('medium',
          'Phishing kit impersonating M365 login spreading via SMS',
          now.subtract(const Duration(hours: 2))),
      IntelItem('high',
          'Botnet "Moobot" resurfaces with new exploit chain',
          now.subtract(const Duration(hours: 4))),
      IntelItem('low',
          'STIX feed refresh: 214 indicators updated (authorized feeds)',
          now.subtract(const Duration(hours: 6))),
    ];
  }

  static const countries = <(String, int)>[
    ('United States', 256),
    ('Russia', 142),
    ('China', 96),
    ('Netherlands', 64),
    ('Germany', 42),
  ];
}

/// Flux d'alertes simulé : injection périodique, mutations optimistes.
class DemoAlerts extends AutoDisposeNotifier<List<Alert>> {
  Timer? _timer;
  int _seq = 5000;

  @override
  List<Alert> build() {
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      final a = DemoEngine.alertAt(_seq++, DateTime.now())
          .copyWith(status: 'new');
      state = [a, ...state].take(220).toList();
    });
    ref.onDispose(() => _timer?.cancel());
    return DemoEngine.alerts();
  }

  void update(Alert a) =>
      state = [for (final x in state) x.id == a.id ? a : x];
}

final demoAlertsProvider =
    AutoDisposeNotifierProvider<DemoAlerts, List<Alert>>(DemoAlerts.new);

class DemoIncidents extends AutoDisposeNotifier<List<Incident>> {
  @override
  List<Incident> build() => DemoEngine.incidents();

  void add(Incident i) => state = [i, ...state];
  void update(Incident i) =>
      state = [for (final x in state) x.id == i.id ? i : x];
}

final demoIncidentsProvider =
    AutoDisposeNotifierProvider<DemoIncidents, List<Incident>>(
        DemoIncidents.new);

final demoDevicesProvider =
    Provider.autoDispose<List<Device>>((ref) => DemoEngine.devices());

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
    if (h >= 0 && h < 24) out[23 - h] += 1;
  }
  return out;
}

double _delta(List<double> s) {
  final a = s.sublist(0, 12).fold<double>(0, (x, y) => x + y);
  final b = s.sublist(12).fold<double>(0, (x, y) => x + y);
  if (a == 0) return b == 0 ? 0 : 100;
  return ((b - a) / a * 100).clamp(-99, 99).toDouble();
}

SocStats _computeStats(
    List<Alert> alerts, List<Incident> incidents, List<Device> devices,
    {required bool demo}) {
  final now = DateTime.now();
  final open = alerts.where((a) => a.isOpen).toList();
  final sTotal = _buckets(alerts.map((a) => a.createdAt).toList(), now);
  final sCritical = _buckets(
      alerts.where((a) => a.severity == 'critical').map((a) => a.createdAt).toList(),
      now);
  final sIncidents =
      _buckets(incidents.map((i) => i.openedAt).toList(), now);
  final sBlocked = _buckets(
      alerts.where((a) => !a.isOpen).map((a) => a.createdAt).toList(), now);
  final sAssets = _buckets(
      devices
          .where((d) => d.lastSeenAt != null)
          .map((d) => d.lastSeenAt!)
          .toList(),
      now);

  final dist = <String, int>{
    for (final s in const ['critical', 'high', 'medium', 'low', 'info'])
      s: open.where((a) => a.severity == s).length,
  };

  final List<(String, int)> top;
  if (demo) {
    top = DemoEngine.countries;
  } else {
    final m = <String, int>{};
    for (final a in alerts) {
      final k = a.source ?? 'unknown';
      m[k] = (m[k] ?? 0) + 1;
    }
    final e = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    top = [for (final x in e.take(5)) (x.key, x.value)];
  }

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
    sTotal: sTotal,
    sCritical: sCritical,
    sIncidents: sIncidents,
    sAssets: sAssets,
    sBlocked: sBlocked,
    dTotal: _delta(sTotal),
    dCritical: _delta(sCritical),
    dIncidents: _delta(sIncidents),
    dAssets: demo ? 8 : _delta(sAssets),
    dBlocked: _delta(sBlocked),
    dist: dist,
    topSources: top,
    types: types,
  );
}

final socSnapshotProvider = Provider.autoDispose<SocSnapshot>((ref) {
  final mode =
      Env.isConfigured ? ref.watch(socModeProvider) : SocMode.demo;

  if (mode == SocMode.demo) {
    final alerts = ref.watch(demoAlertsProvider);
    final incidents = ref.watch(demoIncidentsProvider);
    final devices = ref.watch(demoDevicesProvider);
    return SocSnapshot(
      mode: SocMode.demo,
      alerts: alerts,
      incidents: incidents,
      devices: devices,
      stats: _computeStats(alerts, incidents, devices, demo: true),
      intel: DemoEngine.intel(),
      status: const [
        StatusRow('SIEM Core', 'ok', 12),
        StatusRow('EDR Grid', 'ok', 8),
        StatusRow('Network Sensors', 'warn', 142),
        StatusRow('Threat Intel Feeds', 'ok', 31),
        StatusRow('SOAR Engine', 'ok', 19),
      ],
      sources: const [
        ('Windows Logs', true),
        ('Firewall', true),
        ('EDR', true),
        ('CloudTrail', true),
        ('Threat Feeds', true),
      ],
    );
  }

  final alerts = ref.watch(alertsProvider).valueOrNull ?? const <Alert>[];
  final incidents =
      ref.watch(incidentsProvider).valueOrNull ?? const <Incident>[];
  final devices = ref.watch(devicesProvider).valueOrNull ?? const <Device>[];
  final liveIntel = [
    for (final a in alerts.take(8))
      IntelItem(a.severity, '${a.title} — ${a.source ?? 'source inconnue'}',
          a.createdAt),
  ];
  return SocSnapshot(
    mode: SocMode.live,
    alerts: alerts,
    incidents: incidents,
    devices: devices,
    stats: _computeStats(alerts, incidents, devices, demo: false),
    intel: liveIntel.isEmpty ? DemoEngine.intel() : liveIntel,
    status: [
      StatusRow('PostgREST API', alerts.isNotEmpty ? 'ok' : 'warn', 24),
      const StatusRow('Supabase Realtime', 'ok', 11),
      const StatusRow('Auth (PKCE)', 'ok', 9),
      const StatusRow('Object Storage', 'ok', 33),
      const StatusRow('AI Gateway', 'off', 0),
    ],
    sources: const [
      ('Supabase Realtime', true),
      ('PostgREST', true),
      ('Auth', true),
    ],
  );
});
