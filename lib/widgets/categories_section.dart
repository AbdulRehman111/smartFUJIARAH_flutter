import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/widgets/animated_category_card.dart';
import 'package:smartfujairah/models/category_model.dart';
import 'package:smartfujairah/providers/language_provider.dart';

class CategoriesSection extends ConsumerWidget {
  final List<Category> categories;
  final bool isRTL;
  final VoidCallback onViewAll;

  const CategoriesSection({
    super.key,
    required this.categories,
    required this.isRTL,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final textColor = theme.colorScheme.onSurface;
    final isDark = theme.brightness == Brightness.dark;
    final t = ref.read(languageProvider.notifier);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: isRTL
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                t.t('dashboard.categories'),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                ),
              ),
              TextButton.icon(
                onPressed: onViewAll,
                icon: Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: primary,
                ),
                label: Text(
                  t.t('dashboard.viewAll'),
                  style: TextStyle(color: primary, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 170,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final cat = categories[index];
                final baseColor =
                    Colors.primaries[index % Colors.primaries.length];

                return TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: 400 + index * 120),
                  curve: Curves.easeOutBack,
                  builder: (context, value, child) {
                    final opacity = value.clamp(0.0, 1.0);
                    return Transform.translate(
                      offset: Offset(0, (1 - value) * 30),
                      child: Opacity(opacity: opacity, child: child),
                    );
                  },
                  child: AnimatedCategoryCard(
                    iconUrl: cat.icon,
                    title: cat.title(context),
                    width: 140,
                    height: double.infinity, // Flexible height
                    cardColor: baseColor,
                    iconColor: Colors.white,
                    textColor: Colors.white,
                    glowColor: baseColor.withValues(alpha: 0.25),
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        '/services',
                        arguments: {'packageId': cat.packageId},
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
