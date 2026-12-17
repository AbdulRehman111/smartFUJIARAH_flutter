import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/providers/home_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class InspectionScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;

  const InspectionScreen({super.key, this.onBack});

  @override
  ConsumerState<InspectionScreen> createState() => _InspectionScreenState();
}

class _InspectionScreenState extends ConsumerState<InspectionScreen> {
  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  final List<Map<String, dynamic>> features = [
    {
      'icon': Icons.factory_outlined,
      'titleKey': 'inspector.manjamiCollection',
      'descKey': 'inspector.manjamiCollectionDesc',
      'color': headerPrimary,
      'page': 'manjami',
    },

    {
      'icon': Icons.assignment_turned_in_outlined,
      'titleKey': 'inspector.proceedRequest',
      'descKey': 'inspector.proceedRequestDesc',
      'color': const Color(0xFF10B981),
      'page': 'proceedRequest',
    },
    {
      'icon': Icons.location_on_outlined,
      'titleKey': 'inspector.updateLocationTitle',
      'descKey': 'inspector.updateLocationDesc',
      'color': const Color(0xFFF59E0B),
      'page': 'updateLocation',
    },
    // {
    //   'icon': Icons.delete_sweep_outlined,
    //   'titleEn': 'Shredding',
    //   'titleAr': 'التقطيع',
    //   'descEn': 'Shredding inspection service',
    //   'descAr': 'خدمة تفتيش التقطيع',
    //   'color': const Color(0xFF8B5CF6),
    //   'page': 'shredding',
    // },
  ];
  @override
  Widget build(BuildContext context) {
    final language = ref.watch(languageProvider);
    final t = ref.read(languageProvider.notifier);
    final isArabic = language.isRTL;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),

      child: Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,

        child: Scaffold(
          backgroundColor: isDark
              ? const Color(0xFF090E1A)
              : const Color(0xFFF5F7FA),

          body: CustomScrollView(
            slivers: [
              _buildAppBar(isArabic, t),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildInspectorProfileCard(isArabic),
                      const SizedBox(height: 14),
                      _buildWelcomeCard(isArabic),

                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: features.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (_, index) {
                          final item = features[index];

                          return _featureListCard(item, isArabic);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _featureListCard(Map<String, dynamic> item, bool isArabic) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      splashColor: item['color'].withValues(alpha: .15),
      highlightColor: item['color'].withValues(alpha: .08),

      onTap: () {
        if (item['page'] == 'manjami') {
          context.push('/more/manjamiInspectorScreen');
        } else if (item['page'] == 'proceedRequest') {
          context.push('/more/manjamiInspectorProceedScreen');
        } else if (item['page'] == 'updateLocation') {
          context.push('/more/inspectorManjamiUpdateLocation');
        }
      },

      child: Container(
        padding: const EdgeInsets.all(16),

        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF172033) : Colors.white,

          borderRadius: BorderRadius.circular(22),

          border: Border.all(
            color: item['color'].withValues(alpha: .35),
            width: 1.2,
          ),

          boxShadow: [
            BoxShadow(
              color: item['color'].withValues(alpha: .18),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),

        child: Row(
          children: [
            // ICON
            Container(
              width: 62,
              height: 62,

              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [item['color'], item['color'].withValues(alpha: .55)],
                ),

                borderRadius: BorderRadius.circular(18),

                boxShadow: [
                  BoxShadow(
                    color: item['color'].withValues(alpha: .35),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),

              child: Icon(item['icon'], color: Colors.white, size: 32),
            ),

            const SizedBox(width: 16),

            // SERVICE DETAILS
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    Translations.get(
                      item['titleKey'] as String,
                      isArabic ? 'ar' : 'en',
                    ),

                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : const Color(0xff111827),
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    Translations.get(
                      item['descKey'] as String,
                      isArabic ? 'ar' : 'en',
                    ),

                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,

                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white70 : Colors.grey.shade600,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Row(
                    children: [
                      // Click hint
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),

                        decoration: BoxDecoration(
                          color: item['color'].withValues(alpha: .12),

                          borderRadius: BorderRadius.circular(20),
                        ),

                        child: Row(
                          children: [
                            Icon(
                              Icons.touch_app_rounded,
                              size: 13,
                              color: item['color'],
                            ),

                            const SizedBox(width: 4),

                            Text(
                              Translations.get(
                                'inspector.tapToOpen',
                                isArabic ? 'ar' : 'en',
                              ),

                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: item['color'],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ACTION BUTTON
            Container(
              width: 42,
              height: 42,

              decoration: BoxDecoration(
                color: item['color'],
                shape: BoxShape.circle,

                boxShadow: [
                  BoxShadow(
                    color: item['color'].withValues(alpha: .35),
                    blurRadius: 10,
                  ),
                ],
              ),

              child: Icon(
                isArabic
                    ? Icons.arrow_back_rounded
                    : Icons.arrow_forward_rounded,

                color: Colors.white,
                size: 22,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(bool isArabic, LanguageNotifier t) {
    return SliverToBoxAdapter(
      child: ExecutiveHeader(
        title: t.t('inspector.title'),
        subtitle: t.t('inspector.services'),
        category: t.t('thinkgreen.title'),
        icon: Icons.fact_check_rounded,
        isArabic: isArabic,
        bottomWaveColor: Theme.of(context).colorScheme.surface,
        onBack: widget.onBack ?? () => Navigator.pop(context),
      ),
    );
  }

  Widget _buildProfileImage(String? base64Image) {
    if (base64Image == null || base64Image.isEmpty) {
      return const Icon(
        Icons.person_rounded,
        color: Color(0xFF03162D),
        size: 26,
      );
    }

    try {
      // Handle API format:
      // data:image/jpeg;base64,/9j/....
      final cleanedBase64 = base64Image.contains(',')
          ? base64Image.split(',').last
          : base64Image;

      return ClipOval(
        child: Image.memory(
          base64Decode(cleanedBase64),
          width: 48,
          height: 48,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return const Icon(
              Icons.person_rounded,
              color: Color(0xFF03162D),
              size: 26,
            );
          },
        ),
      );
    } catch (e) {
      return const Icon(
        Icons.person_rounded,
        color: Color(0xFF03162D),
        size: 26,
      );
    }
  }

  Widget _buildInspectorProfileCard(bool isArabic) {
    final inspector = ref.watch(userProvider);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2235) : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _buildProfileImage(inspector?.picture),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isArabic
                      ? (inspector?.fullNameAr ?? 'Inspector')
                      : (inspector?.fullNameEn ?? 'Inspector'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF111827),
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  Translations.get('inspector.role', isArabic ? 'ar' : 'en'),
                  style: TextStyle(
                    color: isDark ? Colors.white70 : Colors.grey.shade600,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.verified_rounded, color: kGold),
        ],
      ),
    );
  }

  Widget _buildWelcomeCard(bool isArabic) {
    return Container(
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2235) : Colors.white,

        borderRadius: BorderRadius.circular(18),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .05),

            blurRadius: 12,

            offset: const Offset(0, 4),
          ),
        ],
      ),

      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),

            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kGradStart, kGradMiddle]),

              borderRadius: BorderRadius.circular(14),
            ),

            child: const Icon(
              Icons.badge_outlined,
              color: Colors.white,
              size: 28,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  Translations.get(
                    'inspector.services',
                    isArabic ? 'ar' : 'en',
                  ),

                  style: TextStyle(
                    fontSize: 16,

                    fontWeight: FontWeight.w800,

                    color: isDark ? Colors.white : const Color(0xFF111827),
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  Translations.get(
                    'inspector.selectRequiredService',
                    isArabic ? 'ar' : 'en',
                  ),

                  style: TextStyle(
                    fontSize: 12,

                    color: isDark ? Colors.grey : Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _featureCard(Map<String, dynamic> item, bool isArabic) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        if (item['page'] == 'manjami') {
          context.push('/more/manjamiInspectorScreen');
        } else if (item['page'] == 'proceedRequest') {
          context.push('/more/manjamiInspectorProceedScreen');
        } else if (item['page'] == 'updateLocation') {
          context.push('/more/inspectorManjamiUpdateLocation');
        }

        debugPrint(item['page']);
      },

      child: Container(
        padding: const EdgeInsets.all(16),

        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A2235) : Colors.white,

          borderRadius: BorderRadius.circular(18),

          border: Border.all(color: item['color'].withValues(alpha: .18)),

          boxShadow: [
            BoxShadow(
              color: item['color'].withValues(alpha: .12),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),

        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,

              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [item['color'], item['color'].withValues(alpha: .65)],
                ),

                borderRadius: BorderRadius.circular(16),
              ),

              child: Icon(item['icon'], color: Colors.white, size: 30),
            ),

            const SizedBox(width: 15),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    Translations.get(
                      item['titleKey'] as String,
                      isArabic ? 'ar' : 'en',
                    ),

                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : const Color(0xFF111827),
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    Translations.get(
                      item['descKey'] as String,
                      isArabic ? 'ar' : 'en',
                    ),

                    maxLines: 2,

                    overflow: TextOverflow.ellipsis,

                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white70 : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            Container(
              padding: const EdgeInsets.all(8),

              decoration: BoxDecoration(
                color: item['color'].withValues(alpha: .12),

                shape: BoxShape.circle,
              ),

              child: Icon(
                isArabic
                    ? Icons.arrow_back_ios_new_rounded
                    : Icons.arrow_forward_ios_rounded,

                size: 15,

                color: item['color'],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
