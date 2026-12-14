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

/// Alertes avec realtime : un seul canal par organisation, fermé à la destruction.
class AlertsNotifier extends AutoDisposeAsyncNotifier<List<Alert>> {
  RealtimeChannel? _channel;
  Timer? _debounce;
  bool _disposed = false;
  String? _orgId;

  @override
  Future<List<Alert>> build() async {
    _disposed = false;
    final client = ref.watch(supabaseProvider);
    final repo = ref.watch(opsRepositoryProvider);
    final m = await ref.watch(currentMembershipProvider.future);
    if (m == null) return const [];
    _orgId = m.orgId;

    _channel = client
        .channel('ops-alerts-${m.orgId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'ops',
          table: 'alerts',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'org_id',
            value: m.orgId,
          ),
          callback: (_) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 400), _reload);
          },
        )
        .subscribe();

    ref.onDispose(() {
      _disposed = true;
      _debounce?.cancel();
      final ch = _channel;
      if (ch != null) client.removeChannel(ch);
    });

    return repo.fetchAlerts(m.orgId);
  }

  Future<void> _reload() async {
    final org = _orgId;
    if (org == null || _disposed) return;
    final next = await AsyncValue.guard(
        () => ref.read(opsRepositoryProvider).fetchAlerts(org));
    if (_disposed) return;
    if (next.hasError && state.hasValue) return;
    state = next;
  }

  Future<void> setStatus(Alert a, String status) async {
    await ref.read(opsRepositoryProvider).setAlertStatus(a, status);
    await _reload();
  }

  Future<void> assignToMe(Alert a) async {
    await ref.read(opsRepositoryProvider).assignAlertToMe(a);
    await _reload();
  }

  Future<void> createIncident(Alert a) async {
    await ref.read(opsRepositoryProvider).createIncidentFromAlert(a);
    ref.invalidate(incidentsProvider);
    await _reload();
  }
}

final alertsProvider =
    AsyncNotifierProvider.autoDispose<AlertsNotifier, List<Alert>>(
        AlertsNotifier.new);

final incidentsProvider =
    FutureProvider.autoDispose<List<Incident>>((ref) async {
  final m = await ref.watch(currentMembershipProvider.future);
  if (m == null) return const [];
  return ref.watch(opsRepositoryProvider).fetchIncidents(m.orgId);
});

final devicesProvider = FutureProvider.autoDispose<List<Device>>((ref) async {
  final m = await ref.watch(currentMembershipProvider.future);
  if (m == null) return const [];
  return ref.watch(opsRepositoryProvider).fetchDevices(m.orgId);
});
