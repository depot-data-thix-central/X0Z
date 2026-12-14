// lib/core/features/ops/ops_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';

/// Accès données réel — Supabase/PostgREST + RPC atomiques côté serveur.
class OpsRepository {
  OpsRepository(this._c);
  final SupabaseClient _c;

  String get _uid => _c.auth.currentUser!.id;
  SupabaseQuerySchema get _ops => _c.schema('ops');
  SupabaseQuerySchema get _assets => _c.schema('assets');
  SupabaseQuerySchema get _core => _c.schema('core');
  SupabaseQuerySchema get _audit => _c.schema('audit');

  String _sanitize(String q) => q.replaceAll(RegExp(r'[,()%]'), ' ').trim();

  Future<AlertsPageResult> fetchAlertsPage(String orgId, AlertQuery q) async {
    var query = _ops.from('alerts').select('*').eq('org_id', orgId);
    if (q.severity != null) query = query.eq('severity', q.severity!);
    if (q.status != null) query = query.eq('status', q.status!);
    final s = _sanitize(q.search);
    if (s.isNotEmpty) {
      query = query.or('title.ilike.%$s%,source.ilike.%$s%,destination.ilike.%$s%');
    }
    final res = await query
        .order('created_at', ascending: !q.desc)
        .range(q.page * q.pageSize, (q.page + 1) * q.pageSize - 1)
        .count(CountOption.exact);
    return AlertsPageResult(
      items: res.data.map<Alert>(Alert.fromMap).toList(),
      total: res.count ?? 0,
    );
  }

  Future<List<Alert>> fetchRecentAlerts(String orgId, {int limit = 300}) async {
    final rows = await _ops.from('alerts').select('*')
        .eq('org_id', orgId).order('created_at', ascending: false).limit(limit);
    return rows.map<Alert>(Alert.fromMap).toList();
  }

  Future<List<Incident>> fetchIncidents(String orgId) async {
    final rows = await _ops.from('incidents').select('*')
        .eq('org_id', orgId).order('opened_at', ascending: false).limit(300);
    return rows.map<Incident>(Incident.fromMap).toList();
  }

  Future<List<IncidentEntry>> fetchTimeline(String incidentId) async {
    final rows = await _ops.from('incident_timeline').select('*')
        .eq('incident_id', incidentId).order('created_at').limit(500);
    return rows.map<IncidentEntry>(IncidentEntry.fromMap).toList();
  }

  Future<List<Device>> fetchDevices(String orgId) async {
    final rows = await _assets.from('devices').select('*')
        .eq('org_id', orgId).order('hostname').limit(2000);
    return rows.map<Device>(Device.fromMap).toList();
  }

  Future<List<ThreatIndicator>> fetchIndicators(String orgId, {int limit = 30}) async {
    final rows = await _ops.from('threat_indicators').select('*')
        .eq('org_id', orgId).order('last_seen', ascending: false).limit(limit);
    return rows.map<ThreatIndicator>(ThreatIndicator.fromMap).toList();
  }

  Future<AuditPageResult> fetchAuditPage(String orgId, AuditQuery q) async {
    var query = _audit.from('log').select('*').eq('org_id', orgId);
    if (q.action != null) query = query.eq('action', q.action!);
    final s = _sanitize(q.search);
    if (s.isNotEmpty) query = query.ilike('entity', '%$s%');
    final res = await query.order('at', ascending: false)
        .range(q.page * q.pageSize, (q.page + 1) * q.pageSize - 1)
        .count(CountOption.exact);
    return AuditPageResult(
      items: res.data.map<AuditEntry>(AuditEntry.fromMap).toList(),
      total: res.count ?? 0,
    );
  }

  Future<List<SavedView>> fetchSavedViews(String module) async {
    final rows = await _ops.from('saved_views').select('*')
        .eq('module', module).eq('user_id', _uid).order('name');
    return rows.map<SavedView>(SavedView.fromMap).toList();
  }

  Future<void> setAlertStatus(String id, String status) =>
      _ops.rpc('set_alert_status', params: {'p_alert_id': id, 'p_status': status});

  Future<void> assignAlertToMe(String id) =>
      _ops.rpc('assign_alert', params: {'p_alert_id': id});

  Future<String> createIncidentFromAlert(String id) async =>
      (await _ops.rpc('create_incident_from_alert', params: {'p_alert_id': id})) as String;

  Future<int> bulkAlertStatus(List<String> ids, String status) async =>
      (await _ops.rpc('bulk_alert_status',
          params: {'p_ids': ids, 'p_status': status})) as int;

  Future<int> bulkAssignToMe(List<String> ids) async =>
      (await _ops.rpc('bulk_assign', params: {'p_ids': ids})) as int;

  Future<void> setIncidentStatus(String id, String status) =>
      _ops.rpc('set_incident_status',
          params: {'p_incident_id': id, 'p_status': status});

  Future<void> addIncidentEntry(String id, String type, String body) =>
      _ops.rpc('add_incident_entry',
          params: {'p_incident_id': id, 'p_entry_type': type, 'p_body': body});

  Future<void> saveView(String name, String module, Map<String, dynamic> filters) =>
      _ops.rpc('save_view',
          params: {'p_name': name, 'p_module': module, 'p_filters': filters});

  Future<void> deleteView(String id) =>
      _ops.rpc('delete_view', params: {'p_id': id});

  Future<void> setDeviceCriticality(String id, int criticality) =>
      _assets.rpc('set_device_criticality',
          params: {'p_id': id, 'p_criticality': criticality});

  Future<void> recordExport(String module, String format, int rows) =>
      _audit.rpc('record_export',
          params: {'p_module': module, 'p_format': format, 'p_rows': rows});

  Future<void> createOrganization(String name, String slug) =>
      _core.rpc('create_organization', params: {'p_name': name, 'p_slug': slug});

  Future<int> ping() async {
    final sw = Stopwatch()..start();
    await _core.from('organizations').select('id').limit(1);
    return sw.elapsedMilliseconds;
  }
}
