import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'rolling_counter.dart';

/// Soft-premium circular dhikr counter ring ("Nefes Halkası") with subtle
/// frosted obsidian glass fill and 1/3 · 2/3 pearl durak markers.
class NefesRing extends StatelessWidget {
  const NefesRing({
    super.key,
    required this.count,
    required this.beadMode,
    required this.round,
    required this.roundUnit,
    required this.accentColor,
    this.customProgressText,
    this.size = 85.0,
    this.showRoundBelow = true,
  });

  final int count;
  final int beadMode;
  final int round;
  final String roundUnit;
  final Color accentColor;
  final String? customProgressText;
  final double size;
  final bool showRoundBelow;

  static const Color _brightIvory = Color(0xFFFFFDF8);
  static const Color _crispSubInk = Color(0xFFDDD5C7);
  static const Color _crispRoundInk = Color(0xFFE5DEC9);

  @override
  Widget build(BuildContext context) {
    final k = size / 85.0;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final target = beadMode > 0 ? (count / beadMode).clamp(0.0, 1.0) : 0.0;
    final brightAccent =
        Color.lerp(accentColor, const Color(0xFFFFF4DC), 0.32)!;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: ClipOval(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xA607090D),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                    width: 0.8,
                  ),
                ),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: target),
                  duration: disableAnimations
                      ? Duration.zero
                      : const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  builder: (context, animProgress, child) {
                    return CustomPaint(
                      painter: _NefesRingPainter(
                        progress: animProgress,
                        accentColor: brightAccent,
                      ),
                      child: child,
                    );
                  },
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RollingCounter(
                          value: count,
                          style: TextStyle(
                            fontFamily: 'CormorantGaramond',
                            fontSize: 34 * k,
                            fontWeight: FontWeight.w500,
                            height: 0.92,
                            color: _brightIvory,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          '/ $beadMode',
                          style: TextStyle(
                            fontFamily: 'Marcellus',
                            fontSize: 10.5 * k,
                            letterSpacing: 1.1,
                            color: _crispSubInk,
                            fontFeatures: const [
                              ui.FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (showRoundBelow) ...[
          const SizedBox(height: 7),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var r = 0; r < 3; r++)
                Container(
                  width: 5.5 * k,
                  height: 5.5 * k,
                  margin: EdgeInsets.only(left: r == 0 ? 0 : 5.0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (round % 3) > r
                        ? brightAccent
                        : Colors.white.withValues(alpha: 0.22),
                    border: Border.all(
                      color: (round % 3) > r
                          ? brightAccent
                          : Colors.white.withValues(alpha: 0.52),
                      width: 0.7,
                    ),
                  ),
                ),
              if (round > 0) ...[
                const SizedBox(width: 7),
                Text(
                  '$round $roundUnit',
                  style: TextStyle(
                    fontFamily: 'Marcellus',
                    fontSize: 11.2 * k,
                    letterSpacing: 1.5,
                    color: _crispRoundInk,
                    fontFeatures: const [ui.FontFeature.tabularFigures()],
                    shadows: [
                      Shadow(
                        color: Color(0xCC000000),
                        blurRadius: 8,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          if (customProgressText != null) ...[
            const SizedBox(height: 2),
            Text(
              customProgressText!,
              style: TextStyle(
                fontFamily: 'Marcellus',
                fontSize: 11.2 * k,
                letterSpacing: 0.9,
                color: brightAccent,
                shadows: const [
                  Shadow(
                    color: Color(0xCC000000),
                    blurRadius: 8,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _NefesRingPainter extends CustomPainter {
  const _NefesRingPainter({
    required this.progress,
    required this.accentColor,
  });

  final double progress;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final radius = (math.min(size.width, size.height) * 0.5) - 6.5;
    if (radius <= 0) return;

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = Colors.white.withValues(alpha: 0.18);
    canvas.drawCircle(center, radius, trackPaint);

    final rect = Rect.fromCircle(center: center, radius: radius);
    const startAngle = -math.pi * 0.5;
    final sweepAngle = (progress.clamp(0.0, 1.0)) * math.pi * 2.0;

    if (sweepAngle > 0.001) {
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 4.2
        ..color = accentColor.withValues(alpha: 0.42)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);
      canvas.drawArc(rect, startAngle, sweepAngle, false, glowPaint);

      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.8
        ..color = accentColor;
      canvas.drawArc(rect, startAngle, sweepAngle, false, arcPaint);
    }

    for (final frac in const [1.0 / 3.0, 2.0 / 3.0]) {
      final ang = startAngle + math.pi * 2.0 * frac;
      final dotCenter = Offset(
        center.dx + math.cos(ang) * radius,
        center.dy + math.sin(ang) * radius,
      );
      final reached = progress >= frac - 1e-4;
      final dotPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = reached
            ? const Color(0xFFFFF7E6)
            : Colors.white.withValues(alpha: 0.42);
      canvas.drawCircle(dotCenter, 2.8, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _NefesRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.accentColor != accentColor;
}
