import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/providers/theme_provider.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';
import 'package:smartfujairah/widgets/header_widget.dart';

class BottomWavePainter extends CustomPainter {
  final Color color;
  final bool isDark;

  BottomWavePainter({required this.color, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();

    path.moveTo(0, 20);

    path.quadraticBezierTo(size.width * .25, 45, size.width * .5, 25);

    path.quadraticBezierTo(size.width * .75, 5, size.width, 25);

    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);

    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant BottomWavePainter oldDelegate) {
    return oldDelegate.isDark != isDark || oldDelegate.color != color;
  }
}

class ExecutiveSliverHeader extends ConsumerWidget {
  final String title;
  final String subtitle;
  final String category;
  final IconData icon;

  final bool isArabic;
  final VoidCallback? onLanguageTap;
  final VoidCallback? onBack;

  final double expandedHeight;
  final Color? bottomWaveColor;

  const ExecutiveSliverHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.icon,
    required this.isArabic,
    this.onLanguageTap,
    this.onBack,
    this.expandedHeight = 210,
    this.bottomWaveColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeNotifier = ref.read(themeProvider.notifier);
    final waveColor =
        bottomWaveColor ?? Theme.of(context).scaffoldBackgroundColor;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return SliverAppBar(
      expandedHeight: expandedHeight,
      pinned: true,
      elevation: 0,
      automaticallyImplyLeading: false,
      backgroundColor: kGradStart,

      leading: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: _glassButton(
          child: Icon(
            isArabic
                ? Icons.arrow_forward_ios_rounded
                : Icons.arrow_back_ios_rounded,
            color: Colors.white,
            size: 18,
          ),
          onTap: onBack ?? () => context.pop(),
        ),
      ),

      actions: [
        // Language
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: _glassButton(
            child: const Icon(
              Icons.language_rounded,
              color: Colors.white,
              size: 20,
            ),
            onTap: onLanguageTap ?? () => showLanguagePicker(context, ref),
          ),
        ),

        // Theme toggle
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: _glassButton(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) {
                return RotationTransition(turns: animation, child: child);
              },
              child: Icon(
                isDark
                    ? Icons
                          .wb_sunny_rounded // Current dark → show sun
                    : Icons.nightlight_round, // Current light → show moon
                key: ValueKey(isDark),
                color: Colors.white,
                size: 20,
              ),
            ),
            onTap: () {
              themeNotifier.cycleTheme();
            },
          ),
        ),
      ],

      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          final percent =
              ((constraints.maxHeight - kToolbarHeight) /
                      (expandedHeight - kToolbarHeight))
                  .clamp(0.0, 1.0);

          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xff031B45), kGradStart, kGradMiddle, kGradEnd],
              ),
            ),

            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: HeaderLinePainter()),
                ),

                Positioned(
                  top: -80,
                  right: -50,
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .07),
                        width: 45,
                      ),
                    ),
                  ),
                ),

                SafeArea(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 35),

                      child: SizedBox(
                        height: 85,

                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 150),

                          opacity: percent.clamp(.35, 1),

                          child: Transform.scale(
                            scale: .85 + (.15 * percent),

                            alignment: Alignment.bottomCenter,

                            child: Row(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),

                                  width: percent > .4 ? 70 : 42,

                                  height: percent > .4 ? 70 : 42,

                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: .10),

                                    borderRadius: BorderRadius.circular(
                                      percent > .4 ? 22 : 12,
                                    ),

                                    border: Border.all(
                                      color: kGold.withValues(alpha: .45),
                                    ),
                                  ),

                                  child: Icon(
                                    icon,
                                    color: Colors.white,
                                    size: percent > .4 ? 34 : 22,
                                  ),
                                ),

                                SizedBox(width: percent > .4 ? 16 : 10),

                                Expanded(child: _headerText(percent)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                Positioned(
                  bottom: -1,
                  left: 0,
                  right: 0,
                  child: CustomPaint(
                    size: const Size(double.infinity, 45),
                    painter: BottomWavePainter(
                      isDark: isDark,
                      color: waveColor,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _headerText(double percent) {
    final bool expanded = percent > .55;

    return AnimatedSize(
      duration: const Duration(milliseconds: 150),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          if (expanded) ...[_categoryChip(category), const SizedBox(height: 2)],

          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: expanded ? 21 : 16,
              fontWeight: FontWeight.w900,
              height: 1.0,
            ),
          ),

          if (expanded && percent > .75)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .65),
                  fontSize: 12,
                  height: 1.0,
                ),
              ),
            ),
        ],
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

  Widget _categoryChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),

      decoration: BoxDecoration(
        color: kGold.withValues(alpha: .12),

        borderRadius: BorderRadius.circular(20),
      ),

      child: Text(
        text,

        style: const TextStyle(
          color: kGold,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
