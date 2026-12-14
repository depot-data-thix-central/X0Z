// lib/core/features/dashboard/widgets/attack_map.dart
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:sonathix_cyber_console/core/features/dashboard/soc_data.dart';
import 'package:sonathix_cyber_console/core/features/ops/models.dart';
import 'package:sonathix_cyber_console/core/theme/app_theme.dart';
import 'package:sonathix_cyber_console/core/widgets/common.dart';

/// Continents simplifiés (lon/lat) — silhouette equirectangulaire.
const _land = <List<(double, double)>>[
  // Amérique du Nord
  [(-168, 66), (-140, 70), (-120, 72), (-95, 72), (-80, 70), (-60, 60),
   (-55, 50), (-65, 45), (-75, 40), (-80, 32), (-82, 26), (-90, 29),
   (-97, 26), (-105, 20), (-97, 16), (-85, 12), (-80, 8), (-95, 16),
   (-110, 24), (-117, 33), (-125, 40), (-125, 48), (-135, 58), (-152, 60), (-165, 60)],
  // Groenland
  [(-58, 76), (-30, 83), (-20, 80), (-25, 70), (-42, 60), (-52, 64), (-55, 70)],
  // Amérique du Sud
  [(-80, 8), (-70, 10), (-60, 5), (-50, 0), (-40, -5), (-35, -10),
   (-40, -20), (-48, -28), (-55, -35), (-62, -42), (-68, -52), (-72, -50),
   (-72, -40), (-70, -30), (-70, -18), (-78, -8), (-80, -2)],
  // Europe
  [(-10, 36), (-8, 44), (-2, 48), (-5, 50), (0, 52), (5, 58), (10, 60),
   (18, 60), (25, 60), (30, 60), (35, 55), (40, 50), (35, 45), (28, 42),
   (22, 40), (15, 40), (10, 38), (0, 38), (-6, 36)],
  // Afrique
  [(-17, 15), (-10, 25), (-6, 35), (10, 37), (20, 32), (32, 31), (43, 12),
   (51, 10), (45, -5), (40, -15), (35, -25), (28, -34), (20, -35),
   (15, -28), (12, -18), (8, -5), (-5, 5), (-12, 8)],
  // Asie
  [(30, 60), (40, 68), (60, 72), (90, 76), (120, 74), (150, 70), (170, 66),
   (160, 60), (150, 55), (140, 48), (130, 42), (122, 38), (120, 30),
   (110, 20), (105, 10), (100, 5), (98, 10), (92, 15), (88, 22), (80, 15),
   (77, 8), (72, 20), (66, 25), (58, 25), (52, 28), (48, 30), (40, 40), (35, 55)],
  // Australie
  [(115, -22), (122, -18), (130, -12), (137, -12), (142, -11), (146, -15),
   (150, -22), (153, -28), (150, -35), (144, -38), (138, -35), (132, -32),
   (124, -33), (116, -30), (113, -26)],
  // Îles
  [(-5, 50), (-2, 53), (-4, 58), (-8, 57), (-6, 52)],
  [(130, 32), (134, 34), (138, 36), (141, 40), (142, 44), (139, 42), (135, 35), (131, 31)],
  [(44, -16), (48, -14), (50, -18), (47, -24), (44, -22)],
  [(167, -45), (172, -41), (174, -37), (176, -38), (172, -44), (168, -47)],
  [(95, 5), (100, 2), (105, -3), (110, -7), (115, -8), (120, -9), (125, -8), (130, -4), (135, -3), (140, -5), (141, -8), (132, -8), (120, -10), (110, -8), (102, -4), (97, 2)],
];

class _Arc {
  const _Arc(this.from, this.to, this.color, this.phase);
  final GeoNode from, to;
  final Color color;
  final double phase;
}

class AttackMap extends StatefulWidget {
  const AttackMap({super.key, required this.alerts, required this.subtitle});
  final List<Alert> alerts;
  final String subtitle;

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

  List<_Arc> _arcs(SocColors p) {
    final out = <_Arc>[];
    for (final a in widget.alerts.take(14)) {
      final h = a.id.hashCode.abs();
      final i = h % kGeoNodes.length;
      var j = (h >> 4) % kGeoNodes.length;
      if (j == i) j = (j + 3) % kGeoNodes.length;
      out.add(_Arc(kGeoNodes[i], kGeoNodes[j], severityColor(a.severity),
          (h % 100) / 100));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final p = Soc.of(context);
    final reduce = MediaQuery.of(context).disableAnimations;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.public, size: 16, color: p.brand),
            const SizedBox(width: 8),
            Expanded(
              child: Text(widget.subtitle,
                  style: TextStyle(color: p.muted, fontSize: 12)),
            ),
            _LiveDot(color: p.green),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    p.surface,
                    Color.alphaBlend(p.brand.withAlpha(14), p.surface),
                  ],
                ),
                border: Border.all(color: p.line),
                borderRadius: BorderRadius.circular(12),
              ),
              child: reduce
                  ? CustomPaint(
                      painter: _MapPainter(0.35, _arcs(p), p),
                      size: Size.infinite,
                    )
                  : AnimatedBuilder(
                      animation: _c,
                      builder: (_, __) => CustomPaint(
                        painter: _MapPainter(_c.value, _arcs(p), p),
                        size: Size.infinite,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot({required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: color.withAlpha(140), blurRadius: 6)],
          ),
        ),
        const SizedBox(width: 5),
        Text('LIVE',
            style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1)),
      ],
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.t, this.arcs, this.p);
  final double t;
  final List<_Arc> arcs;
  final SocColors p;

  Offset _proj(double lon, double lat, Size s) =>
      Offset((lon + 180) / 360 * s.width, (85 - lat) / 145 * s.height);

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = p.line.withAlpha(80)
      ..strokeWidth = 0.6;
    for (var lon = -180.0; lon <= 180; lon += 30) {
      final a = _proj(lon, 85, size), b = _proj(lon, -60, size);
      canvas.drawLine(a, b, grid);
    }
    for (var lat = -60.0; lat <= 80; lat += 30) {
      final a = _proj(-180, lat, size), b = _proj(180, lat, size);
      canvas.drawLine(a, b, grid);
    }

    final fill = Paint()..color = p.brand.withAlpha(16);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = p.line.withAlpha(160)
      ..strokeWidth = 1;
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
      final a = _proj(arc.from.lon, arc.from.lat, size);
      final b = _proj(arc.to.lon, arc.to.lat, size);
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      final lift = (a - b).distance * 0.22;
      final c = Offset(mid.dx, mid.dy - lift);

      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(c.dx, c.dy, b.dx, b.dy);
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = arc.color.withAlpha(56)
            ..strokeWidth = 1.2);

      final head = (t + arc.phase) % 1.0;
      for (var k = 0; k < 10; k++) {
        final tk = head - k * 0.014;
        if (tk < 0) continue;
        final u = 1 - tk;
        final pos = Offset(
          u * u * a.dx + 2 * u * tk * c.dx + tk * tk * b.dx,
          u * u * a.dy + 2 * u * tk * c.dy + tk * tk * b.dy,
        );
        canvas.drawCircle(
            pos,
            k == 0 ? 3 : 2,
            Paint()
              ..color = arc.color.withAlpha((230 * (1 - k / 10)).round()));
      }

      final ripple = (t * 2 + arc.phase) % 1.0;
      canvas.drawCircle(
          a,
          4 + ripple * 12,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = arc.color.withAlpha((120 * (1 - ripple)).round())
            ..strokeWidth = 1.2);
    }

    final glow = Paint()
      ..color = p.cyan.withAlpha(120)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    final dot = Paint()..color = p.cyan;
    for (final n in kGeoNodes) {
      final o = _proj(n.lon, n.lat, size);
      canvas.drawCircle(o, 4, glow);
      canvas.drawCircle(o, 2.4, dot);
      final tp = TextPainter(
        text: TextSpan(
          text: n.code,
          style: TextStyle(
              color: p.muted, fontSize: 9, fontWeight: FontWeight.w700),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, o + const Offset(6, -5));
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) => old.t != t || old.p != p;
}
