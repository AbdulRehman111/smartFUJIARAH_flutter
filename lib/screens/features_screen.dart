import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:smartfujairah/widgets/navigate_if_logged_in.dart';

class FeatureScreen extends ConsumerWidget {
  final List<Map<String, dynamic>> features;

  const FeatureScreen({super.key, required this.features});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.watch(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('features.title'),
              subtitle: t.t('features.subtitle'),
              category: t.t('features.category'),
              icon: Icons.apps_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: () => Navigator.of(context).pop(),
            ),

            // ── Count strip ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? scheme.surfaceContainerHigh
                      : scheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(
                      alpha: isDark ? .4 : .6,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [kGradStart, kGradMiddle, kGradEnd],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.widgets_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        t.t('features.available'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [kGradStart, kGradMiddle],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${features.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),

            // ── Grid ──
            Expanded(
              child: GridView.builder(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 36),
                itemCount: features.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.85,
                ),
                itemBuilder: (context, index) {
                  return _FadeInItem(
                    delay: index * 40,
                    child: _FeatureTile(
                      feature: features[index],
                      isArabic: isArabic,
                      scheme: scheme,
                      isDark: isDark,
                      t: t,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Feature Tile ──────────────────────────────────────────────────────────
class _FeatureTile extends StatelessWidget {
  final Map<String, dynamic> feature;
  final bool isArabic;
  final ColorScheme scheme;
  final bool isDark;
  final LanguageNotifier t;

  const _FeatureTile({
    required this.feature,
    required this.isArabic,
    required this.scheme,
    required this.isDark,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    final title = isArabic ? feature['title_ar'] : feature['title_en'];

    return GestureDetector(
      onTap: () => _handleTap(context),
      child: Container(
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    kGradStart.withValues(alpha: isDark ? .2 : .12),
                    kGradEnd.withValues(alpha: isDark ? .15 : .08),
                  ],
                ),
              ),
              child: Image.asset(
                feature['icon'],
                width: 28,
                height: 28,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleTap(BuildContext context) async {
    final pageBuilder = feature['page'] as Widget Function(BuildContext)?;
    if (pageBuilder != null) {
      if (feature['requiresLogin'] == true) {
        await navigateIfLoggedIn(context, () => pageBuilder(context));
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => pageBuilder(context)),
        );
      }
    } else {
      _showSnack(
        context,
        t.t('features.notAvailable'),
        const Color(0xFFDC2626),
      );
    }
  }

  void _showSnack(BuildContext context, String msg, Color bg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

// ── Staggered Fade-In ───────────────────────────────────
class _FadeInItem extends StatefulWidget {
  final int delay;
  final Widget child;
  const _FadeInItem({required this.delay, required this.child});
  @override
  State<_FadeInItem> createState() => _FadeInItemState();
}

class _FadeInItemState extends State<_FadeInItem> {
  bool _visible = false;
  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      opacity: _visible ? 1.0 : 0.0,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        offset: _visible ? Offset.zero : const Offset(0, 0.04),
        child: widget.child,
      ),
    );
  }
}
