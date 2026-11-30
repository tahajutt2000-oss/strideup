import 'dart:math';

import 'package:flutter/material.dart';

import 'theme.dart';

/// Rounded dark card with optional tap ripple.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  final Gradient? gradient;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22);
    return Container(
      decoration: BoxDecoration(
        color: gradient == null ? (color ?? C.surface) : null,
        gradient: gradient,
        borderRadius: radius,
        border: Border.all(color: C.line),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionHeader(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class Pill extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color color;
  const Pill({super.key, required this.text, this.icon, this.color = C.muted});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Label + big value + unit.
class StatBlock extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final CrossAxisAlignment align;
  const StatBlock({
    super.key,
    required this.label,
    required this.value,
    this.unit = '',
    this.align = CrossAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: align,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: C.muted,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(unit, style: const TextStyle(color: C.muted, fontSize: 13)),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── Painters ─────────────────────────

class RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double stroke;
  RingPainter({required this.progress, this.color = C.accent, this.stroke = 12});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (min(size.width, size.height) - stroke) / 2;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = C.surface2;
    canvas.drawCircle(center, radius, track);

    final sweep = 2 * pi * progress.clamp(0.0, 1.0).toDouble();
    if (sweep > 0) {
      final arc = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -pi / 2,
        sweep,
        false,
        arc,
      );
    }
  }

  @override
  bool shouldRepaint(covariant RingPainter old) =>
      old.progress != progress || old.color != color || old.stroke != stroke;
}

class Ring extends StatelessWidget {
  final double size;
  final double progress;
  final double stroke;
  final Color color;
  final Widget child;
  const Ring({
    super.key,
    required this.size,
    required this.progress,
    required this.child,
    this.stroke = 12,
    this.color = C.accent,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: RingPainter(progress: progress, stroke: stroke, color: color),
        child: Center(child: child),
      ),
    );
  }
}

class BarChartPainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;
  final int highlight;
  BarChartPainter({
    required this.values,
    required this.labels,
    required this.highlight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    var maxV = 1.0;
    for (final v in values) {
      if (v > maxV) maxV = v;
    }
    const labelH = 20.0;
    final chartH = size.height - labelH;
    final slot = size.width / values.length;
    final barW = slot * 0.5;

    // baseline
    canvas.drawLine(
      Offset(0, chartH),
      Offset(size.width, chartH),
      Paint()
        ..color = C.line
        ..strokeWidth = 1,
    );

    for (var i = 0; i < values.length; i++) {
      final x = slot * i + (slot - barW) / 2;
      final h = max(4.0, values[i] / maxV * (chartH - 8));
      final isHi = i == highlight;
      final rect = RRect.fromLTRBR(
        x,
        chartH - h,
        x + barW,
        chartH,
        const Radius.circular(7),
      );
      canvas.drawRRect(
        rect,
        Paint()..color = isHi ? C.accent : const Color(0xFF353A47),
      );

      if (i < labels.length) {
        final tp = TextPainter(
          text: TextSpan(
            text: labels[i],
            style: TextStyle(
              color: isHi ? Colors.white : C.muted,
              fontSize: 11,
              fontWeight: isHi ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(slot * i + (slot - tp.width) / 2, chartH + 5));
      }
    }
  }

  @override
  bool shouldRepaint(covariant BarChartPainter old) => true;
}

class BarChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  final double height;
  const BarChart({
    super.key,
    required this.values,
    required this.labels,
    this.height = 140,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: BarChartPainter(
          values: values,
          labels: labels,
          highlight: values.length - 1,
        ),
      ),
    );
  }
}

/// Draws a GPS route ([lat, lng] pairs) scaled to fit the available space.
class RoutePainter extends CustomPainter {
  final List<List<double>> pts;
  RoutePainter(this.pts);

  @override
  void paint(Canvas canvas, Size size) {
    // subtle grid
    final grid = Paint()
      ..color = C.line.withOpacity(0.55)
      ..strokeWidth = 1;
    for (var i = 1; i < 4; i++) {
      final dx = size.width / 4 * i;
      final dy = size.height / 4 * i;
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), grid);
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), grid);
    }
    if (pts.length < 2) return;

    var minLat = pts[0][0], maxLat = pts[0][0];
    var minLng = pts[0][1], maxLng = pts[0][1];
    for (final p in pts) {
      minLat = min(minLat, p[0]);
      maxLat = max(maxLat, p[0]);
      minLng = min(minLng, p[1]);
      maxLng = max(maxLng, p[1]);
    }
    final cosLat = cos(((minLat + maxLat) / 2) * pi / 180);
    final latSpan = max(maxLat - minLat, 1e-6);
    final lngSpan = max((maxLng - minLng) * cosLat, 1e-6);

    const pad = 28.0;
    final w = max(size.width - pad * 2, 1.0);
    final h = max(size.height - pad * 2, 1.0);
    final scale = min(w / lngSpan, h / latSpan);
    final offX = pad + (w - lngSpan * scale) / 2;
    final offY = pad + (h - latSpan * scale) / 2;

    Offset map(List<double> p) => Offset(
          offX + (p[1] - minLng) * cosLat * scale,
          offY + (maxLat - p[0]) * scale,
        );

    final path = Path()..moveTo(map(pts[0]).dx, map(pts[0]).dy);
    for (var i = 1; i < pts.length; i++) {
      final o = map(pts[i]);
      path.lineTo(o.dx, o.dy);
    }

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = C.accent.withOpacity(0.18),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = C.accent,
    );

    canvas.drawCircle(map(pts.first), 6, Paint()..color = C.accent2);
    canvas.drawCircle(map(pts.last), 8, Paint()..color = Colors.white);
    canvas.drawCircle(map(pts.last), 4.5, Paint()..color = C.accent);
  }

  @override
  bool shouldRepaint(covariant RoutePainter old) => true;
}

class RouteView extends StatelessWidget {
  final List<List<double>> points;
  final double height;
  final String emptyText;
  const RouteView({
    super.key,
    required this.points,
    this.height = 220,
    this.emptyText = '',
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: height,
        width: double.infinity,
        color: C.surface,
        child: CustomPaint(
          painter: RoutePainter(points),
          child: points.length < 2 && emptyText.isNotEmpty
              ? Center(
                  child: Text(
                    emptyText,
                    style: const TextStyle(color: C.muted),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

Widget roundButton({
  required IconData icon,
  required VoidCallback onTap,
  Color color = C.accent,
  Color iconColor = Colors.black,
  double size = 72,
}) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 24,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Icon(icon, color: iconColor, size: size * 0.5),
    ),
  );
}
