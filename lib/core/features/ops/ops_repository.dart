// lib/core/features/ops/ops_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';

/// Unique point d'accès aux données. Remplaçable par un client API Go plus tard.
class OpsRepository {
  OpsRepository(this._c);
  final SupabaseClient _c;

  String get _uid => _c.auth.currentUser!.id;

  // supabase_flutter >= 2.8 : .schema() retourne SupabaseQuerySchema.
  SupabaseQuerySchema get _ops => _c.schema('ops');

  Future<List<Alert>> fetchAlerts(String orgId) async {
    final rows = await _ops
        .from('alerts')
        .select()
        .eq('org_id', orgId)
        .order('created_at', ascending: false)
        .limit(300);
    return rows.map<Alert>(Alert.fromMap).toList();
  }

  Future<List<Incident>> fetchIncidents(String orgId) async {
    final rows = await _ops
        .from('incidents')
        .select()
        .eq('org_id', orgId)
        .order('opened_at', ascending: false)
        .limit(300);
    return rows.map<Incident>(Incident.fromMap).toList();
  }

  Future<List<Device>> fetchDevices(String orgId) async {
    final rows = await _c
        .schema('assets')
        .from('devices')
        .select()
        .eq('org_id', orgId)
        .order('hostname')
        .limit(1000);
    return rows.map<Device>(Device.fromMap).toList();
  }

  /// Scopé org en plus de la RLS (défense en profondeur).
  Future<void> setAlertStatus(Alert a, String status) async {
    await _ops
        .from('alerts')
        .update({'status': status})
        .eq('id', a.id)
        .eq('org_id', a.orgId);
  }

  Future<void> assignAlertToMe(Alert a) async {
    await _ops
        .from('alerts')
        .update({'assigned_to': _uid})
        .eq('id', a.id)
        .eq('org_id', a.orgId);
  }

  /// Non atomique (3 appels). Version atomique : RPC
  /// ops.create_incident_from_alert après application de 0001_socle.sql.
  Future<void> createIncidentFromAlert(Alert a) async {
    final inc = await _ops
        .from('incidents')
        .insert({
          'org_id': a.orgId,
          'title': a.title,
          'severity': a.severity,
          'opened_by': _uid,
          'assigned_to': _uid,
        })
        .select()
        .single();
    final incidentId = inc['id'] as String;
    await _ops
        .from('alerts')
        .update({'incident_id': incidentId, 'status': 'in_progress'})
        .eq('id', a.id)
        .eq('org_id', a.orgId);
    await _ops.from('incident_timeline').insert({
      'org_id': a.orgId,
      'incident_id': incidentId,
      'author_id': _uid,
      'entry_type': 'note',
      'body': 'Incident créé depuis l\'alerte ${a.id}',
    });
  }

  Future<void> setIncidentStatus(Incident i, String status) async {
    await _ops
        .from('incidents')
        .update({
          'status': status,
          'closed_at':
              status == 'closed' ? DateTime.now().toUtc().toIso8601String() : null,
        })
        .eq('id', i.id)
        .eq('org_id', i.orgId);
    await _ops.from('incident_timeline').insert({
      'org_id': i.orgId,
      'incident_id': i.id,
      'author_id': _uid,
      'entry_type': 'status_change',
      'body': '${i.status} → $status',
    });
  }

  Future<void> createOrganization(String name, String slug) async {
    await _c
        .schema('core')
        .rpc('create_organization', params: {'p_name': name, 'p_slug': slug});
  }
}
