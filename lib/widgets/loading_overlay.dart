import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/widgets/fujairah_loader.dart';

class LoadingOverlay {
  static OverlayEntry? _overlayEntry;

  static void show(
    BuildContext context, {
    String? title,
    String? subtitle,
    bool blur = true,
  }) {
    dismiss();

    final lang = Directionality.of(context) == TextDirection.rtl ? 'ar' : 'en';

    _overlayEntry = OverlayEntry(
      builder: (_) => LoadingOverlayWidget(
        title: title ?? Translations.get('home.municipality', lang),
        subtitle: subtitle ?? Translations.get('common.loading', lang),
        blur: blur,
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
  }

  static void dismiss() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  static Future<T?> wrap<T>(
    BuildContext context,
    Future<T> Function() task, {
    String? title,
    String? subtitle,
    bool blur = true,
  }) async {
    show(context, title: title, subtitle: subtitle, blur: blur);

    try {
      return await task();
    } finally {
      dismiss();
    }
  }
}

class LoadingOverlayPage extends StatefulWidget {
  final Widget child;
  final Duration duration;

  const LoadingOverlayPage({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 600),
  });

  @override
  State<LoadingOverlayPage> createState() => _LoadingOverlayPageState();
}

class _LoadingOverlayPageState extends State<LoadingOverlayPage> {
  bool _showOverlay = true;

  @override
  void initState() {
    super.initState();

    Future.delayed(widget.duration, () {
      if (mounted) {
        setState(() => _showOverlay = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = Directionality.of(context) == TextDirection.rtl ? 'ar' : 'en';

    return Stack(
      children: [
        widget.child,
        if (_showOverlay)
          LoadingOverlayWidget(
            title: Translations.get('home.municipality', lang),
            subtitle: Translations.get('common.loading', lang),
            blur: true,
          ),
      ],
    );
  }
}

// PUBLIC: Reusable throughout the application.
class LoadingOverlayWidget extends StatefulWidget {
  final String title;
  final String subtitle;
  final bool blur;

  const LoadingOverlayWidget({
    super.key,
    required this.title,
    required this.subtitle,
    this.blur = true,
  });

  @override
  State<LoadingOverlayWidget> createState() => _LoadingOverlayWidgetState();
}

class _LoadingOverlayWidgetState extends State<LoadingOverlayWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);

    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            if (widget.blur)
              Positioned.fill(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                  child: Container(color: Colors.transparent),
                ),
              ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      kGradStart.withValues(alpha: 0.92),
                      kGradEnd.withValues(alpha: 0.96),
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GovLoader(size: 110),
                        const SizedBox(height: 24),
                        Text(
                          widget.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                            decoration: TextDecoration.none,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.subtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.65),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            decoration: TextDecoration.none,
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: 160,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.15,
                              ),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFFFFD700),
                              ),
                              minHeight: 4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
