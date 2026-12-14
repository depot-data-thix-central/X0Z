// lib/core/features/alerts/alerts_page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sonathix_cyber_console/core/features/dashboard/widgets/soc_widgets.dart';
import 'package:sonathix_cyber_console/core/features/ops/models.dart';
import 'package:sonathix_cyber_console/core/features/ops/ops_providers.dart';
import 'package:sonathix_cyber_console/core/features/org/org_providers.dart';
import 'package:sonathix_cyber_console/core/i18n/strings.dart';
import 'package:sonathix_cyber_console/core/theme/app_theme.dart';
import 'package:sonathix_cyber_console/core/widgets/common.dart';

class AlertsPage extends ConsumerStatefulWidget {
  const AlertsPage({super.key});
  @override
  ConsumerState<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends ConsumerState<AlertsPage> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _patch(AlertQuery Function(AlertQuery) f) =>
      ref.read(alertQueryProvider.notifier).patch((q) => f(q).copyWith(page: 0));

  Future<void> _bulkStatus(String status) async {
    final sel = ref.read(selectionProvider);
    if (sel.isEmpty) return;
    final ok = await confirmDialog(context, ref, ref.t('confirm_bulk'));
    if (!ok || !mounted) return;
    final page = ref.read(alertsPageProvider).valueOrNull;
    final old = <String, String>{
      for (final a in page?.items ?? const <Alert>[])
        if (sel.contains(a.id)) a.id: a.status,
    };
    final repo = ref.read(opsRepositoryProvider);
    await guarded(context, () => repo.bulkAlertStatus(sel.toList(), status));
    if (!mounted) return;
    ref.read(selectionProvider.notifier).state = <String>{};
    ref.read(alertsPageProvider.notifier).reload();
    ref.invalidate(recentAlertsProvider);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('${sel.length} ${ref.t('alert_updated')}'),
        action: SnackBarAction(
          label: ref.t('undo'),
          onPressed: () async {
            final groups = <String, List<String>>{};
            old.forEach((id, st) => groups.putIfAbsent(st, () => []).add(id));
            for (final e in groups.entries) {
              if (!mounted) return;
              await guarded(context, () => repo.bulkAlertStatus(e.value, e.key));
            }
            if (!mounted) return;
            ref.read(alertsPageProvider.notifier).reload();
          },
        ),
      ));
  }

  Future<void> _bulkAssign() async {
    final sel = ref.read(selectionProvider);
    if (sel.isEmpty) return;
    await guarded(context,
        () => ref.read(opsRepositoryProvider).bulkAssignToMe(sel.toList()));
    if (!mounted) return;
    ref.read(selectionProvider.notifier).state = <String>{};
    ref.read(alertsPageProvider.notifier).reload();
  }

  Future<void> _export() async {
    final m = ref.read(currentMembershipProvider).valueOrNull;
    if (m == null) return;
    final q = ref.read(alertQueryProvider);
    final res = await ref.read(opsRepositoryProvider).fetchAlertsPage(
        m.orgId, AlertQuery(
            severity: q.severity, status: q.status, search: q.search,
            page: 0, pageSize: 1000, desc: q.desc));
    final buf = StringBuffer('id,created_at,title,severity,status,source,destination\n');
    for (final a in res.items) {
      String esc(String? v) => '"${(v ?? '').replaceAll('"', '""')}"';
      buf.writeln('${a.id},${a.createdAt.toIso8601String()},${esc(a.title)},'
          '${a.severity},${a.status},${esc(a.source)},${esc(a.destination)}');
    }
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (!mounted) return;
    await guarded(context, () => ref.read(opsRepositoryProvider)
        .recordExport('alerts', 'csv', res.items.length));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${ref.t('export_done')} (${res.items.length})')));
  }

  Future<void> _saveView() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ref.t('save_view')),
        content: TextField(controller: ctrl, autofocus: true,
            decoration: InputDecoration(labelText: ref.t('view_name'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx),
              child: Text(ref.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
              child: Text(ref.t('confirm'))),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.isEmpty || !mounted) return;
    await guarded(context, () => ref.read(opsRepositoryProvider)
        .saveView(name, 'alerts', ref.read(alertQueryProvider).toJson()));
    if (!mounted) return;
    ref.invalidate(savedViewsProvider('alerts'));
  }

  @override
  Widget build(BuildContext context) {
    final p = Soc.of(context);
    final q = ref.watch(alertQueryProvider);
    final async = ref.watch(alertsPageProvider);
    final sel = ref.watch(selectionProvider);
    final canOp = ref.watch(currentMembershipProvider).valueOrNull?.canOperate ?? false;
    final views = ref.watch(savedViewsProvider('alerts')).valueOrNull ?? const <SavedView>[];

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => _patch((x) => x.copyWith(search: v.trim())),
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search, color: p.muted, size: 18),
                hintText: ref.t('search_alerts'), isDense: true),
            )),
            const SizedBox(width: 8),
            IconButton(
              tooltip: q.desc ? ref.t('sort_newest') : ref.t('sort_oldest'),
              icon: Icon(q.desc ? Icons.arrow_downward : Icons.arrow_upward,
                  color: p.muted),
              onPressed: () => _patch((x) => x.copyWith(desc: !x.desc)),
            ),
            PopupMenuButton<String>(
              tooltip: ref.t('saved_views'),
              icon: Icon(Icons.bookmarks_outlined, color: p.muted),
              onSelected: (id) async {
                if (id == '__save__') { await _saveView(); return; }
                final v = views.firstWhere((x) => x.id == id);
                ref.read(alertQueryProvider.notifier).set(
                    AlertQuery.fromJson(v.filters).copyWith(page: 0));
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: '__save__',
                    child: Text('＋ ${ref.t('save_view')}')),
                const PopupMenuDivider(),
                for (final v in views)
                  PopupMenuItem(value: v.id, child: Text(v.name)),
              ],
            ),
            IconButton(
              tooltip: ref.t('export_csv'),
              icon: Icon(Icons.download_outlined, color: p.muted),
              onPressed: _export,
            ),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final sev in const [null, 'critical', 'high', 'medium', 'low'])
              ChoiceChip(
                label: Text(sev == null ? ref.t('all') : ref.t(sev)),
                selected: q.severity == sev,
                onSelected: (_) => _patch((x) =>
                    sev == null ? x.copyWith(clearSeverity: true)
                                : x.copyWith(severity: sev)),
              ),
            const SizedBox(width: 8),
            for (final st in const [null, 'new', 'triaged', 'in_progress', 'resolved', 'false_positive'])
              ChoiceChip(
                label: Text(st == null ? ref.t('status_all') : ref.t(st)),
                selected: q.status == st,
                onSelected: (_) => _patch((x) =>
                    st == null ? x.copyWith(clearStatus: true)
                               : x.copyWith(status: st)),
              ),
          ]),
          if (sel.isNotEmpty && canOp) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: p.brand.withAlpha(26),
                border: Border.all(color: p.brand.withAlpha(90)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(children: [
                Text('${sel.length} ${ref.t('bulk_selected')}',
                    style: TextStyle(color: p.ink, fontSize: 12,
                        fontWeight: FontWeight.w700)),
                const Spacer(),
                TextButton(onPressed: _bulkAssign, child: Text(ref.t('assign_me'))),
                TextButton(onPressed: () => _bulkStatus('resolved'),
                    child: Text(ref.t('resolved'))),
                TextButton(onPressed: () => _bulkStatus('false_positive'),
                    child: Text(ref.t('false_positive'))),
                IconButton(
                  icon: Icon(Icons.close, size: 16, color: p.muted),
                  onPressed: () =>
                      ref.read(selectionProvider.notifier).state = <String>{},
                ),
              ]),
            ),
          ],
        ]),
      ),
      Expanded(
        child: AsyncBody<AlertsPageResult>(
          value: async,
          onRetry: () => ref.invalidate(alertsPageProvider),
          builder: (res) {
            if (res.items.isEmpty) {
              return Center(child: Text(ref.t('no_data'),
                  style: TextStyle(color: p.muted)));
            }
            final pages = (res.total / q.pageSize).ceil().clamp(1, 1 << 31);
            return Column(children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: res.items.length,
                  itemBuilder: (_, i) {
                    final a = res.items[i];
                    final selected = sel.contains(a.id);
                    return Card(
                      color: selected ? p.brand.withAlpha(20) : null,
                      child: ListTile(
                        leading: canOp
                            ? Checkbox(
                                value: selected,
                                onChanged: (v) {
                                  final next = {...sel};
                                  if (v == true) {
                                    next.add(a.id);
                                  } else {
                                    next.remove(a.id);
                                  }
                                  ref.read(selectionProvider.notifier).state = next;
                                },
                              )
                            : SeverityChip(a.severity),
                        title: Text(a.title, maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        subtitle: Text(
                            '${fmtDate(a.createdAt)} · ${a.source ?? '—'} → '
                            '${a.destination ?? '—'} · ${ref.t(a.status)}',
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: SeverityChip(a.severity),
                        onTap: () => AlertDetailSheet.show(context, ref, a),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Row(children: [
                  Text('${res.total} ${ref.t('alerts').toLowerCase()} · '
                      '${ref.t('page_of')} ${q.page + 1}/$pages',
                      style: TextStyle(color: p.muted, fontSize: 12)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: q.page > 0
                        ? () => ref.read(alertQueryProvider.notifier)
                            .patch((x) => x.copyWith(page: x.page - 1))
                        : null,
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: q.page + 1 < pages
                        ? () => ref.read(alertQueryProvider.notifier)
                            .patch((x) => x.copyWith(page: x.page + 1))
                        : null,
                  ),
                ]),
              ),
            ]);
          },
        ),
      ),
    ]);
  }
}
