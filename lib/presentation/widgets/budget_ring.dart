import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// CUSTOM COMPONENT (drawn with CustomPainter): circular budget gauge.
///
/// The ring fills as money is used. It turns olive when more than 85% is
/// used and red when the budget is exceeded, and shows the percentage in
/// the centre.
class BudgetRing extends StatelessWidget {
  const BudgetRing({
    super.key,
    required this.used,
    required this.budget,
    this.size = 120,
    this.strokeWidth = 12,
    this.caption = 'used',
  });

  final double used;
  final double budget;
  final double size;
  final double strokeWidth;
  final String caption;

  double get ratio => budget <= 0 ? 0 : used / budget;

  Color get _progressColor {
    if (ratio > 1) return AppColors.error;
    if (ratio > 0.85) return AppColors.olive;
    return AppColors.charcoal;
  }

  @override
  Widget build(BuildContext context) {
    final percent = (ratio * 100).round();
    return Semantics(
      label: 'Budget $percent percent $caption',
      child: SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: ratio.clamp(0, 1).toDouble()),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, animatedRatio, _) => CustomPaint(
            painter: _BudgetRingPainter(
              ratio: animatedRatio,
              color: _progressColor,
              strokeWidth: strokeWidth,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$percent%',
                    style: TextStyle(
                      fontSize: size * 0.2,
                      fontWeight: FontWeight.w700,
                      color: ratio > 1 ? AppColors.error : AppColors.charcoal,
                    ),
                  ),
                  Text(
                    caption,
                    style: TextStyle(
                      fontSize: size * 0.1,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BudgetRingPainter extends CustomPainter {
  _BudgetRingPainter({
    required this.ratio,
    required this.color,
    required this.strokeWidth,
  });

  final double ratio;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..color = AppColors.sageLight
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, track);

    final progress = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;
    // Start at 12 o'clock and go clockwise.
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * ratio, false, progress);
  }

  @override
  bool shouldRepaint(_BudgetRingPainter oldDelegate) =>
      oldDelegate.ratio != ratio ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}
