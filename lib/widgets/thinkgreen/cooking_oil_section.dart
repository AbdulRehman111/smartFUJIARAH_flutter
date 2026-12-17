import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/providers/thinkgreen/thinkgreen_home_provider.dart';

class CookingOilSection extends ConsumerWidget {
  final bool isArabic;

  const CookingOilSection({super.key, required this.isArabic});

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
        'icon': Icons.cleaning_services,
        'titleEn': 'Collection',
        'titleAr': 'التجميع',
        'color': const Color(0xFF059669),
        'pageName': 'Collection',
        'reqID': '3',
      },
      {
        'icon': Icons.build,
        'titleEn': 'Installation',
        'titleAr': 'التركيب',
        'color': const Color(0xFF6366F1),
        'pageName': 'Installation',
        'reqID': '5',
      },
      {
        'icon': Icons.cleaning_services_outlined,
        'titleEn': 'Cleaning',
        'titleAr': 'التنظيف',
        'color': const Color(0xFFF59E0B),
        'pageName': 'Cleaning',
        'reqID': '7',
      },
      {
        'icon': Icons.report_problem,
        'titleEn': 'Complaint',
        'titleAr': 'شكوى',
        'color': const Color(0xFFEF4444),
        'pageName': 'ReportComplaint',
        'reqID': '',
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
                color: const Color(0xFF059669).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFF059669).withValues(alpha: 0.15),
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.cleaning_services_rounded,
                color: Color(0xFF059669),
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
                      'thinkgreen.cookingOilServices',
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
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: services.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.4,
          ),
          itemBuilder: (context, index) {
            final service = services[index];

            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _handleServiceTap(
                context: context,
                ref: ref,
                page: service['pageName'] as String,
                reqID: service['reqID'] as String,
                user: user,
              ),
              child: Container(
                padding: const EdgeInsets.all(16),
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
                      padding: const EdgeInsets.all(10),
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
                    const SizedBox(width: 12),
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
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _handleServiceTap({
    required BuildContext context,
    required WidgetRef ref,
    required String page,
    required String reqID,
    required dynamic user,
  }) async {
    final notifier = ref.read(thinkGreenProvider.notifier);

    if (page == 'ReportComplaint') {
      if (user != null) {
        context.push('/more/oilComplaint');
      } else {
        context.push('/login');
      }
      return;
    }

    // Collection, Installation, Cleaning — these don't navigate,
    // they show dialogs while staying on ThinkGreen screen.
    // Set screen name directly so shake detector reads the right value.
    if (user != null) {
      final previousScreen = RouteTracker.currentScreenName;
      RouteTracker.currentScreenName = 'ThinkGreen Oil $page';
      await notifier.requestForOilCollection(
        reqID: reqID,
        isArabic: isArabic,
        context: context,
      );
      RouteTracker.currentScreenName = previousScreen;
    } else {
      context.push('/login');
    }
  }
}
