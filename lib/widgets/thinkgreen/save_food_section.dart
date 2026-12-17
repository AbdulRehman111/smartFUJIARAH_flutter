import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/providers/thinkgreen/thinkgreen_home_provider.dart';

class SaveFoodSection extends ConsumerWidget {
  final bool isArabic;

  const SaveFoodSection({super.key, required this.isArabic});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : const Color(0xFF111827);
    final subtitleColor = isDark
        ? const Color(0xFF9CA3AF)
        : const Color(0xFF6B7280);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.07)
        : const Color(0xFFE8EDF5);

    final state = ref.watch(thinkGreenProvider);
    final user = state.user;

    final services = [
      {
        'icon': Icons.volunteer_activism,
        'titleEn': 'Donate Food',
        'titleAr': 'تبرع بالطعام',
        'color': const Color(0xFFEF4444),
        'pageName': 'donateFood',
      },
      {
        'icon': Icons.kitchen,
        'titleEn': 'Find Nearest Refrigerator',
        'titleAr': 'البحث عن اقرب ثلاجة',
        'color': const Color(0xFF3B82F6),
        'pageName': 'findNearestRefrigerator',
      },
      {
        'icon': Icons.info_outline,
        'titleEn': 'Information',
        'titleAr': 'المعلومات',
        'color': const Color(0xFF10B981),
        'pageName': 'donateFoodInfo',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFF10B981).withValues(alpha: 0.15),
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.volunteer_activism_rounded,
                color: Color(0xFF10B981),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Translations.get(
                      'thinkgreen.saveFood',
                      isArabic ? 'ar' : 'en',
                    ),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: titleColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    Translations.get(
                      'thinkgreen.availableServices',
                      isArabic ? 'ar' : 'en',
                    ),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: subtitleColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: services.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final service = services[index];

            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                final page = service['pageName'];
                if (page == 'donateFoodInfo') {
                  context.push('/more/foodSafetyInfo');
                } else if (page == 'findNearestRefrigerator') {
                  context.push('/more/findNearestRefrigerator');
                } else if (page == 'donateFood') {
                  if (user != null) {
                    context.push(
                      '/more/donateFood',
                      extra: {
                        'username': isArabic
                            ? user.fullNameAr
                            : user.fullNameEn,
                        'userType': user.customerType,
                        'userMobile': user.mobile,
                        'userId': user.encryptedUserID,
                      },
                    );
                  } else {
                    context
                        .push('/login')
                        .then((_) => RouteTracker.popScreen());
                  }
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1A2235) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isDark ? 0.20 : 0.04,
                      ),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            (service['color'] as Color).withValues(alpha: 0.15),
                            (service['color'] as Color).withValues(alpha: 0.08),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: (service['color'] as Color).withValues(
                            alpha: 0.15,
                          ),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        service['icon'] as IconData,
                        color: service['color'] as Color,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        isArabic
                            ? service['titleAr'] as String
                            : service['titleEn'] as String,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.07)
                            : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : const Color(0xFFE8EDF5),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        isArabic
                            ? Icons.arrow_back_ios_rounded
                            : Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
