import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/supabase/supabase_providers.dart';

class Membership {
  const Membership({
    required this.orgId,
    required this.orgName,
    required this.edition,
    required this.role,
  });

  final String orgId;
  final String orgName;
  final String edition;
  final String role;

  bool get canOperate => role == 'org_admin' || role == 'analyst';
  bool get isAdmin => role == 'org_admin';

  factory Membership.fromMap(Map<String, dynamic> m) {
    final o = (m['organizations'] as Map?)?.cast<String, dynamic>() ?? {};
    return Membership(
      orgId: m['org_id'] as String,
      role: m['role'] as String,
      orgName: (o['name'] ?? '') as String,
      edition: (o['edition'] ?? '') as String,
    );
  }
}

final membershipsProvider = FutureProvider<List<Membership>>((ref) async {
  final c = ref.watch(supabaseProvider);
  final rows = await c
      .schema('core')
      .from('memberships')
      .select('role, org_id, organizations(id, name, edition)')
      .eq('active', true);
  return rows.map<Membership>(Membership.fromMap).toList();
});

class SelectedOrgNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String orgId) => state = orgId;
}

final selectedOrgIdProvider =
    NotifierProvider<SelectedOrgNotifier, String?>(SelectedOrgNotifier.new);

final currentMembershipProvider = FutureProvider<Membership?>((ref) async {
  final list = await ref.watch(membershipsProvider.future);
  final selected = ref.watch(selectedOrgIdProvider);
  if (list.isEmpty) return null;
  return list.firstWhere((m) => m.orgId == selected, orElse: () => list.first);
});
