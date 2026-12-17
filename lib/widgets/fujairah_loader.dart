import 'dart:math';

import 'package:flutter/material.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/l10n_helper.dart';

/// A compact, animated loader styled with Fujairah's civic colors.
class GovLoader extends StatefulWidget {
  final double size;

  const GovLoader({super.key, this.size = 100});

  @override
  State<GovLoader> createState() => _GovLoaderState();
}

class _GovLoaderState extends State<GovLoader> with TickerProviderStateMixin {
  late final AnimationController _spinCtrl;
  late final AnimationController _pulseCtrl;
  late final AnimationController _dotCtrl;
  late final Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();

    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);

    _dotCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();

    _pulseAnim = Tween<double>(
      begin: 0.96,
      end: 1.04,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    _pulseCtrl.dispose();
    _dotCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCompact = size < 48;
    final primary = isDark ? const Color(0xFFF4FAFF) : kBrandMid;
    const gold = Color(0xFFD4A017);
    final teal = isDark ? const Color(0xFF59D7C7) : kBrandMid;

    return Semantics(
      container: true,
      liveRegion: true,
      label: l10n(context, 'common.loading'),
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (!isCompact)
                AnimatedBuilder(
                  animation: _pulseAnim,
                  builder: (_, _) => Container(
                    width: size * (0.72 + _pulseAnim.value * 0.08),
                    height: size * (0.72 + _pulseAnim.value * 0.08),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          teal.withValues(alpha: isDark ? 0.22 : 0.14),
                          teal.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),

              // Clockwise light sweep over a subtle track.
              AnimatedBuilder(
                animation: _spinCtrl,
                builder: (_, _) => CustomPaint(
                  size: Size.square(size),
                  painter: _OrbitPainter(
                    progress: _spinCtrl.value,
                    color: primary,
                    trackColor: primary.withValues(alpha: isDark ? 0.16 : 0.12),
                    strokeWidth: isCompact ? 1.6 : 2.2,
                    radiusFactor: 0.94,
                    sweep: 0.25,
                    glow: !isCompact,
                  ),
                ),
              ),

              // Counter-rotating gold orbit adds a second motion layer.
              AnimatedBuilder(
                animation: _spinCtrl,
                builder: (_, _) => CustomPaint(
                  size: Size.square(size * 0.76),
                  painter: _OrbitPainter(
                    progress: -_spinCtrl.value * 0.62,
                    color: gold,
                    trackColor: gold.withValues(alpha: 0.13),
                    strokeWidth: isCompact ? 1.1 : 1.5,
                    radiusFactor: 0.91,
                    sweep: 0.18,
                    glow: !isCompact,
                  ),
                ),
              ),

              // A small gold satellite makes the orbit visible at a glance.
              if (!isCompact)
                AnimatedBuilder(
                  animation: _spinCtrl,
                  builder: (_, _) => Transform.rotate(
                    angle: -_spinCtrl.value * 2 * pi,
                    child: SizedBox.square(
                      dimension: size * 0.76,
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          width: size * 0.075,
                          height: size * 0.075,
                          decoration: BoxDecoration(
                            color: gold,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: gold.withValues(alpha: 0.75),
                                blurRadius: size * 0.12,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              // The city logo remains the focal point in a softly raised medallion.
              ScaleTransition(
                scale: _pulseAnim,
                child: Container(
                  width: size * (isCompact ? 0.56 : 0.52),
                  height: size * (isCompact ? 0.56 : 0.52),
                  padding: EdgeInsets.all(size * (isCompact ? 0.075 : 0.085)),
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        isDark ? const Color(0xFF183347) : Colors.white,
                        isDark
                            ? const Color(0xFF0B1C28)
                            : const Color(0xFFF1F8FA),
                      ],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: gold.withValues(alpha: isDark ? 0.78 : 0.62),
                      width: isCompact ? 0.8 : 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: teal.withValues(alpha: isDark ? 0.32 : 0.2),
                        blurRadius: isCompact ? 7 : 22,
                        spreadRadius: isCompact ? 0 : 1,
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.25 : 0.08,
                        ),
                        blurRadius: isCompact ? 3 : 9,
                        offset: Offset(0, size * 0.025),
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/icons/logo.png',
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => Icon(
                      Icons.account_balance_rounded,
                      color: primary,
                      size: size * 0.25,
                    ),
                  ),
                ),
              ),

              if (!isCompact)
                Positioned(
                  bottom: size * 0.04,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(3, (index) {
                      return AnimatedBuilder(
                        animation: _dotCtrl,
                        builder: (_, _) {
                          final progress = (_dotCtrl.value + index * 0.33) % 1;
                          final opacity = sin(progress * pi).clamp(0.25, 1.0);
                          return Container(
                            margin: EdgeInsets.symmetric(
                              horizontal: size * 0.025,
                            ),
                            width: size * 0.05,
                            height: size * 0.05,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: primary.withValues(alpha: opacity),
                            ),
                          );
                        },
                      );
                    }),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;
  final double radiusFactor;
  final double sweep;
  final bool glow;

  const _OrbitPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
    required this.radiusFactor,
    required this.sweep,
    required this.glow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2 * radiusFactor;
    final bounds = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke,
    );

    final startAngle = progress * 2 * pi - pi / 2;
    if (glow) {
      canvas.drawArc(
        bounds,
        startAngle,
        2 * pi * sweep,
        false,
        Paint()
          ..color = color.withValues(alpha: 0.25)
          ..strokeWidth = strokeWidth * 2.8
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, strokeWidth * 2),
      );
    }

    final arcPaint = Paint()
      ..shader = SweepGradient(
        colors: [
          color.withValues(alpha: 0.18),
          color,
          color.withValues(alpha: 0.45),
        ],
        stops: const [0, 0.72, 1],
        transform: GradientRotation(startAngle),
      ).createShader(bounds)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(bounds, startAngle, 2 * pi * sweep, false, arcPaint);

    final headAngle = startAngle + 2 * pi * sweep;
    canvas.drawCircle(
      Offset(
        center.dx + radius * cos(headAngle),
        center.dy + radius * sin(headAngle),
      ),
      strokeWidth * 0.72,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_OrbitPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.radiusFactor != radiusFactor ||
      oldDelegate.sweep != sweep ||
      oldDelegate.glow != glow;
}
