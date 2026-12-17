import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/thinkgreen/thinkgreen_home_provider.dart';

class ThinkGreenServicesSection extends ConsumerWidget {
  final bool isArabic;
  final LanguageNotifier languageNotifier;

  const ThinkGreenServicesSection({
    super.key,
    required this.isArabic,
    required this.languageNotifier,
  });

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
    final binResponse = state.binResponse;

    final services = [
      {
        'icon': Icons.card_giftcard,
        'titleEn': 'Manjami',
        'titleAr': 'منجمي',
        'color': const Color(0xFFEF4444),
        'pageName': 'manjami',
      },
      {
        'icon': Icons.chair,
        'titleEn': 'Used Furniture',
        'titleAr': 'الأثاث المستعمل',
        'color': const Color(0xFF8B5CF6),
        'pageName': 'usedFurniture',
      },
      {
        'icon': Icons.warning_amber_rounded,
        'titleEn': 'Report Incident',
        'titleAr': 'أبلغ عن شكوى',
        'color': const Color(0xFF3B82F6),
        'pageName': 'reportIncident',
      },
      {
        'icon': Icons.people,
        'titleEn': 'Top Participants',
        'titleAr': 'اعلى المشاركين',
        'color': const Color(0xFFFBBF24),
        'pageName': 'topContributor',
      },
      {
        'icon': Icons.recycling,
        'titleEn': 'How to Recycle',
        'titleAr': 'كيفية إعادة التدوير',
        'color': const Color(0xFF10B981),
        'pageName': 'howToRecycle',
      },
      {
        'icon': Icons.delete,
        'titleEn': 'Find Nearest Bins',
        'titleAr': 'أقرب حاوية',
        'color': const Color(0xFF06B6D4),
        'pageName': 'findNearestBins',
      },
      {
        'icon': Icons.person_outline,
        'titleEn': 'Authorized Person',
        'titleAr': 'الشخص المرخص',
        'color': const Color(0xFF3B82F6),
        'pageName': 'authorizedPerson',
      },
      {
        'icon': Icons.history,
        'titleEn': 'My History',
        'titleAr': 'تاريخي',
        'color': const Color(0xFF8B5CF6),
        'pageName': 'myHistory',
      },
      {
        'icon': Icons.info_outline,
        'titleEn': 'Info & Media',
        'titleAr': 'المعلومات والوسائط',
        'color': const Color.fromARGB(255, 184, 9, 38),
        'pageName': 'infoAndMedia',
      },
      {
        'icon': Icons.subscriptions_outlined,
        'titleEn': 'Subscription',
        'titleAr': 'الاشتراك',
        'color': const Color(0xFF10B981),
        'pageName': 'subscription',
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
                color: kGradMiddle.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: kGradMiddle.withValues(alpha: 0.15),
                  width: 1,
                ),
              ),
              child: Icon(Icons.apps_rounded, color: kGradMiddle, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    languageNotifier.t('thinkgreen.generalServices'),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: titleColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    languageNotifier.t('thinkgreen.availableServices'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: subtitleColor,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: kGradMiddle.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: kGradMiddle.withValues(alpha: 0.15),
                  width: 1,
                ),
              ),
              child: Text(
                '${services.length}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: kGradMiddle,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = (constraints.maxWidth / 88)
                .floor()
                .clamp(3, 5)
                .toInt();

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: services.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: columns == 3 ? 0.95 : 0.85,
              ),
              itemBuilder: (context, index) {
                final service = services[index];

                return InkWell(
                  onTap: () => _handleServiceTap(
                    context,
                    ref,
                    service['pageName'] as String,
                    user,
                    binResponse,
                    isArabic,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1A2235) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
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
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                (service['color'] as Color).withValues(
                                  alpha: 0.15,
                                ),
                                (service['color'] as Color).withValues(
                                  alpha: 0.08,
                                ),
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
                        const SizedBox(height: 6),
                        Flexible(
                          child: Text(
                            isArabic
                                ? service['titleAr'] as String
                                : service['titleEn'] as String,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: titleColor,
                              height: 1.2,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  void _handleServiceTap(
    BuildContext context,
    WidgetRef ref,
    String page,
    dynamic user,
    dynamic binResponse,
    bool isArabic,
  ) {
    if (page == 'manjami') {
      if (user != null) {
        context.push('/more/manjami');
      } else {
        context.push('/login');
      }
    } else if (page == 'usedFurniture') {
      context.push(
        '/more/usedFurniture',
        extra: {
          'username': user?.username ?? '',
          'userType': user?.customerType ?? '',
          'userMobile': user?.mobile ?? '',
          'userId': user?.encryptedUserID ?? '-1',
        },
      );
    } else if (page == 'reportIncident') {
      context.push(
        '/more/reportIncident',
        extra: {
          'username': user?.username ?? 'Guest',
          'userType': user?.customerType ?? '0',
          'userMobile': user?.mobile ?? '',
          'userId': user?.encryptedUserID ?? '-1',
        },
      );
    } else if (page == 'howToRecycle') {
      context.push('/more/howToRecycle');
    } else if (page == 'myHistory') {
      if (user != null) {
        context.push('/more/myHistory');
      } else {
        context.push('/login');
      }
    } else if (page == 'findNearestBins') {
      context.push('/more/findNearestBins');
    } else if (page == 'authorizedPerson') {
      if (user != null) {
        context.push(
          '/more/authorizedPerson',
          extra: {
            'userId': user.encryptedUserID,
            'customerType': user.customerType,
          },
        );
      } else {
        context.push('/login');
      }
    } else if (page == 'subscription') {
      String financialNo = '';
      if (user != null && binResponse != null) {
        List<dynamic>? subscriptionList;
        if (binResponse.loginRole == 'Employee') {
          subscriptionList = (binResponse.empBinDetails?.isNotEmpty ?? false)
              ? binResponse.empBinDetails!.first.subscriptions
              : [];
          financialNo =
              binResponse.empBinDetails!.first.finance?.toString() ?? '';
        } else {
          subscriptionList = (binResponse.buildingDetails?.isNotEmpty ?? false)
              ? binResponse.buildingDetails!.first.subscriptions
              : [];
          financialNo =
              binResponse.buildingDetails!.first.binTagId?.toString() ?? '';
        }
        context.push(
          '/more/subscription',
          extra: {
            'subscriptionList': subscriptionList,
            'financialNo': financialNo,
          },
        );
      } else {
        context.push('/login');
      }
    } else if (page == 'topContributor') {
      if (user != null && binResponse != null) {
        context.push(
          '/more/topContributor',
          extra: {'customerRole': binResponse.loginRole.toString()},
        );
      } else {
        context.push('/login');
      }
    } else if (page == 'infoAndMedia') {
      context.push('/more/infoAndMedia');
    }
  }
}
