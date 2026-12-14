// lib/core/features/dashboard/widgets/soc_widgets.dart
import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:sonathix_cyber_console/core/features/dashboard/soc_data.dart';
import 'package:sonathix_cyber_console/core/features/ops/models.dart';
import 'package:sonathix_cyber_console/core/features/ops/ops_providers.dart';
import 'package:sonathix_cyber_console/core/i18n/strings.dart';
import 'package:sonathix_cyber_console/core/theme/app_theme.dart';
import 'package:sonathix_cyber_console/core/widgets/common.dart';

/// Révélation en cascade à l'entrée.
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.index, required this.child});
  final int index;
  final Widget child;
  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> {
  bool _on = false;
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer(Duration(milliseconds: 60 * widget.index), () {
      if (mounted) setState(() => _on = true);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return AnimatedSlide(
      offset: _on || reduce ? Offset.zero : const Offset(0, .04),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: _on || reduce ? 1 : 0,
        duration: const Duration(milliseconds: 380),
        child: widget.child,
      ),
    );
  }
}

class SocPanel extends StatelessWidget {
  const SocPanel({
    super.key,
    required this.title,
    required this.child,
    this.action,
    this.index = 0,
    this.padding = const EdgeInsets.all(16),
  });
  final String title;
  final Widget child;
  final Widget? action;
  final int index;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final p = Soc.of(context);
    return Reveal(
      index: index,
      child: Card(
        child: Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(title,
                        style: TextStyle(
                            color: p.ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w700)),
                  ),
                  if (action != null) action!,
                ],
              ),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class SocKpiCard extends StatelessWidget {
  const SocKpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.delta,
    required this.series,
    required this.color,
    required this.icon,
    required this.index,
  });
  final String label;
  final int value;
  final double delta;
  final List<double> series;
  final Color color;
  final IconData icon;
  final int index;

  @override
  Widget build(BuildContext context) {
    final p = Soc.of(context);
    final up = delta >= 0;
    return Reveal(
      index: index,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: color.withAlpha(34),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: color.withAlpha(90)),
                    ),
                    child: Icon(icon, size: 16, color: color),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.muted, fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text('$value',
                  style: TextStyle(
                      color: p.ink,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      height: 1)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(up ? Icons.trending_up : Icons.trending_down,
                      size: 13, color: up ? p.green : p.red),
                  const SizedBox(width: 4),
                  Text(
                    '${up ? '+' : ''}${delta.toStringAsFixed(0)}% ${ref0(context)}',
                    style: TextStyle(
                        color: up ? p.green : p.red,
                        fontSize: 11,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 34,
                child: CustomPaint(
                  painter: _SparkPainter(series, color),
                  size: Size.infinite,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String ref0(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'fr' ? 'vs 24 h' : 'vs 24h';
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.data, this.color);
  final List<double> data;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    final maxV = data.reduce(max);
    final n = data.length;
    Offset pt(int i) => Offset(
          i / (n - 1) * size.width,
          size.height -
              (maxV == 0 ? 0.5 : data[i] / maxV) * (size.height - 4) -
              2,
        );
    final path = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < n; i++) {
      final a = pt(i - 1), b = pt(i);
      path.quadraticBezierTo(a.dx, a.dy, (a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
    }
    path.lineTo(pt(n - 1).dx, pt(n - 1).dy);

    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
        fill,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, size.height),
            [color.withAlpha(60), color.withAlpha(0)],
          ));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..color = color);
    canvas.drawCircle(pt(n - 1), 2.6, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SparkPainter old) =>
      old.color != color || old.data != data;
}

class SeverityDonut extends StatelessWidget {
  const SeverityDonut({super.key, required this.dist});
  final Map<String, int> dist;

  @override
  Widget build(BuildContext context) {
    final p = Soc.of(context);
    final total = dist.values.fold<int>(0, (a, b) => a + b);
    final keys = const ['critical', 'high', 'medium', 'low', 'info'];
    final colors = p.severityRamp;
    return Row(
      children: [
        SizedBox(
          width: 132,
          height: 132,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => CustomPaint(
              painter: _DonutPainter(
                  [for (final k in keys) dist[k] ?? 0], colors, v),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('$total',
                        style: TextStyle(
                            color: p.ink,
                            fontSize: 24,
                            fontWeight: FontWeight.w800)),
                    Text('Total',
                        style: TextStyle(color: p.muted, fontSize: 11)),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            children: [
              for (var i = 0; i < keys.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                              color: colors[i], shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_sevLabel(context, keys[i]),
                            style:
                                TextStyle(color: p.muted, fontSize: 12)),
                      ),
                      Text('${dist[keys[i]] ?? 0}',
                          style: TextStyle(
                              color: p.ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 40,
                        child: Text(
                          total == 0
                              ? '0%'
                              : '${((dist[keys[i]] ?? 0) / total * 100).round()}%',
                          textAlign: TextAlign.end,
                          style:
                              TextStyle(color: p.muted, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  String _sevLabel(BuildContext context, String k) {
    final fr = Localizations.localeOf(context).languageCode == 'fr';
    const m = {
      'critical': ['Critique', 'Critical'],
      'high': ['Haute', 'High'],
      'medium': ['Moyenne', 'Medium'],
      'low': ['Basse', 'Low'],
      'info': ['Info', 'Info'],
    };
    return m[k]![fr ? 0 : 1];
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.values, this.colors, this.t);
  final List<int> values;
  final List<Color> colors;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<int>(0, (a, b) => a + b);
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = size.shortestSide / 2 - 10;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..color = colors.last.withAlpha(30);
    canvas.drawCircle(center, radius, track);
    if (total == 0) return;
    var start = -pi / 2;
    const gap = 0.05;
    for (var i = 0; i < values.length; i++) {
      if (values[i] == 0) continue;
      final sweep = values[i] / total * 2 * pi * t;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start + gap / 2,
        max(sweep - gap, 0.001),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16
          ..strokeCap = StrokeCap.butt
          ..color = colors[i],
      );
      start += values[i] / total * 2 * pi * t;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.t != t || old.values != values;
}

class TopSourcesPanel extends StatelessWidget {
  const TopSourcesPanel({super.key, required this.items, required this.color});
  final List<(String, int)> items;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = Soc.of(context);
    final maxV = items.isEmpty ? 1 : items.map((e) => e.$2).reduce(max);
    return Column(
      children: [
        for (final e in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 96,
                  child: Text(e.$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.muted, fontSize: 12)),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: e.$2 / maxV),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => LinearProgressIndicator(
                        value: v,
                        minHeight: 7,
                        color: color,
                        backgroundColor: p.line.withAlpha(90),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 36,
                  child: Text('${e.$2}',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                          color: p.ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class AttackTypesPanel extends StatelessWidget {
  const AttackTypesPanel({super.key, required this.items});
  final List<(String, int)> items;

  @override
  Widget build(BuildContext context) {
    final p = Soc.of(context);
    final palette = [p.red, p.violet, p.amber, p.cyan, p.info];
    final total = items.fold<int>(0, (a, b) => a + b.$2);
    return Column(
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                        color: palette[i % palette.length],
                        shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(items[i].$1,
                      style: TextStyle(color: p.muted, fontSize: 12)),
                ),
                Text(
                  total == 0
                      ? '0%'
                      : '${(items[i].$2 / total * 100).round()}%',
                  style: TextStyle(
                      color: p.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class SystemStatusPanel extends StatelessWidget {
  const SystemStatusPanel({super.key, required this.rows});
  final List<StatusRow> rows;

  @override
  Widget build(BuildContext context) {
    final p = Soc.of(context);
    Color c(String s) => switch (s) {
          'ok' => p.green,
          'warn' => p.amber,
          _ => p.info,
        };
    String label(String s) => switch (s) {
          'ok' => 'Operational',
          'warn' => 'Degraded',
          _ => 'Disabled',
        };
    return Column(
      children: [
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: c(r.state),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: c(r.state).withAlpha(120), blurRadius: 6)
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(r.name,
                      style: TextStyle(color: p.ink, fontSize: 12.5)),
                ),
                if (r.latencyMs > 0)
                  Text('${r.latencyMs} ms',
                      style: TextStyle(color: p.muted, fontSize: 11)),
                const SizedBox(width: 10),
                Text(label(r.state),
                    style: TextStyle(
                        color: c(r.state),
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ],
            ),
          ),
      ],
    );
  }
}

class RecentAlertsTable extends ConsumerWidget {
  const RecentAlertsTable({super.key, required this.snapshot});
  final SocSnapshot snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = Soc.of(context);
    final q = ref.watch(socSearchProvider).toLowerCase();
    final sev = ref.watch(socSeverityFilterProvider);
    final rows = snapshot.alerts
        .where((a) =>
            (sev == null || a.severity == sev) &&
            (q.isEmpty ||
                a.title.toLowerCase().contains(q) ||
                (a.source ?? '').contains(q) ||
                (a.destination ?? '').contains(q)))
        .take(7)
        .toList();

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 680;
      TextStyle head = TextStyle(
          color: p.muted,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: .6);
      if (rows.isEmpty) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
              child: Text(ref.t('no_data'),
                  style: TextStyle(color: p.muted))),
        );
      }
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                SizedBox(width: 64, child: Text(ref.t('time').toUpperCase(), style: head)),
                Expanded(child: Text(ref.t('alert_name').toUpperCase(), style: head)),
                SizedBox(width: 84, child: Text(ref.t('severity').toUpperCase(), style: head)),
                if (wide) ...[
                  SizedBox(width: 116, child: Text(ref.t('source').toUpperCase(), style: head)),
                  SizedBox(width: 116, child: Text(ref.t('destination').toUpperCase(), style: head)),
                ],
                SizedBox(width: 96, child: Text(ref.t('status').toUpperCase(), style: head)),
              ],
            ),
          ),
          Divider(height: 1, color: p.line),
          for (final a in rows)
            InkWell(
              onTap: () => AlertDetailSheet.show(context, ref, a, snapshot),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
                child: Row(
                  children: [
                    SizedBox(
                      width: 64,
                      child: Text(_hms(a.createdAt),
                          style: TextStyle(
                              color: p.muted,
                              fontSize: 11.5,
                              fontFeatures: const [
                                ui.FontFeature.tabularFigures()
                              ])),
                    ),
                    Expanded(
                      child: Text(a.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.ink, fontSize: 12.5)),
                    ),
                    SizedBox(width: 84, child: SeverityChip(a.severity)),
                    if (wide) ...[
                      SizedBox(
                        width: 116,
                        child: Text(a.source ?? '—',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                TextStyle(color: p.muted, fontSize: 11.5)),
                      ),
                      SizedBox(
                        width: 116,
                        child: Text(a.destination ?? '—',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                TextStyle(color: p.muted, fontSize: 11.5)),
                      ),
                    ],
                    SizedBox(
                      width: 96,
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: a.isOpen ? p.low : p.green,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(ref.t(a.status),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: p.muted, fontSize: 11.5)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }

  String _hms(DateTime d) {
    final l = d.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(l.hour)}:${two(l.minute)}:${two(l.second)}';
  }
}

class RecentCasesPanel extends ConsumerWidget {
  const RecentCasesPanel({super.key, required this.incidents});
  final List<Incident> incidents;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = Soc.of(context);
    final open = incidents.where((i) => i.isOpen).take(4).toList();
    if (open.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
            child:
                Text(ref.t('no_data'), style: TextStyle(color: p.muted))),
      );
    }
    return Column(
      children: [
        for (final i in open)
          InkWell(
            onTap: () => context.go('/incidents'),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(i.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.ink, fontSize: 12.5)),
                  ),
                  const SizedBox(width: 8),
                  Text('#${i.id.split('-').last.toUpperCase()}',
                      style: TextStyle(color: p.muted, fontSize: 10.5)),
                  const SizedBox(width: 10),
                  SeverityChip(i.severity),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 52,
                    child: Text(_age(context, i.openedAt),
                        textAlign: TextAlign.end,
                        style: TextStyle(color: p.muted, fontSize: 11)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _age(BuildContext context, DateTime d) {
    final m = DateTime.now().difference(d).inMinutes;
    if (m < 60) return '${m}m';
    return '${m ~/ 60}h';
  }
}

/// Bandeau défilant de renseignement sur les menaces.
class ThreatTicker extends ConsumerStatefulWidget {
  const ThreatTicker({super.key, required this.items});
  final List<IntelItem> items;

  @override
  ConsumerState<ThreatTicker> createState() => _ThreatTickerState();
}

class _ThreatTickerState extends ConsumerState<ThreatTicker> {
  final _ctrl = ScrollController();
  Timer? _timer;
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 32), (_) {
      if (_paused || !_ctrl.hasClients) return;
      final max = _ctrl.position.maxScrollExtent;
      if (max <= 0) return;
      final next = _ctrl.offset + 0.7;
      _ctrl.jumpTo(next >= max / 2 ? next - max / 2 : next);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Soc.of(context);
    Widget item(IntelItem it) => InkWell(
          onTap: () => IntelSheet.show(context, widget.items),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                      color: severityColor(it.severity),
                      shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text(it.text,
                    style: TextStyle(color: p.ink, fontSize: 12)),
                const SizedBox(width: 10),
                Text('›', style: TextStyle(color: p.muted)),
              ],
            ),
          ),
        );

    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border(right: BorderSide(color: p.line)),
            ),
            child: Row(
              children: [
                Icon(Icons.radar, size: 14, color: p.magenta),
                const SizedBox(width: 6),
                Text(ref.t('threat_feed').toUpperCase(),
                    style: TextStyle(
                        color: p.ink,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .8)),
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: p.red.withAlpha(40),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text('${widget.items.length}',
                      style: TextStyle(
                          color: p.red,
                          fontSize: 10,
                          fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
          Expanded(
            child: MouseRegion(
              onEnter: (_) => _paused = true,
              onExit: (_) => _paused = false,
              child: GestureDetector(
                onPanDown: (_) => _paused = true,
                onPanCancel: () => _paused = false,
                child: SingleChildScrollView(
                  controller: _ctrl,
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  child: Row(
                    children: [
                      for (final it in widget.items) item(it),
                      for (final it in widget.items) item(it),
                    ],
                  ),
                ),
              ),
            ),
          ),
          TextButton(
            onPressed: () => IntelSheet.show(context, widget.items),
            child: Text(ref.t('view_all'),
                style: TextStyle(color: p.brand, fontSize: 11)),
          ),
        ],
      ),
    );
  }
}

class IntelSheet {
  static Future<void> show(BuildContext context, List<IntelItem> items) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final p = Soc.of(ctx);
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(ctx).height * .7),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.radar, color: p.magenta, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('Threat Intelligence Feed',
                            style: TextStyle(
                                color: p.ink,
                                fontSize: 16,
                                fontWeight: FontWeight.w800)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final it in items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SeverityChip(it.severity),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(it.text,
                                      style: TextStyle(
                                          color: p.ink, fontSize: 13)),
                                ),
                                const SizedBox(width: 10),
                                Text(fmtDate(it.at),
                                    style: TextStyle(
                                        color: p.muted, fontSize: 11)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Tiroir de détail d'alerte : actions réelles, optimistes, avec undo.
class AlertDetailSheet {
  static Future<void> show(BuildContext context, WidgetRef ref, Alert a,
      SocSnapshot snap) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final p = Soc.of(ctx);
        final demo = snap.isDemo;
        Future<void> act(String status) async {
          final ok = await confirmDialog(ctx, ref, ref.t('confirm_status'));
          if (!ok || !ctx.mounted) return;
          final old = a;
          if (demo) {
            ref.read(demoAlertsProvider.notifier).update(a.copyWith(status: status));
          } else {
            await guarded(ctx, () async {
              await ref.read(alertsProvider.notifier).setStatus(a, status);
            });
          }
          if (!ctx.mounted) return;
          Navigator.pop(ctx);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              content: Text(ref.t('alert_updated')),
              action: SnackBarAction(
                label: ref.t('undo'),
                onPressed: () {
                  if (demo) {
                    ref.read(demoAlertsProvider.notifier).update(old);
                  } else {
                    ref.read(alertsProvider.notifier).setStatus(old, old.status);
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(ref.t('restored'))));
                },
              ),
            ));
        }

        Future<void> assign() async {
          if (demo) {
            ref
                .read(demoAlertsProvider.notifier)
                .update(a.copyWith(assignedTo: 'demo-user'));
          } else {
            await guarded(ctx, () async {
              await ref.read(alertsProvider.notifier).assignToMe(a);
            });
          }
          if (ctx.mounted) Navigator.pop(ctx);
        }

        Future<void> incident() async {
          final ok = await confirmDialog(ctx, ref, ref.t('confirm_incident'));
          if (!ok || !ctx.mounted) return;
          if (demo) {
            final inc = Incident(
              id: 'demo-i-${DateTime.now().millisecondsSinceEpoch}',
              orgId: a.orgId,
              title: a.title,
              severity: a.severity,
              status: 'open',
              openedAt: DateTime.now(),
              assignedTo: 'demo-user',
            );
            ref.read(demoIncidentsProvider.notifier).add(inc);
            ref.read(demoAlertsProvider.notifier).update(
                a.copyWith(incidentId: inc.id, status: 'in_progress'));
          } else {
            await guarded(ctx, () async {
              await ref.read(alertsProvider.notifier).createIncident(a);
            });
          }
          if (!ctx.mounted) return;
          Navigator.pop(ctx);
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(ref.t('incident_created'))));
        }

        Widget meta(String k, String v) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  SizedBox(
                      width: 110,
                      child: Text(k,
                          style: TextStyle(color: p.muted, fontSize: 12))),
                  Expanded(
                    child: Text(v,
                        style: TextStyle(
                            color: p.ink,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            );

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: 20 + MediaQuery.viewInsetsOf(ctx).bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SeverityChip(a.severity),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(a.title,
                          style: TextStyle(
                              color: p.ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w800)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                meta('ID', a.id),
                meta(ref.t('source'), a.source ?? '—'),
                meta(ref.t('destination'), a.destination ?? '—'),
                meta(ref.t('created'), fmtDate(a.createdAt)),
                meta(ref.t('status'), ref.t(a.status)),
                meta(ref.t('assigned'),
                    a.assignedTo == null ? '—' : ref.t('you')),
                if (a.incidentId != null)
                  meta(ref.t('incidents'), a.incidentId!),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (a.assignedTo == null)
                      FilledButton.tonalIcon(
                        onPressed: assign,
                        icon: const Icon(Icons.person_add_alt, size: 16),
                        label: Text(ref.t('assign_me')),
                      ),
                    if (a.incidentId == null)
                      FilledButton.icon(
                        onPressed: incident,
                        icon: const Icon(Icons.local_fire_department, size: 16),
                        label: Text(ref.t('create_incident')),
                      ),
                    if (a.isOpen) ...[
                      FilledButton.tonalIcon(
                        onPressed: () => act('resolved'),
                        icon: const Icon(Icons.check_circle_outline, size: 16),
                        label: Text(ref.t('resolved')),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => act('false_positive'),
                        icon: const Icon(Icons.block, size: 16),
                        label: Text(ref.t('false_positive')),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
