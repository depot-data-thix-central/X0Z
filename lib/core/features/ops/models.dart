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
  });

  final String id;
  final String orgId;
  final String title;
  final String severity;
  final String status;
  final DateTime createdAt;
  final String? incidentId;
  final String? assignedTo;

  bool get isOpen => status != 'resolved' && status != 'false_positive';

  factory Alert.fromMap(Map<String, dynamic> m) => Alert(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        title: m['title'] as String,
        severity: m['severity'] as String,
        status: m['status'] as String,
        createdAt: DateTime.parse(m['created_at'] as String),
        incidentId: m['incident_id'] as String?,
        assignedTo: m['assigned_to'] as String?,
      );
}

class Incident {
  const Incident({
    required this.id,
    required this.orgId,
    required this.title,
    required this.severity,
    required this.status,
    required this.openedAt,
    this.assignedTo,
  });

  final String id;
  final String orgId;
  final String title;
  final String severity;
  final String status;
  final DateTime openedAt;
  final String? assignedTo;

  bool get isOpen => status != 'resolved' && status != 'closed';

  factory Incident.fromMap(Map<String, dynamic> m) => Incident(
        id: m['id'] as String,
        orgId: m['org_id'] as String,
        title: m['title'] as String,
        severity: m['severity'] as String,
        status: m['status'] as String,
        openedAt: DateTime.parse(m['opened_at'] as String),
        assignedTo: m['assigned_to'] as String?,
      );
}

class Device {
  const Device({
    required this.id,
    required this.hostname,
    required this.osFamily,
    required this.criticality,
    required this.compliance,
    this.osVersion,
    this.lastSeenAt,
  });

  final String id;
  final String hostname;
  final String osFamily;
  final String? osVersion;
  final int criticality;
  final String compliance;
  final DateTime? lastSeenAt;

  bool get isStale =>
      lastSeenAt == null ||
      DateTime.now().difference(lastSeenAt!) > const Duration(minutes: 15);

  bool get needsAttention => isStale || compliance == 'non_compliant';

  factory Device.fromMap(Map<String, dynamic> m) => Device(
        id: m['id'] as String,
        hostname: m['hostname'] as String,
        osFamily: m['os_family'] as String,
        osVersion: m['os_version'] as String?,
        criticality: (m['criticality'] as num).toInt(),
        compliance: m['compliance'] as String,
        lastSeenAt: m['last_seen_at'] == null
            ? null
            : DateTime.parse(m['last_seen_at'] as String),
      );
}
