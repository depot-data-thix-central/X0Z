// lib/core/features/shell/app_shell.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:sonathix_cyber_console/core/features/dashboard/soc_data.dart';
import 'package:sonathix_cyber_console/core/features/dashboard/widgets/soc_widgets.dart';
import 'package:sonathix_cyber_console/core/features/ops/ops_providers.dart';
import 'package:sonathix_cyber_console/core/features/org/org_providers.dart';
import 'package:sonathix_cyber_console/core/i18n/strings.dart';
import 'package:sonathix_cyber_console/core/supabase/supabase_providers.dart';
import 'package:sonathix_cyber_console/core/theme/app_theme.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = Soc.of(context);
    final snap = ref.watch(socSnapshotProvider);
    final health = ref.watch(healthProvider).valueOrNull;
    final m = ref.watch(currentMembershipProvider).valueOrNull;
    final canAudit = m != null && (m.isAdmin || m.role == 'auditor');

    final routes = [
      '/dashboard', '/alerts', '/incidents', '/devices',
      if (canAudit) '/audit',
    ];
    final icons = [
      Icons.space_dashboard_outlined,
      Icons.notifications_active_outlined,
      Icons.local_fire_department_outlined,
      Icons.devices_outlined,
      if (canAudit) Icons.fact_check_outlined,
    ];
    final labelKeys = ['dashboard', 'alerts', 'incidents', 'devices',
      if (canAudit) 'audit'];
    final labels = [for (final k in labelKeys) ref.t(k)];

    final loc = GoRouterState.of(context).matchedLocation;
    var idx = routes.indexWhere(loc.startsWith);
    if (idx < 0) idx = 0;
    final wide = MediaQuery.sizeOf(context).width >= 1000;

    final membership = ref.watch(currentMembershipProvider);
    final body = membership.when(
      data: (mm) => mm == null ? const _NoOrganizationView() : child,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => Center(
        child: FilledButton(
          onPressed: () => ref.invalidate(membershipsProvider),
          child: Text(ref.t('retry')),
        ),
      ),
    );

    final ticker = ThreatTicker(items: snap.intel);

    if (wide) {
      return Scaffold(
        body: Row(children: [
          _Sidebar(
            routes: routes, icons: icons, labels: labels, idx: idx,
            snap: snap, orgName: m?.orgName ?? ref.t('app_title'),
            role: m?.role ?? '—',
          ),
          VerticalDivider(width: 1, color: p.line),
          Expanded(child: Column(children: [
            _TopBar(title: labels[idx], ok: health?.overallOk ?? false),
            Divider(height: 1, color: p.line),
            Expanded(child: body),
            ticker,
          ])),
        ]),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(labels[idx],
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        actions: const [_TopActions(compact: true)],
      ),
      body: Column(children: [Expanded(child: body), ticker]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: idx,
        onDestinationSelected: (i) => context.go(routes[i]),
        destinations: [
          for (var i = 0; i < routes.length; i++)
            NavigationDestination(icon: Icon(icons[i]), label: labels[i]),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.ok});
  final String title;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final p = Soc.of(context);
    final c = ok ? p.green : p.amber;
    return Container(
      height: 56,
      color: p.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        Text(title,
            style: TextStyle(color: p.ink, fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: c.withAlpha(30),
            border: Border.all(color: c.withAlpha(110)),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 6, height: 6,
                decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text(ok ? 'PRODUCTION' : 'DEGRADED',
                style: TextStyle(color: c, fontSize: 9.5,
                    fontWeight: FontWeight.w800, letterSpacing: .8)),
          ]),
        ),
        const Spacer(),
        const _TopActions(compact: false),
      ]),
    );
  }
}

class _TopActions extends ConsumerWidget {
  const _TopActions({required this.compact});
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = Soc.of(context);
    final dark = ref.watch(themeModeProvider) == ThemeMode.dark;
    final snap = ref.watch(socSnapshotProvider);
    final size = compact ? 18.0 : 20.0;
    final orgs = ref.watch(membershipsProvider).valueOrNull ?? const <Membership>[];

    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (orgs.length > 1)
        PopupMenuButton<String>(
          icon: Icon(Icons.swap_horiz, size: size, color: p.muted),
          onSelected: (id) {
            ref.read(selectedOrgIdProvider.notifier).select(id);
            ref.invalidate(incidentsProvider);
            ref.invalidate(devicesProvider);
            ref.invalidate(recentAlertsProvider);
          },
          itemBuilder: (_) => [
            for (final o in orgs)
              PopupMenuItem(value: o.orgId, child: Text(o.orgName)),
          ],
        ),
      IconButton(
        tooltip: ref.t('theme'),
        icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            size: size, color: p.muted),
        onPressed: () => ref.read(themeModeProvider.notifier).state =
            dark ? ThemeMode.light : ThemeMode.dark,
      ),
      TextButton(
        onPressed: () => ref.read(langProvider.notifier).toggle(),
        child: Text(ref.watch(langProvider) == AppLang.fr ? 'EN' : 'FR',
            style: TextStyle(color: p.brand, fontSize: 12, fontWeight: FontWeight.w800)),
      ),
      Stack(children: [
        IconButton(
          tooltip: ref.t('alerts'),
          icon: Icon(Icons.notifications_none, size: size, color: p.muted),
          onPressed: () => context.go('/alerts'),
        ),
        if (snap.stats.criticalOpen > 0)
          Positioned(
            right: 6, top: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                  color: p.red, borderRadius: BorderRadius.circular(99)),
              child: Text('${snap.stats.criticalOpen}',
                  style: const TextStyle(color: Colors.white, fontSize: 8.5,
                      fontWeight: FontWeight.w800)),
            ),
          ),
      ]),
      IconButton(
        tooltip: ref.t('sign_out'),
        icon: Icon(Icons.logout, size: size, color: p.muted),
        onPressed: () => ref.read(supabaseProvider).auth.signOut(),
      ),
    ]);
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.routes, required this.icons, required this.labels,
    required this.idx, required this.snap, required this.orgName,
    required this.role,
  });
  final List<String> routes, labels;
  final List<IconData> icons;
  final int idx;
  final SocSnapshot snap;
  final String orgName, role;

  @override
  Widget build(BuildContext context) {
    final p = Soc.of(context);
    final badges = [0, snap.stats.openAlerts, snap.stats.openIncidents, 0, 0];
    return Container(
      width: 258,
      color: p.surface,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
          child: Row(children: [
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [p.brand, p.violet],
                    begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(11),
                boxShadow: [BoxShadow(color: p.brand.withAlpha(90), blurRadius: 14)],
              ),
              child: const Icon(Icons.shield_outlined, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('SONATHIX',
                  style: TextStyle(color: p.ink, fontSize: 14,
                      fontWeight: FontWeight.w900, letterSpacing: 1.6)),
              Text('Cyber Defense Console',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.muted, fontSize: 9.5)),
            ])),
          ]),
        ),
        Divider(height: 1, color: p.line),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text('SUPERVISION',
              style: TextStyle(color: p.muted, fontSize: 9.5,
                  fontWeight: FontWeight.w800, letterSpacing: 1.2)),
        ),
        for (var i = 0; i < routes.length; i++)
          _NavTile(
            icon: icons[i],
            label: labels[i],
            selected: i == idx,
            badge: badges[i],
            onTap: () => context.go(routes[i]),
          ),
        const Spacer(),
        Divider(height: 1, color: p.line),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Text('DATA SOURCES',
              style: TextStyle(color: p.muted, fontSize: 9.5,
                  fontWeight: FontWeight.w800, letterSpacing: 1.2)),
        ),
        for (final s in snap.sources)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
            child: Row(children: [
              Expanded(child: Text(s.$1,
                  style: TextStyle(color: p.muted, fontSize: 11.5))),
              Container(
                width: 6, height: 6,
                decoration: BoxDecoration(
                  color: s.$2 ? p.green : p.info, shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: (s.$2 ? p.green : p.info).withAlpha(120),
                        blurRadius: 5)
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Text(s.$2 ? 'OK' : 'OFF',
                  style: TextStyle(color: s.$2 ? p.green : p.info,
                      fontSize: 9.5, fontWeight: FontWeight.w700)),
            ]),
          ),
        const SizedBox(height: 8),
        Divider(height: 1, color: p.line),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            CircleAvatar(
              radius: 15,
              backgroundColor: p.brand.withAlpha(50),
              child: Text('AS',
                  style: TextStyle(color: p.brand, fontSize: 11,
                      fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(role,
                  style: TextStyle(color: p.ink, fontSize: 12,
                      fontWeight: FontWeight.w700)),
              Text(orgName, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.muted, fontSize: 10)),
            ])),
          ]),
        ),
      ]),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon, required this.label, required this.selected,
    required this.badge, required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Soc.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Material(
        color: selected ? p.brand.withAlpha(36) : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(children: [
              Icon(icon, size: 18, color: selected ? p.brand : p.muted),
              const SizedBox(width: 11),
              Expanded(child: Text(label,
                  style: TextStyle(
                      color: selected ? p.ink : p.muted, fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500))),
              if (badge > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                      color: p.red.withAlpha(40),
                      borderRadius: BorderRadius.circular(99)),
                  child: Text('$badge',
                      style: TextStyle(color: p.red, fontSize: 10,
                          fontWeight: FontWeight.w800)),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _NoOrganizationView extends ConsumerStatefulWidget {
  const _NoOrganizationView();
  @override
  ConsumerState<_NoOrganizationView> createState() => _NoOrganizationViewState();
}

class _NoOrganizationViewState extends ConsumerState<_NoOrganizationView> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _slug = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _slug.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (!_form.currentState!.validate()) return;
    setState(() { _busy = true; _error = null; });
    try {
      await ref.read(opsRepositoryProvider)
          .createOrganization(_name.text.trim(), _slug.text.trim());
      if (!mounted) return;
      ref.invalidate(membershipsProvider);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Soc.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: GlassCard(
          child: Form(
            key: _form,
            child: Column(mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(ref.t('no_org_title'),
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(ref.t('no_org_help'), style: TextStyle(color: p.muted)),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                decoration: InputDecoration(labelText: ref.t('org_name')),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? ref.t('required') : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _slug,
                decoration: InputDecoration(labelText: ref.t('org_slug')),
                validator: (v) =>
                    RegExp(r'^[a-z0-9-]{3,50}$').hasMatch((v ?? '').trim())
                        ? null : ref.t('slug_invalid'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _create,
                child: _busy
                    ? const SizedBox(height: 18, width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(ref.t('create_org')),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
