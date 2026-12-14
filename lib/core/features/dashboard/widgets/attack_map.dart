// lib/core/features/dashboard/widgets/attack_map.dart
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sonathix_cyber_console/core/features/dashboard/soc_data.dart';
import 'package:sonathix_cyber_console/core/features/ops/models.dart';
import 'package:sonathix_cyber_console/core/i18n/strings.dart';
import 'package:sonathix_cyber_console/core/theme/app_theme.dart';
import 'package:sonathix_cyber_console/core/widgets/common.dart';

const _land = <List<(double, double)>>[
  [(-168, 66), (-140, 70), (-120, 72), (-95, 72), (-80, 70), (-60, 60),
   (-55, 50), (-65, 45), (-75, 40), (-80, 32), (-82, 26), (-90, 29),
   (-97, 26), (-105, 20), (-97, 16), (-85, 12), (-80, 8), (-95, 16),
   (-110, 24), (-117, 33), (-125, 40), (-125, 48), (-135, 58), (-152, 60), (-165, 60)],
  [(-58, 76), (-30, 83), (-20, 80), (-25, 70), (-42, 60), (-52, 64), (-55, 70)],
  [(-80, 8), (-70, 10), (-60, 5), (-50, 0), (-40, -5), (-35, -10),
   (-40, -20), (-48, -28), (-55, -35), (-62, -42), (-68, -52), (-72, -50),
   (-72, -40), (-70, -30), (-70, -18), (-78, -8), (-80, -2)],
  [(-10, 36), (-8, 44), (-2, 48), (-5, 50), (0, 52), (5, 58), (10, 60),
   (18, 60), (25, 60), (30, 60), (35, 55), (40, 50), (35, 45), (28, 42),
   (22, 40), (15, 40), (10, 38), (0, 38), (-6, 36)],
  [(-17, 15), (-10, 25), (-6, 35), (10, 37), (20, 32), (32, 31), (43, 12),
   (51, 10), (45, -5), (40, -15), (35, -25), (28, -34), (20, -35),
   (15, -28), (12, -18), (8, -5), (-5, 5), (-12, 8)],
  [(30, 60), (40, 68), (60, 72), (90, 76), (120, 74), (150, 70), (170, 66),
   (160, 60), (150, 55), (140, 48), (130, 42), (122, 38), (120, 30),
   (110, 20), (105, 10), (100, 5), (98, 10), (92, 15), (88, 22), (80, 15),
   (77, 8), (72, 20), (66, 25), (58, 25), (52, 28), (48, 30), (40, 40), (35, 55)],
  [(115, -22), (122, -18), (130, -12), (137, -12), (142, -11), (146, -15),
   (150, -22), (153, -28), (150, -35), (144, -38), (138, -35), (132, -32),
   (124, -33), (116, -30), (113, -26)],
  [(-5, 50), (-2, 53), (-4, 58), (-8, 57), (-6, 52)],
  [(130, 32), (134, 34), (138, 36), (141, 40), (142, 44), (139, 42), (135, 35), (131, 31)],
  [(44, -16), (48, -14), (50, -18), (47, -24), (44, -22)],
  [(167, -45), (172, -41), (174, -37), (176, -38), (172, -44), (168, -47)],
  [(95, 5), (100, 2), (105, -3), (110, -7), (115, -8), (120, -9), (125, -8),
   (130, -4), (135, -3), (140, -5), (141, -8), (132, -8), (120, -10), (110, -8), (102, -4), (97, 2)],
];

class AttackMap extends StatefulWidget {
  const AttackMap({super.key, required this.alerts, required this.totalEvents});
  final List<Alert> alerts;
  final int totalEvents;

  @override
  State<AttackMap> createState() => _AttackMapState();
}

class _AttackMapState extends State<AttackMap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 8))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Soc.of(context);
    final points = geoPoints(widget.alerts);
    final arcs = buildGeoArcs(widget.alerts);
    final reduce = MediaQuery.of(context).disableAnimations;

    if (points.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: p.surface,
          border: Border.all(color: p.line),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.public_off, size: 36, color: p.muted),
                const SizedBox(height: 12),
                Text(ref.t('no_geo'),
                    style: TextStyle(
                        color: p.ink, fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  '${ref.t('no_geo_help')}\n${widget.totalEvents} ${ref.t('events_without_geo')}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [p.surface, Color.alphaBlend(p.brand.withAlpha(14), p.surface)],
          ),
          border: Border.all(color: p.line),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: reduce
                  ? CustomPaint(painter: _MapPainter(0.35, points, arcs, p))
                  : AnimatedBuilder(
                      animation: _c,
                      builder: (_, __) => CustomPaint(
                          painter: _MapPainter(_c.value, points, arcs, p)),
                    ),
            ),
            Positioned(
              right: 10, top: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: p.panel.withAlpha(200),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: p.line),
                ),
                child: Text('${points.length} sources · ${arcs.length} corrélations',
                    style: TextStyle(color: p.muted, fontSize: 10)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.t, this.points, this.arcs, this.p);
  final double t;
  final List<Alert> points;
  final List<GeoArc> arcs;
  final SocColors p;

  Offset _proj(double lon, double lat, Size s) =>
      Offset((lon + 180) / 360 * s.width, (85 - lat) / 145 * s.height);

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = p.line.withAlpha(80)..strokeWidth = 0.6;
    for (var lon = -180.0; lon <= 180; lon += 30) {
      canvas.drawLine(_proj(lon, 85, size), _proj(lon, -60, size), grid);
    }
    for (var lat = -60.0; lat <= 80; lat += 30) {
      canvas.drawLine(_proj(-180, lat, size), _proj(180, lat, size), grid);
    }

    final fill = Paint()..color = p.brand.withAlpha(16);
    final stroke = Paint()
      ..style = PaintingStyle.stroke..color = p.line.withAlpha(160)..strokeWidth = 1;
    for (final poly in _land) {
      final path = Path();
      for (var i = 0; i < poly.length; i++) {
        final o = _proj(poly[i].$1, poly[i].$2, size);
        i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
      }
      path.close();
      canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
    }

    for (final arc in arcs) {
      final a = _proj(arc.lon1, arc.lat1, size);
      final b = _proj(arc.lon2, arc.lat2, size);
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      final c = Offset(mid.dx, mid.dy - arcLift((a - b).distance));
      final color = severityColor(arc.severity);
      canvas.drawPath(
        Path()..moveTo(a.dx, a.dy)..quadraticBezierTo(c.dx, c.dy, b.dx, b.dy),
        Paint()..style = PaintingStyle.stroke..color = color.withAlpha(56)..strokeWidth = 1.2,
      );
      final head = (t + arc.phase) % 1.0;
      for (var k = 0; k < 10; k++) {
        final tk = head - k * 0.014;
        if (tk < 0) continue;
        final u = 1 - tk;
        canvas.drawCircle(
          Offset(u * u * a.dx + 2 * u * tk * c.dx + tk * tk * b.dx,
                 u * u * a.dy + 2 * u * tk * c.dy + tk * tk * b.dy),
          k == 0 ? 3 : 2,
          Paint()..color = color.withAlpha((230 * (1 - k / 10)).round()),
        );
      }
      final ripple = (t * 2 + arc.phase) % 1.0;
      canvas.drawCircle(a, 4 + ripple * 12,
        Paint()..style = PaintingStyle.stroke
          ..color = color.withAlpha((120 * (1 - ripple)).round())..strokeWidth = 1.2);
    }

    for (final a in points) {
      final o = _proj(a.sourceLon!, a.sourceLat!, size);
      final color = severityColor(a.severity);
      canvas.drawCircle(o, 5,
        Paint()..color = color.withAlpha(110)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      canvas.drawCircle(o, 2.6, Paint()..color = color);
      final label = a.sourceCountry ?? a.source ?? '';
      if (label.isNotEmpty) {
        final tp = TextPainter(
          text: TextSpan(text: label,
            style: TextStyle(color: p.muted, fontSize: 9, fontWeight: FontWeight.w700)),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: 90);
        tp.paint(canvas, o + const Offset(7, -5));
      }
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.t != t || old.points != points || old.arcs != arcs || old.p != p;
}
