import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/translations/translations.dart';

import 'package:smartfujairah/models/user_model.dart';

/// Advanced Fujairah Municipality App Walkthrough
/// Features: Swipe gestures, auto-advance, haptic feedback, and more
class AppWalkthrough extends StatefulWidget {
  final VoidCallback onComplete;
  final VoidCallback onSkip;
  final bool isRTL;
  final bool enableAutoAdvance;
  final Duration autoAdvanceDuration;
  final bool enableHapticFeedback;

  const AppWalkthrough({
    super.key,
    required this.onComplete,
    required this.onSkip,
    required this.isRTL,
    this.enableAutoAdvance = false,
    this.autoAdvanceDuration = const Duration(seconds: 5),
    this.enableHapticFeedback = true,
  });

  @override
  State<AppWalkthrough> createState() => _AdvancedAppWalkthroughState();
}

class _AdvancedAppWalkthroughState extends State<AppWalkthrough>
    with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _fadeAnimationController;
  late AnimationController _scaleAnimationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  User? user;
  late bool isLoggedIn = user != null;
  int _currentStep = 0;
  bool _autoAdvanceEnabled = false;

  String get _languageCode => widget.isRTL ? 'ar' : 'en';

  String _t(String key) => Translations.get(key, _languageCode);

  List<WalkthroughStepAdvanced> get _steps => [
    WalkthroughStepAdvanced(
      icon: Icons.layers,
      title: _t('walkthrough.step1Title'),
      description: _t('walkthrough.step1Desc'),
      color: const Color(0xFF2563EB),
      bgColor: const Color(0xFFEFF6FF),
      gradient: const LinearGradient(colors: [headerDark, headerPrimary]),
    ),
    WalkthroughStepAdvanced(
      icon: Icons.credit_card,
      title: _t('walkthrough.step2Title'),
      description: _t('walkthrough.step2Desc'),
      color: headerSecondary,
      bgColor: const Color(0xFFF0FDF4),
      gradient: const LinearGradient(colors: [headerDark, headerPrimary]),
    ),
    WalkthroughStepAdvanced(
      icon: Icons.account_balance_wallet,
      title: _t('walkthrough.step3Title'),
      description: _t('walkthrough.step3Desc'),
      color: headerPrimary,
      bgColor: const Color(0xFFFAF5FF),
      gradient: const LinearGradient(colors: [headerDark, headerPrimary]),
    ),
    WalkthroughStepAdvanced(
      icon: Icons.message,
      title: _t('walkthrough.step4Title'),
      description: _t('walkthrough.step4Desc'),
      color: headerDark,
      bgColor: const Color(0xFFFFF7ED),
      gradient: const LinearGradient(colors: [headerDark, headerPrimary]),
    ),
    WalkthroughStepAdvanced(
      icon: Icons.smart_toy,
      title: _t('walkthrough.step5Title'),
      description: _t('walkthrough.step5Desc'),
      color: headerSecondary,
      bgColor: const Color(0xFFEEF2FF),
      gradient: const LinearGradient(
        colors: [headerDark, headerPrimary, headerSecondary],
      ),
    ),
    WalkthroughStepAdvanced(
      icon: Icons.visibility,
      title: _t('walkthrough.step6Title'),
      description: _t('walkthrough.step6Desc'),
      color: headerPrimary,
      bgColor: const Color(0xFFFEF2F2),
      gradient: const LinearGradient(
        colors: [headerDark, headerPrimary, headerSecondary],
      ),
    ),
  ];

  @override
  void initState() {
    super.initState();
    debugPrint('🟢 AppWalkthrough initState called');
    _pageController = PageController();

    // Fade animation for content
    _fadeAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _fadeAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    // Scale animation for icon
    _scaleAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _scaleAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    // Start animations
    _fadeAnimationController.forward();
    _scaleAnimationController.forward();

    // Enable auto-advance if requested
    _autoAdvanceEnabled = widget.enableAutoAdvance;
    if (_autoAdvanceEnabled) {
      _startAutoAdvance();
    }

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Color(0xFF1F2937),
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _fadeAnimationController.dispose();
    _scaleAnimationController.dispose();
    super.dispose();
  }

  void _startAutoAdvance() {
    Future.delayed(widget.autoAdvanceDuration, () {
      if (mounted && _autoAdvanceEnabled) {
        if (_currentStep < _steps.length - 1) {
          _nextStep();
          _startAutoAdvance();
        } else {
          widget.onComplete();
        }
      }
    });
  }

  void _provideFeedback() {
    if (widget.enableHapticFeedback) {
      HapticFeedback.lightImpact();
    }
  }

  void _nextStep() async {
    _provideFeedback();
    debugPrint(
      '🟢 _nextStep called, currentStep: $_currentStep, total: ${_steps.length}',
    );

    if (_currentStep < _steps.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    } else {
      debugPrint('🟢 Last step reached, calling onComplete...');
      widget.onComplete();
    }
  }

  void _prevStep() {
    _provideFeedback();

    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _goToStep(int step) {
    _provideFeedback();

    _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    // final languageNotifier = context.watch<LanguageNotifier>();
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: widget.isRTL ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: isDark
            ? const Color(0xFF111827)
            : const Color(0xFFF4F7FB),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      const Color(0xFF111827),
                      const Color(0xFF1F2937),
                      _steps[_currentStep].color.withValues(alpha: 0.1),
                    ]
                  : [
                      const Color(0xFFF4F7FB),
                      Colors.white,
                      _steps[_currentStep].bgColor,
                    ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // Top Bar with Skip button
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 12.0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Skip button
                      TextButton.icon(
                        onPressed: () {
                          debugPrint('🟢 Skip button pressed');
                          // Use the onSkip callback which handles navigation
                          widget.onSkip();
                        },

                        icon: Icon(
                          Icons.close,
                          color: colorScheme.onSurface,
                          size: 18,
                        ),
                        label: Text(
                          _t('walkthrough.skip'),
                          style: TextStyle(
                            color: colorScheme.onSurface,
                            fontSize: 14,
                          ),
                        ),
                        style: TextButton.styleFrom(
                          backgroundColor: isDark
                              ? Colors.white.withValues(alpha: 0.1)
                              : colorScheme.surface,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Main Content
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 380),
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Card(
                      color: isDark
                          ? colorScheme.surfaceContainerHigh
                          : _steps[_currentStep].bgColor,
                      surfaceTintColor: Colors.transparent,
                      elevation: 16,
                      shadowColor: _steps[_currentStep].color.withValues(
                        alpha: 0.3,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: PageView.builder(
                        controller: _pageController,
                        physics: const BouncingScrollPhysics(),
                        onPageChanged: (index) {
                          setState(() {
                            _currentStep = index;
                          });
                          _fadeAnimationController.forward(from: 0);
                          _scaleAnimationController.forward(from: 0);
                          _provideFeedback();
                        },
                        itemCount: _steps.length,
                        itemBuilder: (context, index) {
                          return _buildStepContent(_steps[index]);
                        },
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Interactive Progress Indicators
                _buildInteractiveProgressDots(),

                const SizedBox(height: 16),

                // Footer
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    widget.isRTL ? 'بلدية الفجيرة - خدمات ذكية للمستقبل' : 'Fujairah Municipality - Smart Services for the Future',
                    style: TextStyle(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.7)
                          : colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepContent(WalkthroughStepAdvanced step) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stepAccent = isDark ? kAccents0 : step.color;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Animated Icon (smaller)
                    ScaleTransition(
                      scale: _scaleAnimation,
                      child: Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          gradient: step.gradient,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: step.color.withValues(alpha: 0.3),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Icon(step.icon, size: 50, color: Colors.white),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Title (smaller)
                    Text(
                      step.title,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                        fontFamily: 'ElMessiri',
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 12),

                    // Description (smaller)
                    Text(
                      step.description,
                      style: TextStyle(
                        fontSize: 14,
                        color: colorScheme.onSurfaceVariant,
                        height: 1.6,
                        fontFamily: 'ElMessiri',
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 24),

                    // Navigation Buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _currentStep == 0 ? null : _prevStep,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              side: BorderSide(
                                color: _currentStep == 0
                                    ? colorScheme.outlineVariant
                                    : stepAccent,
                                width: 2,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (!widget.isRTL)
                                  Icon(
                                    Icons.chevron_left,
                                    color: stepAccent,
                                    size: 18,
                                  ),
                                const SizedBox(width: 4),
                                Text(
                                  _t('walkthrough.previous'),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: stepAccent,
                                  ),
                                ),
                                if (widget.isRTL) const SizedBox(width: 4),
                                if (widget.isRTL)
                                  Icon(
                                    Icons.chevron_right,
                                    color: stepAccent,
                                    size: 18,
                                  ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: step.gradient,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: step.color.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              onPressed: _nextStep,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                _currentStep == _steps.length - 1
                                    ? _t('walkthrough.getStarted')
                                    : _t('walkthrough.next'),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Step Counter
                    Text(
                      _t('walkthrough.stepOf')
                          .replaceAll('{current}', '${_currentStep + 1}')
                          .replaceAll('{total}', '${_steps.length}'),
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInteractiveProgressDots() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.1)
            : colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(
          _steps.length,
          (index) => GestureDetector(
            onTap: () => _goToStep(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: index == _currentStep ? 40 : 10,
              height: 10,
              decoration: BoxDecoration(
                gradient: index == _currentStep
                    ? _steps[_currentStep].gradient
                    : null,
                color: index == _currentStep
                    ? null
                    : isDark
                    ? Colors.white.withValues(alpha: 0.5)
                    : colorScheme.onSurfaceVariant.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(5),
                boxShadow: index == _currentStep
                    ? [
                        BoxShadow(
                          color: _steps[_currentStep].color.withValues(
                            alpha: 0.5,
                          ),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class WalkthroughStepAdvanced {
  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final Color bgColor;
  final Gradient gradient;

  WalkthroughStepAdvanced({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.bgColor,
    required this.gradient,
  });
}
