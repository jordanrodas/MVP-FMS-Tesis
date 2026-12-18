import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'fatigue_indicator.dart';

/// Medidor semicircular estilo Stitch para la puntuación DSL devuelta por el
/// servidor (no convierte a porcentaje ni introduce umbrales propios).
class DslSemiCircleGauge extends StatelessWidget {
  const DslSemiCircleGauge({
    super.key,
    required this.dslValue,
    required this.level,
    required this.dslDisplay,
  });

  final double? dslValue;
  final FatigueLevel level;
  final String dslDisplay;

  @override
  Widget build(BuildContext context) {
    final ratio = dslValue == null
        ? 0.0
        : ((dslValue! - 80.0) / 270.0).clamp(0.08, 0.96);

    return SizedBox(
      width: 224,
      height: 128,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          CustomPaint(
            size: const Size(224, 120),
            painter: _SemiCirclePainter(
              progress: ratio,
              activeColor: level.color,
              trackColor: AppColors.inputFill,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  dslDisplay,
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontSize: 36,
                        color: level == FatigueLevel.unknown
                            ? AppColors.textSecondary
                            : level.color,
                      ),
                ),
                Text(
                  'Índice DSL',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SemiCirclePainter extends CustomPainter {
  _SemiCirclePainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  final double progress;
  final Color activeColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 10);
    final radius = math.min(size.width / 2 - 14, size.height - 20);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, math.pi, math.pi, false, trackPaint);

    if (progress > 0) {
      final activePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, math.pi, math.pi * progress, false, activePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SemiCirclePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor;
  }
}

/// Punto real de evaluación longitudinal para gráficos de barras o línea.
class DslChartPoint {
  const DslChartPoint({
    required this.label,
    required this.dsl,
    required this.level,
  });

  final String label;
  final double dsl;
  final FatigueLevel level;
}

/// Gráfico de línea longitudinal construido únicamente con registros reales.
class DslTrendLineChart extends StatelessWidget {
  const DslTrendLineChart({
    super.key,
    required this.points,
    this.height = 132,
  });

  final List<DslChartPoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'Sin registros suficientes para graficar',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: height,
          child: CustomPaint(
            painter: _TrendLinePainter(points: points),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              points.first.label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (points.length > 2)
              Text(
                points[points.length ~/ 2].label,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            Text(
              points.last.label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TrendLinePainter extends CustomPainter {
  _TrendLinePainter({required this.points});

  final List<DslChartPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;

    final topY = 12.0;
    final bottomY = size.height - 12.0;
    final midY = (topY + bottomY) / 2;

    canvas.drawLine(Offset(0, topY), Offset(size.width, topY), gridPaint);
    canvas.drawLine(Offset(0, midY), Offset(size.width, midY), gridPaint);
    canvas.drawLine(Offset(0, bottomY), Offset(size.width, bottomY), gridPaint);

    final minDsl = points.map((p) => p.dsl).reduce(math.min);
    final maxDsl = points.map((p) => p.dsl).reduce(math.max);
    final span = math.max(20.0, maxDsl - minDsl);
    final lower = math.max(0.0, minDsl - span * 0.15);
    final upper = maxDsl + span * 0.15;
    final range = math.max(1.0, upper - lower);

    final offsets = <Offset>[];
    for (int i = 0; i < points.length; i++) {
      final x = points.length == 1
          ? size.width / 2
          : 12.0 + (i / (points.length - 1)) * (size.width - 24.0);
      final normalized = (points[i].dsl - lower) / range;
      final y = bottomY - normalized * (bottomY - topY);
      offsets.add(Offset(x, y));
    }

    if (offsets.length > 1) {
      final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
      for (int i = 1; i < offsets.length; i++) {
        path.lineTo(offsets[i].dx, offsets[i].dy);
      }
      final linePaint = Paint()
        ..color = AppColors.primaryLime
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(path, linePaint);
    }

    for (int i = 0; i < offsets.length; i++) {
      final pt = offsets[i];
      final dotColor = points[i].level.color;
      final isLast = i == offsets.length - 1;
      if (isLast) {
        canvas.drawCircle(
          pt,
          7,
          Paint()..color = AppColors.backgroundPrimary,
        );
      }
      canvas.drawCircle(pt, isLast ? 5 : 4, Paint()..color = dotColor);
    }
  }

  @override
  bool shouldRepaint(covariant _TrendLinePainter oldDelegate) {
    return oldDelegate.points != points;
  }
}

/// Gráfico compacto de barras por sesión para el panel del entrenador, usando
/// exclusivamente evaluaciones reales.
class DslBarChart extends StatelessWidget {
  const DslBarChart({
    super.key,
    required this.points,
    this.height = 112,
  });

  final List<DslChartPoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'Sin evaluaciones registradas para graficar',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }

    final maxDsl = math.max(100.0, points.map((p) => p.dsl).reduce(math.max));

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final pt in points)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      pt.dsl.toStringAsFixed(0),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: pt.level.color,
                          ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Flexible(
                      child: FractionallySizedBox(
                        heightFactor: (pt.dsl / maxDsl).clamp(0.16, 1.0),
                        child: Container(
                          width: 24,
                          decoration: BoxDecoration(
                            color: pt.level.color,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      pt.label,
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
