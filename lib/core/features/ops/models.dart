
// lib/core/features/ops/models.dart
class Alert {
  const Alert({
    required this.id,
    required this.orgId,
    required this.title,
    required this.severity,
    required this.status,
    required this.createdAt,
    this.incidentId,
    this.assignedTo,
    this.source,
    this.destination,
    this.sourceCountry,
    this.sourceLat,
    this.sourceLon,
    this.ruleId,
  });

  final String id;
  final String orgId;
  final String title;
  final String severity;
  final String status;
  final DateTime createdAt;
  final String? incidentId;
  final String? assignedTo;
  final String? source;
  final String? destination;
  final String? sourceCountry;
  final double? sourceLat;
  final double? sourceLon;
  final String? ruleId;

  bool get isOpen => status != 'resolved' && status != 'false_positive';
  bool get hasGeo => sourceLat != null && sourceLon != null;

  Alert copyWith({String? status, String? incidentId, String? assignedTo}) =>
      Alert(
        id: id, orgId: orgId, title: title, severity: severity,
        status: status ?? this.status, createdAt: createdAt,
        incidentId: incidentId ?? this.incidentId,
        assignedTo: assignedTo ?? this.assignedTo,
        source: source, destination: destination,
        sourceCountry: sourceCountry, sourceLat: sourceLat,
        sourceLon: sourceLon, ruleId: ruleId,
      );

  factory Alert.fromMap(Map<String, dynamic> m) => Alert(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        title: m['title'] as String,
        severity: m['severity'] as String,
        status: m['status'] as String,
        createdAt: DateTime.parse(m['created_at'] as String),
        incidentId: m['incident_id'] as String?,
        assignedTo: m['assigned_to'] as String?,
        source: m['source'] as String?,
        destination: m['destination'] as String?,
        sourceCountry: m['source_country'] as String?,
        sourceLat: (m['source_lat'] as num?)?.toDouble(),
        sourceLon: (m['source_lon'] as num?)?.toDouble(),
        ruleId: m['rule_id'] as String?,
      );
}

class Incident {
  const Incident({
    required this.id, required this.orgId, required this.title,
    required this.severity, required this.status, required this.openedAt,
    this.assignedTo,
  });
  final String id, orgId, title, severity, status;
  final DateTime openedAt;
  final String? assignedTo;
  bool get isOpen => status != 'resolved' && status != 'closed';

  factory Incident.fromMap(Map<String, dynamic> m) => Incident(
        id: m['id'] as String, orgId: m['org_id'] as String,
        title: m['title'] as String, severity: m['severity'] as String,
        status: m['status'] as String,
        openedAt: DateTime.parse(m['opened_at'] as String),
        assignedTo: m['assigned_to'] as String?,
      );
}

class IncidentEntry {
  const IncidentEntry({
    required this.id, required this.incidentId, required this.entryType,
    required this.body, required this.createdAt, this.authorId,
  });
  final String id, incidentId, entryType, body;
  final DateTime createdAt;
  final String? authorId;

  factory IncidentEntry.fromMap(Map<String, dynamic> m) => IncidentEntry(
        id: '${m['id']}', incidentId: m['incident_id'] as String,
        entryType: m['entry_type'] as String, body: m['body'] as String,
        createdAt: DateTime.parse(m['created_at'] as String),
        authorId: m['author_id'] as String?,
      );
}

class Device {
  const Device({
    required this.id, required this.hostname, required this.osFamily,
    required this.criticality, required this.compliance,
    this.osVersion, this.lastSeenAt,
  });
  final String id, hostname, osFamily;
  final String? osVersion;
  final int criticality;
  final String compliance;
  final DateTime? lastSeenAt;

  bool get isStale =>
      lastSeenAt == null ||
      DateTime.now().difference(lastSeenAt!) > const Duration(minutes: 15);
  bool get needsAttention => isStale || compliance == 'non_compliant';

  factory Device.fromMap(Map<String, dynamic> m) => Device(
        id: m['id'] as String, hostname: m['hostname'] as String,
        osFamily: m['os_family'] as String, osVersion: m['os_version'] as String?,
        criticality: (m['criticality'] as num).toInt(),
        compliance: m['compliance'] as String,
        lastSeenAt: m['last_seen_at'] == null
            ? null : DateTime.parse(m['last_seen_at'] as String),
      );
}

class ThreatIndicator {
  const ThreatIndicator({
    required this.id, required this.iocType, required this.value,
    required this.severity, required this.sourceFeed, required this.lastSeen,
    this.description,
  });
  final String id, iocType, value, severity, sourceFeed;
  final DateTime lastSeen;
  final String? description;

  factory ThreatIndicator.fromMap(Map<String, dynamic> m) => ThreatIndicator(
        id: m['id'] as String, iocType: m['ioc_type'] as String,
        value: m['value'] as String, severity: m['severity'] as String,
        sourceFeed: m['source_feed'] as String,
        lastSeen: DateTime.parse(m['last_seen'] as String),
        description: m['description'] as String?,
      );
}

class SavedView {
  const SavedView({
    required this.id, required this.name, required this.module,
    required this.filters,
  });
  final String id, name, module;
  final Map<String, dynamic> filters;

  factory SavedView.fromMap(Map<String, dynamic> m) => SavedView(
        id: m['id'] as String, name: m['name'] as String,
        module: m['module'] as String,
        filters: (m['filters'] as Map?)?.cast<String, dynamic>() ?? {},
      );
}

class AuditEntry {
  const AuditEntry({
    required this.id, required this.action, required this.entity,
    required this.at, required this.details, this.orgId, this.actorId,
    this.entityId,
  });
  final String id, action, entity;
  final DateTime at;
  final Map<String, dynamic> details;
  final String? orgId, actorId, entityId;

  factory AuditEntry.fromMap(Map<String, dynamic> m) => AuditEntry(
        id: '${m['id']}', action: m['action'] as String,
        entity: m['entity'] as String,
        at: DateTime.parse(m['at'] as String),
        details: (m['details'] as Map?)?.cast<String, dynamic>() ?? {},
        orgId: m['org_id'] as String?, actorId: m['actor_id'] as String?,
        entityId: m['entity_id'] as String?,
      );
}

class AlertQuery {
  const AlertQuery({
    this.severity, this.status, this.search = '', this.page = 0,
    this.pageSize = 50, this.desc = true,
  });
  final String? severity, status;
  final String search;
  final int page, pageSize;
  final bool desc;

  AlertQuery copyWith({
    String? severity, String? status, String? search, int? page,
    bool? desc, bool clearSeverity = false, bool clearStatus = false,
  }) => AlertQuery(
        severity: clearSeverity ? null : (severity ?? this.severity),
        status: clearStatus ? null : (status ?? this.status),
        search: search ?? this.search,
        page: page ?? this.page,
        pageSize: pageSize,
        desc: desc ?? this.desc,
      );

  Map<String, dynamic> toJson() => {
        'severity': severity, 'status': status, 'search': search, 'desc': desc,
      };

  factory AlertQuery.fromJson(Map<String, dynamic> j) => AlertQuery(
        severity: j['severity'] as String?, status: j['status'] as String?,
        search: (j['search'] as String?) ?? '', desc: (j['desc'] as bool?) ?? true,
      );
}

class AlertsPageResult {
  const AlertsPageResult({required this.items, required this.total});
  final List<Alert> items;
  final int total;
}

class AuditQuery {
  const AuditQuery({this.action, this.search = '', this.page = 0, this.pageSize = 50});
  final String? action;
  final String search;
  final int page, pageSize;
  AuditQuery copyWith({String? action, String? search, int? page, bool clearAction = false}) =>
      AuditQuery(
        action: clearAction ? null : (action ?? this.action),
        search: search ?? this.search, page: page ?? this.page, pageSize: pageSize,
      );
}

class AuditPageResult {
  const AuditPageResult({required this.items, required this.total});
  final List<AuditEntry> items;
  final int total;
}
