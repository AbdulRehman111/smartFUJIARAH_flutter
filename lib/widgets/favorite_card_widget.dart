// ── Card widget ───────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/l10n_helper.dart';
import 'package:smartfujairah/providers/favorites_provider.dart';

class FavoriteCard extends ConsumerWidget {
  final FavoriteService fav;
  final bool isAr, isDark;
  final VoidCallback onTap;

  const FavoriteCard({
    super.key,
    required this.fav,
    required this.isAr,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFav = ref.watch(favoritesProvider).any((f) => f.id == fav.id);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? kDarkCard : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.07) : kBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEF4444).withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            splashColor: const Color(0xFFEF4444).withValues(alpha: 0.05),
            onTap: onTap,
            child: Stack(
              children: [
                Positioned(
                  left: isAr ? null : 0,
                  right: isAr ? 0 : null,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 3,
                    color: const Color(0xFFEF4444).withValues(alpha: 0.50),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(
                    left: isAr ? 14 : 18,
                    right: isAr ? 18 : 14,
                    top: 13,
                    bottom: 13,
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF1F2),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: const Color(0xFFEF4444)
                                .withValues(alpha: 0.20),
                          ),
                        ),
                        child: const Icon(
                          Icons.favorite_rounded,
                          color: Color(0xFFEF4444),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAr && fav.nameAr.isNotEmpty
                                  ? fav.nameAr
                                  : fav.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isDark ? kDarkText1 : kText1,
                                letterSpacing: -0.1,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(
                                  fav.serviceLink.startsWith('http')
                                      ? Icons.language_rounded
                                      : Icons.apps_rounded,
                                  size: 10,
                                  color: kText3,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  l10n(context, 'fav.tapToOpen'),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: kText3,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1E293B)
                              : const Color(0xFFF0F4FA),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Icon(
                          isAr
                              ? Icons.arrow_back_ios_rounded
                              : Icons.arrow_forward_ios_rounded,
                          size: 11,
                          color: isDark
                              ? kDarkArrow
                              : kBrand.withValues(alpha: 0.5),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () =>
                            ref.read(favoritesProvider.notifier).toggle(fav),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: isFav
                                ? headerPrimary.withValues(alpha: 0.06)
                                : (isDark
                                      ? Colors.white.withValues(alpha: 0.06)
                                      : kSurface),
                            borderRadius: BorderRadius.circular(9),
                            // border: Border.all(
                            //   color: isFav
                            //       ? headerDark.withValues(alpha: 0.30)
                            //       : kBorder,
                            // ),
                          ),
                          child: Icon(
                            isFav ? Icons.delete : Icons.delete,
                            size: 16,
                            color: isFav ? const Color(0xFFEF4444) : kText3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
