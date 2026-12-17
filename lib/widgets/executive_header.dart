import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/providers/theme_provider.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';
import 'package:smartfujairah/widgets/executive_sliver_header.dart';
import 'package:smartfujairah/widgets/header_widget.dart';

class ExecutiveHeader extends ConsumerWidget {
  final String title;
  final String subtitle;
  final String category;
  final IconData icon;
  final bool isArabic;
  final bool useSafeArea;
  final List<Widget> actions;
  final VoidCallback? onLanguageTap;
  final VoidCallback? onBack;
  final Color? bottomWaveColor;

  const ExecutiveHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.icon,
    required this.isArabic,
    this.useSafeArea = true,
    this.actions = const [],
    this.onLanguageTap,
    this.onBack,
    this.bottomWaveColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeNotifier = ref.read(themeProvider.notifier);

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final waveColor =
        bottomWaveColor ?? Theme.of(context).scaffoldBackgroundColor;
    final topPadding = useSafeArea ? MediaQuery.of(context).padding.top : 0.0;
    return SizedBox(
      height: 170 + topPadding,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff031B45), kGradStart, kGradMiddle, kGradEnd],
          ),
        ),

        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: HeaderLinePainter())),

            Positioned(
              top: -60,
              right: -40,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .08),
                    width: 35,
                  ),
                ),
              ),
            ),

            SafeArea(
              top: useSafeArea,
              bottom: false,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: HeaderBackbtn(
                          icon: isArabic
                              ? Icons.arrow_forward_rounded
                              : Icons.arrow_back_rounded,
                          onTap: onBack ?? () => context.pop(),
                        ),
                      ),

                      Row(
                        children: [
                          ...actions,
                          if (actions.isNotEmpty) const SizedBox(width: 10),
                          _glassButton(
                            child: const Icon(
                              Icons.language_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            onTap:
                                onLanguageTap ??
                                () => showLanguagePicker(context, ref),
                          ),

                          const SizedBox(width: 10),

                          _glassButton(
                            child: Icon(
                              isDark
                                  ? Icons.wb_sunny_rounded
                                  : Icons.nightlight_round,
                              color: Colors.white,
                              size: 20,
                            ),
                            onTap: () {
                              themeNotifier.cycleTheme();
                            },
                          ),

                          const SizedBox(width: 12),
                        ],
                      ),
                    ],
                  ),

                  const Spacer(),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                    child: Row(
                      children: [
                        Container(
                          width: 65,
                          height: 65,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .10),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: kGold.withValues(alpha: .45),
                            ),
                          ),
                          child: Icon(icon, color: Colors.white, size: 32),
                        ),

                        const SizedBox(width: 16),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: kGold.withValues(alpha: .12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  category,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: kGold,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),

                              const SizedBox(height: 6),

                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),

                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .65),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Positioned(
              bottom: -1,
              left: 0,
              right: 0,
              child: CustomPaint(
                size: const Size(double.infinity, 35),
                painter: BottomWavePainter(color: waveColor, isDark: isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _glassButton({required Widget child, VoidCallback? onTap}) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Ink(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: .20)),
        ),
        child: Center(child: child),
      ),
    );
  }
}
