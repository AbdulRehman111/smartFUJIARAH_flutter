import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/utils/l10n_helper.dart';
import 'package:smartfujairah/models/splash_config_model.dart';
import 'package:smartfujairah/providers/remote_config_provider.dart';
import 'package:smartfujairah/services/remote_config_service.dart';

import 'dart:math' as math;

class SplashScreen extends ConsumerStatefulWidget {
  final VoidCallback onComplete;
  const SplashScreen({super.key, required this.onComplete});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  // ── Controllers ────────────────────────────────────────────────────
  late AnimationController _bgCtrl; // background image fade
  late AnimationController _logoCtrl; // logo scale + fade
  late AnimationController _ringCtrl; // gold ring rotation
  late AnimationController _textCtrl; // text slide + fade
  late AnimationController _badgeCtrl; // official badge
  late AnimationController _exitCtrl; // fade out
  AnimationController? _progressCtrl; // filled after config loads

  // ── Animations ─────────────────────────────────────────────────────
  late Animation<double> _bgOpacity;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _ringAngle;
  late Animation<double> _textOpacity;
  late Animation<Offset> _titleSlide;
  late Animation<Offset> _subtitleSlide;
  late Animation<double> _badgeOpacity;
  late Animation<Offset> _badgeSlide;
  late Animation<double> _exitOpacity;

  SplashConfig? _config;
  bool _sequenceStarted = false;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _fetchConfigThenStart();
  }

  void _initAnimations() {
    // Background
    _bgCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _bgOpacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _bgCtrl, curve: Curves.easeOut));

    // Logo
    _logoCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _logoScale = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut));
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoCtrl, curve: const Interval(0.0, 0.5)),
    );

    // Gold rotating ring
    _ringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
    _ringAngle = Tween<double>(
      begin: 0.0,
      end: 2 * math.pi,
    ).animate(CurvedAnimation(parent: _ringCtrl, curve: Curves.linear));

    // Text
    _textCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _textOpacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _textCtrl, curve: Curves.easeOut));
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.4),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _textCtrl, curve: Curves.easeOutCubic));
    _subtitleSlide =
        Tween<Offset>(begin: const Offset(0, 0.6), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _textCtrl,
            curve: const Interval(0.2, 1.0, curve: Curves.easeOutCubic),
          ),
        );

    // Official badge
    _badgeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _badgeOpacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _badgeCtrl, curve: Curves.easeOut));
    _badgeSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _badgeCtrl, curve: Curves.easeOut));

    // Exit
    _exitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _exitOpacity = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _exitCtrl, curve: Curves.easeIn));
  }

  Future<void> _fetchConfigThenStart() async {
    SplashConfig config = const SplashConfig();

    if (!kIsWeb) {
      try {
        await RemoteConfigService().refresh();

        if (!mounted) return;

        config = ref.read(splashConfigProvider);
      } catch (error, stack) {
        debugPrint('Remote Config failed, using defaults: $error');
        debugPrintStack(stackTrace: stack);

        config = const SplashConfig();
      }
    } else {
      // Firebase web is not currently configured.
      debugPrint('Remote Config disabled on web; using splash defaults');
    }

    if (!mounted) return;

    final durationMs = config.durationMs > 0 ? config.durationMs : 2500;

    _progressCtrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: durationMs),
    );

    setState(() {
      _config = config;
    });

    debugPrint(
      'Splash config: '
      'background=${config.logoAsset}, '
      'logo=${config.logoUrl}, '
      'duration=$durationMs',
    );

    await _startSequence(Duration(milliseconds: durationMs));
  }

  Future<void> _startSequence(Duration hold) async {
    if (_sequenceStarted) return;
    _sequenceStarted = true;

    // 1. Background fades in
    _bgCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;

    // 2. Logo bounces in
    _logoCtrl.forward();
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;

    // 3. Title + subtitle slide up
    _textCtrl.forward();
    _progressCtrl?.forward();
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    // 4. Official badge appears
    _badgeCtrl.forward();

    // 5. Hold
    await Future.delayed(hold);
    if (!mounted) return;

    // 6. Exit fade
    _ringCtrl.stop();
    await _exitCtrl.forward();
    if (mounted) widget.onComplete();
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    _logoCtrl.dispose();
    _ringCtrl.dispose();
    _textCtrl.dispose();
    _badgeCtrl.dispose();
    _progressCtrl?.dispose();
    _exitCtrl.dispose();
    super.dispose();
  }

  // ══════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final cfg = _config ?? const SplashConfig();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final title = isAr ? cfg.titleAr : cfg.titleEn;
    final subtitle = isAr ? cfg.subtitleAr : cfg.subtitleEn;
    final tagline = isAr ? cfg.taglineAr : cfg.taglineEn;
    final bgColor = cfg.backgroundColor;
    final showProg = cfg.showProgress;

    // Background image (logo_asset = event/fort image)
    final bgImage = cfg.logoAsset.isNotEmpty ? cfg.logoAsset : null;
    final isBgUrl =
        bgImage != null &&
        (bgImage.startsWith('http://') || bgImage.startsWith('https://'));

    return FadeTransition(
      opacity: _exitOpacity,
      child: Directionality(
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: bgColor,
          body: Stack(
            fit: StackFit.expand,
            children: [
              // ── Layer 1: Background image ──────────────────────────
              FadeTransition(
                opacity: _bgOpacity,
                child: _buildBackground(bgImage, isBgUrl, bgColor),
              ),

              // ── Layer 2: Dark gradient overlay ─────────────────────
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      bgColor.withValues(alpha: 0.40),
                      bgColor.withValues(alpha: 0.70),
                      bgColor.withValues(alpha: 0.95),
                      bgColor,
                    ],
                    stops: const [0.0, 0.35, 0.65, 1.0],
                  ),
                ),
              ),

              // ── Layer 3: Decorative elements ───────────────────────
              _buildDecorations(bgColor),

              // ── Layer 4: Main content ──────────────────────────────
              SafeArea(
                child: Column(
                  children: [
                    // Official badge at top
                    Padding(
                      padding: const EdgeInsets.fromLTRB(0, 16, 0, 0),
                      child: SlideTransition(
                        position: _badgeSlide,
                        child: FadeTransition(
                          opacity: _badgeOpacity,
                          child: _buildOfficialBadge(isAr),
                        ),
                      ),
                    ),

                    const Spacer(),

                    // Logo (logo_url = municipality seal)
                    ScaleTransition(
                      scale: _logoScale,
                      child: FadeTransition(
                        opacity: _logoOpacity,
                        child: _buildLogo(cfg),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Title
                    SlideTransition(
                      position: _titleSlide,
                      child: FadeTransition(
                        opacity: _textOpacity,
                        child: _buildTitle(title, subtitle, isAr),
                      ),
                    ),

                    const Spacer(),

                    // Progress + tagline
                    Padding(
                      padding: const EdgeInsets.only(bottom: 40),
                      child: FadeTransition(
                        opacity: _textOpacity,
                        child: _buildBottom(tagline, showProg),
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
  }

  // ── Background image ────────────────────────────────────────────────
  Widget _buildBackground(String? src, bool isUrl, Color fallback) {
    if (src == null || src.isEmpty) {
      return Container(color: fallback);
    }
    return isUrl
        ? Image.network(
            src,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (_, _, _) => Container(color: fallback),
          )
        : Image.asset(
            src,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (_, _, _) => Container(color: fallback),
          );
  }

  // ── Decorative elements ─────────────────────────────────────────────
  Widget _buildDecorations(Color base) {
    return Stack(
      children: [
        Positioned(
          top: -80,
          right: -80,
          child: Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.025),
            ),
          ),
        ),
        Positioned(
          bottom: 120,
          left: -60,
          child: Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFF0A500).withValues(alpha: 0.05),
            ),
          ),
        ),
        Positioned(
          top: 120,
          left: 30,
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFF0A500).withValues(alpha: 0.50),
            ),
          ),
        ),
        Positioned(
          top: 200,
          right: 50,
          child: Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.30),
            ),
          ),
        ),
        Positioned(
          bottom: 200,
          right: 40,
          child: Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFF0A500).withValues(alpha: 0.40),
            ),
          ),
        ),
      ],
    );
  }

  // ── Official badge at top ───────────────────────────────────────────
  Widget _buildOfficialBadge(bool isAr) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFF0A500).withValues(alpha: 0.40),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFF0A500),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            l10n(context, 'splash.uae'),
            style: const TextStyle(
              color: Color(0xFFF0A500),
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFF0A500),
            ),
          ),
        ],
      ),
    );
  }

  // ── Logo with animated gold ring ─────────────────────────────────────
  Widget _buildLogo(SplashConfig cfg) {
    // logo_url = municipality logo/seal
    final logoSrc = cfg.logoUrl.isNotEmpty
        ? cfg.logoUrl
        : (cfg.logoAsset.isNotEmpty ? cfg.logoAsset : '');
    final isUrl =
        logoSrc.startsWith('http://') || logoSrc.startsWith('https://');

    return SizedBox(
      width: 140,
      height: 140,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer gold glow
          Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFF0A500).withValues(alpha: 0.25),
                  blurRadius: 40,
                  spreadRadius: 8,
                ),
              ],
            ),
          ),

          // Rotating dashed gold ring
          AnimatedBuilder(
            animation: _ringAngle,
            builder: (_, _) => Transform.rotate(
              angle: _ringAngle.value,
              child: CustomPaint(
                size: const Size(136, 136),
                painter: _DashedRingPainter(
                  color: const Color(0xFFF0A500).withValues(alpha: 0.55),
                  strokeWidth: 1.5,
                  dashCount: 24,
                ),
              ),
            ),
          ),

          // Static inner ring
          Container(
            width: 122,
            height: 122,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.15),
                width: 1,
              ),
            ),
          ),

          // White logo container
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: const Color(0xFFF0A500).withValues(alpha: 0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipOval(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: logoSrc.isEmpty
                    ? _placeholder()
                    : isUrl
                    ? Image.network(
                        logoSrc,
                        fit: BoxFit.contain,
                        loadingBuilder: (_, child, progress) =>
                            progress == null ? child : _spinner(),
                        errorBuilder: (_, _, _) => _placeholder(),
                      )
                    : Image.asset(
                        logoSrc,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => _placeholder(),
                      ),
              ),
            ),
          ),

          // Gold star top
          Positioned(
            top: 0,
            child: Container(
              width: 12,
              height: 12,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFF0A500),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Title + subtitle ────────────────────────────────────────────────
  Widget _buildTitle(String title, String subtitle, bool isAr) {
    return Column(
      children: [
        // Gold divider line
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 30,
              height: 1,
              color: const Color(0xFFF0A500).withValues(alpha: 0.60),
            ),
            const SizedBox(width: 10),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFF0A500).withValues(alpha: 0.80),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 30,
              height: 1,
              color: const Color(0xFFF0A500).withValues(alpha: 0.60),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.8,
            height: 1.1,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        SlideTransition(
          position: _subtitleSlide,
          child: FadeTransition(
            opacity: _textOpacity,
            child: Text(
              subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.65),
                fontSize: 13,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.3,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Gold divider line
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 30,
              height: 1,
              color: const Color(0xFFF0A500).withValues(alpha: 0.60),
            ),
            const SizedBox(width: 10),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFF0A500).withValues(alpha: 0.80),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 30,
              height: 1,
              color: const Color(0xFFF0A500).withValues(alpha: 0.60),
            ),
          ],
        ),
      ],
    );
  }

  // ── Bottom: progress + tagline ───────────────────────────────────────
  Widget _buildBottom(String tagline, bool showProgress) {
    return Column(
      children: [
        if (showProgress && _progressCtrl != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 60),
            child: AnimatedBuilder(
              animation: _progressCtrl!,
              builder: (_, _) {
                return Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: _progressCtrl!.value,
                        backgroundColor: Colors.white.withValues(alpha: 0.10),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFFF0A500),
                        ),
                        minHeight: 2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${(_progressCtrl!.value * 100).toInt()}%',
                      style: TextStyle(
                        color: const Color(0xFFF0A500).withValues(alpha: 0.60),
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

        if (tagline.trim().isNotEmpty) ...[
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 24,
                height: 1,
                color: Colors.white.withValues(alpha: 0.25),
              ),
              const SizedBox(width: 10),
              Icon(
                Icons.location_city_rounded,
                color: Colors.white.withValues(alpha: 0.40),
                size: 11,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  tagline,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.50),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 24,
                height: 1,
                color: Colors.white.withValues(alpha: 0.25),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _placeholder() => const Icon(
    Icons.account_balance_rounded,
    color: Color(0xFF062040),
    size: 48,
  );

  Widget _spinner() => Center(
    child: SizedBox(
      width: 24,
      height: 24,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: const Color(0xFF062040).withValues(alpha: 0.40),
      ),
    ),
  );
}

// ── Dashed ring painter ────────────────────────────────────────────────
class _DashedRingPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final int dashCount;

  const _DashedRingPainter({
    required this.color,
    required this.strokeWidth,
    this.dashCount = 20,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - strokeWidth;
    final segAngle = (2 * math.pi) / dashCount;

    for (int i = 0; i < dashCount; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        i * segAngle,
        segAngle * 0.55,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedRingPainter old) => old.color != color;
}
