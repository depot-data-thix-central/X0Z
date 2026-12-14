// lib/core/features/ops/ops_providers.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:sonathix_cyber_console/core/features/org/org_providers.dart';
import 'package:sonathix_cyber_console/core/supabase/supabase_providers.dart';

import 'models.dart';
import 'ops_repository.dart';

final opsRepositoryProvider =
    Provider<OpsRepository>((ref) => OpsRepository(ref.watch(supabaseProvider)));

final realtimeStatusProvider = StateProvider<String>((ref) => 'off');
final selectionProvider = StateProvider<Set<String>>((ref) => <String>{});

class AlertQueryNotifier extends Notifier<AlertQuery> {
  @override
  AlertQuery build() => const AlertQuery();
  void set(AlertQuery q) => state = q;
  void patch(AlertQuery Function(AlertQuery) f) => state = f(state);
}

final alertQueryProvider =
    NotifierProvider<AlertQueryNotifier, AlertQuery>(AlertQueryNotifier.new);

class AlertsPageNotifier extends AutoDisposeAsyncNotifier<AlertsPageResult> {
  RealtimeChannel? _channel;
  Timer? _debounce;
  bool _disposed = false;
  String? _orgId;

  @override
  Future<AlertsPageResult> build() async {
    _disposed = false;
    final client = ref.watch(supabaseProvider);
    final repo = ref.watch(opsRepositoryProvider);
    final q = ref.watch(alertQueryProvider);
    final m = await ref.watch(currentMembershipProvider.future);
    if (m == null) return const AlertsPageResult(items: [], total: 0);
    _orgId = m.orgId;

    _channel = client.channel('ops-alerts-page-${m.orgId}')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all, schema: 'ops', table: 'alerts',
        filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq, column: 'org_id', value: m.orgId),
        callback: (_) {
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 400), reload);
        },
      ).subscribe((status, _) {
        ref.read(realtimeStatusProvider.notifier).state =
            status == RealtimeSubscribeStatus.subscribed ? 'ok' : 'warn';
      });

    ref.onDispose(() {
      _disposed = true;
      _debounce?.cancel();
      final ch = _channel;
      if (ch != null) client.removeChannel(ch);
    });

    return repo.fetchAlertsPage(m.orgId, q);
  }

  Future<void> reload() async {
    final org = _orgId;
    if (org == null || _disposed) return;
    final next = await AsyncValue.guard(() => ref
        .read(opsRepositoryProvider)
        .fetchAlertsPage(org, ref.read(alertQueryProvider)));
    if (_disposed) return;
    if (next.hasError && state.hasValue) return;
    state = next;
  }
}

final alertsPageProvider =
    AsyncNotifierProvider.autoDispose<AlertsPageNotifier, AlertsPageResult>(
        AlertsPageNotifier.new);

final recentAlertsProvider = FutureProvider.autoDispose<List<Alert>>((ref) async {
  final m = await ref.watch(currentMembershipProvider.future);
  if (m == null) return const [];
  return ref.watch(opsRepositoryProvider).fetchRecentAlerts(m.orgId);
});

class IncidentsNotifier extends AutoDisposeAsyncNotifier<List<Incident>> {
  RealtimeChannel? _channel;
  Timer? _debounce;
  bool _disposed = false;
  String? _orgId;

  @override
  Future<List<Incident>> build() async {
    _disposed = false;
    final client = ref.watch(supabaseProvider);
    final m = await ref.watch(currentMembershipProvider.future);
    if (m == null) return const [];
    _orgId = m.orgId;
    _channel = client.channel('ops-incidents-${m.orgId}')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all, schema: 'ops', table: 'incidents',
        filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq, column: 'org_id', value: m.orgId),
        callback: (_) {
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 400), reload);
        },
      ).subscribe();
    ref.onDispose(() {
      _disposed = true;
      _debounce?.cancel();
      final ch = _channel;
      if (ch != null) client.removeChannel(ch);
    });
    return ref.watch(opsRepositoryProvider).fetchIncidents(m.orgId);
  }

  Future<void> reload() async {
    final org = _orgId;
    if (org == null || _disposed) return;
    final next = await AsyncValue.guard(
        () => ref.read(opsRepositoryProvider).fetchIncidents(org));
    if (_disposed || (next.hasError && state.hasValue)) return;
    state = next;
  }
}

final incidentsProvider =
    AsyncNotifierProvider.autoDispose<IncidentsNotifier, List<Incident>>(
        IncidentsNotifier.new);

final devicesProvider = FutureProvider.autoDispose<List<Device>>((ref) async {
  final m = await ref.watch(currentMembershipProvider.future);
  if (m == null) return const [];
  return ref.watch(opsRepositoryProvider).fetchDevices(m.orgId);
});

final indicatorsProvider =
    FutureProvider.autoDispose<List<ThreatIndicator>>((ref) async {
  final m = await ref.watch(currentMembershipProvider.future);
  if (m == null) return const [];
  return ref.watch(opsRepositoryProvider).fetchIndicators(m.orgId);
});

final savedViewsProvider = FutureProvider.autoDispose
    .family<List<SavedView>, String>((ref, module) async {
  await ref.watch(currentMembershipProvider.future);
  return ref.watch(opsRepositoryProvider).fetchSavedViews(module);
});

final timelineProvider = FutureProvider.autoDispose
    .family<List<IncidentEntry>, String>((ref, incidentId) async {
  await ref.watch(currentMembershipProvider.future);
  return ref.watch(opsRepositoryProvider).fetchTimeline(incidentId);
});

class AuditQueryNotifier extends Notifier<AuditQuery> {
  @override
  AuditQuery build() => const AuditQuery();
  void set(AuditQuery q) => state = q;
}

final auditQueryProvider =
    NotifierProvider<AuditQueryNotifier, AuditQuery>(AuditQueryNotifier.new);

final auditPageProvider =
    FutureProvider.autoDispose<AuditPageResult>((ref) async {
  final m = await ref.watch(currentMembershipProvider.future);
  if (m == null) return const AuditPageResult(items: [], total: 0);
  return ref
      .watch(opsRepositoryProvider)
      .fetchAuditPage(m.orgId, ref.watch(auditQueryProvider));
});

class HealthReport {
  const HealthReport({
    required this.apiOk, required this.apiMs, required this.realtime,
    required this.authOk, required this.agentsFresh, required this.agentsTotal,
  });
  final bool apiOk, authOk;
  final int apiMs, agentsFresh, agentsTotal;
  final String realtime;
  bool get overallOk => apiOk && authOk && realtime == 'ok';
}

final healthProvider = FutureProvider.autoDispose<HealthReport>((ref) async {
  final client = ref.watch(supabaseProvider);
  final repo = ref.watch(opsRepositoryProvider);
  final devices = await ref.watch(devicesProvider.future);
  var apiOk = false;
  var ms = 0;
  try {
    ms = await repo.ping();
    apiOk = true;
  } catch (_) {}
  final fresh = devices.where((d) => !d.isStale).length;
  final t = Timer(const Duration(seconds: 30), () => ref.invalidateSelf());
  ref.onDispose(t.cancel);
  return HealthReport(
    apiOk: apiOk, apiMs: ms,
    realtime: ref.watch(realtimeStatusProvider),
    authOk: client.auth.currentSession != null,
    agentsFresh: fresh, agentsTotal: devices.length,
  );
});
