import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class HowToRecycleScreen extends ConsumerWidget {
  final VoidCallback? onBack;

  const HowToRecycleScreen({super.key, this.onBack});

  static final List<Map<String, dynamic>> _recycleData = [
    {
      'id': 'plastic',
      'picture':
          'https://images.unsplash.com/photo-1621451537084-482c73073a0f?w=800',
      'titleKey': 'recycle.plastics',
      'descKey': 'recycle.plasticsDesc',
      'actionKey': 'recycle.plasticsAction',
      'icon': Icons.recycling,
      'color': const Color(0xFF16A34A),
    },
    {
      'id': 'foodCan',
      'picture':
          'https://images.unsplash.com/photo-1610105146762-45d1e36c77d5?w=800',
      'titleKey': 'recycle.foodCan',
      'descKey': 'recycle.foodCanDesc',
      'actionKey': 'recycle.foodCanAction',
      'icon': Icons.soup_kitchen,
      'color': const Color(0xFFF59E0B),
    },
    {
      'id': 'alumCan',
      'picture':
          'https://images.unsplash.com/photo-1558961363-fa8fdf82db35?w=800',
      'titleKey': 'recycle.alumCan',
      'descKey': 'recycle.alumCanDesc',
      'actionKey': 'recycle.alumCanAction',
      'icon': Icons.local_drink,
      'color': const Color(0xFF3B82F6),
    },
    {
      'id': 'cartonpaper',
      'picture':
          'https://images.unsplash.com/photo-1594233187650-ba3e2976ed64?w=800',
      'titleKey': 'recycle.paper',
      'descKey': 'recycle.paperDesc',
      'actionKey': 'recycle.paperAction',
      'icon': Icons.description,
      'color': const Color(0xFF8B5CF6),
    },
  ];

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
              title: t.t('recycle.title'),
              subtitle: t.t('recycle.thinkGreen'),
              category: t.t('recycle.greenGuide'),
              icon: Icons.recycling,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: () {
                if (onBack != null) {
                  onBack!();
                } else if (Navigator.canPop(context))
                  Navigator.pop(context);
              },
            ),
            Expanded(
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 36),
                itemCount: _recycleData.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) return _buildInfoBanner(t, scheme, isDark);
                  return _FadeInItem(
                    delay: (index - 1) * 60,
                    child: _buildRecycleCard(
                      _recycleData[index - 1],
                      t,
                      scheme,
                      isDark,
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

  Widget _buildInfoBanner(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14, top: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF16A34A), Color(0xFF15803D)],
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF16A34A).withValues(alpha: .25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              t.t('recycle.infoBanner'),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecycleCard(
    Map<String, dynamic> item,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final Color itemColor = item['color'] as Color;
    final IconData itemIcon = item['icon'] as IconData;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                ),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    item['picture'],
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: itemColor.withValues(alpha: isDark ? .15 : .1),
                        child: Center(
                          child: Icon(itemIcon, size: 56, color: itemColor),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(18),
                      topRight: Radius.circular(18),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: .6),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: itemColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(itemIcon, color: Colors.white, size: 14),
                      const SizedBox(width: 5),
                      Text(
                        t.t(item['titleKey']),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.t(item['titleKey']),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: scheme.onSurface,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  t.t(item['descKey']),
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 14),

                Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        itemColor.withValues(alpha: .05),
                        itemColor.withValues(alpha: .25),
                        itemColor.withValues(alpha: .05),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: itemColor.withValues(alpha: isDark ? .15 : .08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.lightbulb_outline_rounded,
                        color: itemColor,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      t.t('recycle.whatCanIDo'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: itemColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: itemColor.withValues(alpha: isDark ? .1 : .04),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: itemColor.withValues(alpha: .2)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: itemColor,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          t.t(item['actionKey']),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                            height: 1.5,
                          ),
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
