// lib/core/features/shell/app_shell.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:sonathix_cyber_console/core/features/ops/ops_providers.dart';
import 'package:sonathix_cyber_console/core/features/org/org_providers.dart';
import 'package:sonathix_cyber_console/core/i18n/strings.dart';
import 'package:sonathix_cyber_console/core/supabase/supabase_providers.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child});
  final Widget child;

  static const _routes = ['/dashboard', '/alerts', '/incidents', '/devices'];
  static const _icons = [
    Icons.space_dashboard_outlined,
    Icons.notifications_active_outlined,
    Icons.local_fire_department_outlined,
    Icons.devices_outlined,
  ];
  static const _labels = ['dashboard', 'alerts', 'incidents', 'devices'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = GoRouterState.of(context).matchedLocation;
    var idx = _routes.indexWhere(loc.startsWith);
    if (idx < 0) idx = 0;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final membership = ref.watch(currentMembershipProvider);
    final orgs = ref.watch(membershipsProvider).valueOrNull ?? const [];

    final body = membership.when(
      data: (m) => m == null ? const _NoOrganizationView() : child,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => Center(
        child: FilledButton(
          onPressed: () => ref.invalidate(membershipsProvider),
          child: Text(ref.t('retry')),
        ),
      ),
    );

    final destinations = [
      for (var i = 0; i < _routes.length; i++)
        (icon: _icons[i], label: ref.t(_labels[i])),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(membership.valueOrNull?.orgName.isNotEmpty == true
            ? membership.valueOrNull!.orgName
            : ref.t('app_title')),
        actions: [
          if (orgs.length > 1)
            PopupMenuButton<String>(
              icon: const Icon(Icons.swap_horiz),
              onSelected: (id) {
                ref.read(selectedOrgIdProvider.notifier).select(id);
                ref.invalidate(incidentsProvider);
                ref.invalidate(devicesProvider);
              },
              itemBuilder: (_) => [
                for (final o in orgs)
                  PopupMenuItem(value: o.orgId, child: Text(o.orgName)),
              ],
            ),
          TextButton(
            onPressed: () => ref.read(langProvider.notifier).toggle(),
            child: Text(ref.watch(langProvider) == AppLang.fr ? 'EN' : 'FR'),
          ),
          IconButton(
            tooltip: ref.t('sign_out'),
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(supabaseProvider).auth.signOut(),
          ),
        ],
      ),
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  extended: MediaQuery.sizeOf(context).width >= 1200,
                  selectedIndex: idx,
                  onDestinationSelected: (i) => context.go(_routes[i]),
                  destinations: [
                    for (final d in destinations)
                      // NavigationRailDestination.label : Widget -> Text(...) OK.
                      NavigationRailDestination(
                          icon: Icon(d.icon), label: Text(d.label)),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            )
          : body,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: idx,
              onDestinationSelected: (i) => context.go(_routes[i]),
              destinations: [
                for (final d in destinations)
                  // FIX : NavigationDestination.label attend un String,
                  // pas un Widget Text (erreur app_shell.dart:104).
                  NavigationDestination(icon: Icon(d.icon), label: d.label),
              ],
            ),
    );
  }
}

class _NoOrganizationView extends ConsumerStatefulWidget {
  const _NoOrganizationView();

  @override
  ConsumerState<_NoOrganizationView> createState() =>
      _NoOrganizationViewState();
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
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(opsRepositoryProvider)
          .createOrganization(_name.text.trim(), _slug.text.trim());
      ref.invalidate(membershipsProvider);
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Form(
          key: _form,
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              Text(ref.t('no_org_title'),
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(ref.t('no_org_help')),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                decoration: InputDecoration(
                    labelText: ref.t('org_name'),
                    border: const OutlineInputBorder()),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? ref.t('required') : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _slug,
                decoration: InputDecoration(
                    labelText: ref.t('org_slug'),
                    border: const OutlineInputBorder()),
                validator: (v) => RegExp(r'^[a-z0-9-]{3,50}$')
                        .hasMatch((v ?? '').trim())
                    ? null
                    : ref.t('slug_invalid'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _create,
                child: _busy
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(ref.t('create_org')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
