import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/models/manjami_model.dart';
import 'package:smartfujairah/providers/home_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/thinkgreen/manjami_provider.dart';

// ═════════════════════════════════════════════════════════════════════
// ── Campaign Selection Dialog
// ═════════════════════════════════════════════════════════════════════
void _showCampaignSelectionDialog(
  List<dynamic> subscriptions,
  String? binTagId,
  String? userRole,
  BuildContext context,
  WidgetRef ref,
) {
  final languageNotifier = ref.read(languageProvider);
  final isArabic = languageNotifier.isRTL;
  final scheme = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black45,
    builder: (ctx) {
      return Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.75,
        ),
        decoration: BoxDecoration(
          color: isDark ? scheme.surfaceContainer : Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
          border: Border.all(
            color: isDark
                ? kGradMiddle.withValues(alpha: .3)
                : scheme.outlineVariant.withValues(alpha: .6),
          ),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? kGradMiddle.withValues(alpha: .2)
                  : kGradMiddle.withValues(alpha: .12),
              blurRadius: 40,
              offset: const Offset(0, -8),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? .3 : .06),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Drag Handle ──
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: .3)
                      : Colors.black.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // ── Header ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [kGradStart, kGradMiddle, kGradEnd],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.campaign_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          Translations.get(
                            'manjami.selectSubscription',
                            isArabic ? 'ar' : 'en',
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          Translations.get(
                            'manjami.chooseCampaign',
                            isArabic ? 'ar' : 'en',
                          ),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .8),
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── List ──
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                itemCount: subscriptions.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final sub = subscriptions[index];
                  final campaignName = isArabic
                      ? sub['CapaignNameAr']
                      : sub['CapaignName'];

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        Navigator.pop(ctx);
                        final campaignId = sub['Capaign'];
                        if (campaignId == null) return;
                        _proceedWithCampaign(
                          campaignId,
                          binTagId: binTagId,
                          userRole: userRole,
                          context: context,
                          ref: ref,
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 16,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? scheme.surfaceContainerHighest
                              : const Color(0xFF16A34A).withValues(alpha: .06),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark
                                ? scheme.outlineVariant.withValues(alpha: .4)
                                : const Color(0xFF16A34A).withValues(alpha: .2),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    const Color(0xFF16A34A)
                                        .withValues(alpha: isDark ? .2 : .12),
                                    const Color(0xFF16A34A)
                                        .withValues(alpha: isDark ? .1 : .05),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFF16A34A)
                                      .withValues(alpha: .2),
                                ),
                              ),
                              child: const Icon(
                                Icons.eco_rounded,
                                color: Color(0xFF16A34A),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                campaignName ?? '',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF16A34A)
                                    .withValues(alpha: isDark ? .15 : .08),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isArabic
                                    ? Icons.arrow_back_ios_rounded
                                    : Icons.arrow_forward_ios_rounded,
                                size: 12,
                                color: const Color(0xFF16A34A),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // ── Cancel Button ──
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                4,
                16,
                16 + MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: GestureDetector(
                onTap: () => Navigator.pop(ctx),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? scheme.surfaceContainerHighest
                        : scheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(
                        alpha: isDark ? .4 : .6,
                      ),
                    ),
                  ),
                  child: Text(
                    Translations.get('common.cancel', isArabic ? 'ar' : 'en'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

Future<void> _proceedWithCampaign(
  dynamic campaignId, {
  String? binTagId,
  String? userRole,
  required BuildContext context,
  required WidgetRef ref,
}) async {
  final language = ref.read(languageProvider.notifier);
  if (campaignId == null) return;

  final confirmed = await DialogUtils.showConfirmation(
    context,
    language.t('common.confirmText'),
  );
  if (confirmed != true) return;

  ref
      .read(manjamiProvider.notifier)
      .submitRequest(
        ref: ref,
        campaignId: campaignId,
        binTagId: binTagId,
        userRole: userRole,
      );
}

// ═════════════════════════════════════════════════════════════════════
// ── Error State
// ═════════════════════════════════════════════════════════════════════
Widget buildErrorState(bool isArabic, WidgetRef ref) {
  final state = ref.watch(manjamiProvider);
  final scheme = Theme.of(ref.context).colorScheme;
  final isDark = Theme.of(ref.context).brightness == Brightness.dark;

  final errorMessage = state.error ?? '';
  final isNetworkError =
      !state.hasInternet ||
      errorMessage.toLowerCase().contains('internet') ||
      errorMessage.toLowerCase().contains('network') ||
      errorMessage.toLowerCase().contains('اتصال');

  return ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(20),
    children: [
      const SizedBox(height: 50),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? .3 : .04),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            // ── Error Icon ──
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: isNetworkError
                      ? [
                          const Color(0xFFEF4444)
                              .withValues(alpha: isDark ? .2 : .15),
                          const Color(0xFFEF4444)
                              .withValues(alpha: isDark ? .1 : .06),
                        ]
                      : [
                          const Color(0xFFF59E0B)
                              .withValues(alpha: isDark ? .2 : .15),
                          const Color(0xFFF59E0B)
                              .withValues(alpha: isDark ? .1 : .06),
                        ],
                ),
              ),
              child: Icon(
                isNetworkError
                    ? Icons.wifi_off_rounded
                    : Icons.error_outline_rounded,
                size: 42,
                color: isNetworkError
                    ? const Color(0xFFEF4444)
                    : const Color(0xFFF59E0B),
              ),
            ),

            const SizedBox(height: 24),

            Text(
              Translations.get(
                isNetworkError ? 'manjami.noConnection' : 'common.oops',
                isArabic ? 'ar' : 'en',
              ),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
                letterSpacing: -0.5,
              ),
            ),

            const SizedBox(height: 10),

            Text(
              errorMessage.isEmpty
                  ? Translations.get(
                      'report.unexpectedError',
                      isArabic ? 'ar' : 'en',
                    )
                  : errorMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: scheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 32),

            // ── Retry Button ──
            GestureDetector(
              onTap: () => ref.read(manjamiProvider.notifier).init(),
              child: Container(
                width: double.infinity,
                height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kGradStart, kGradMiddle, kGradEnd],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: kGradMiddle.withValues(alpha: .3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.refresh_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      Translations.get(
                        'manjami.tryAgain',
                        isArabic ? 'ar' : 'en',
                      ),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

// ═════════════════════════════════════════════════════════════════════
// ── Content State
// ═════════════════════════════════════════════════════════════════════
Widget buildContentState(
  bool isArabic,
  BuildContext context,
  WidgetRef ref,
  String userID,
) {
  final state = ref.watch(manjamiProvider);
  final binResponse = state.data;
  final loginRole = binResponse?.loginRole;

  final emp =
      (binResponse?.empBinDetails != null &&
          binResponse!.empBinDetails!.isNotEmpty)
      ? binResponse.empBinDetails!.first
      : null;

  if (loginRole == "Employee") {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        if (emp != null)
          _buildModernProfileCard(
            context,
            isArabic,
            emp,
            true,
            ref.watch(userProvider)?.picture ?? '',
          )
        else
          _buildEmptyPlaceholder(isArabic, 'employee', context),

        const SizedBox(height: 14),

        _buildModernActionButtons(
          isArabic,
          binTagId: emp?.binTagId,
          binId: emp?.binId,
          userRole: binResponse?.loginRole,
          userId: userID,
          context: context,
          ref: ref,
          binResponse: binResponse,
          onProceedCampaign: (campaignId, binTagId, userRole) {
            _proceedWithCampaign(
              campaignId,
              binTagId: binTagId,
              userRole: userRole,
              context: context,
              ref: ref,
            );
          },
        ),

        const SizedBox(height: 14),

        if (emp != null) buildEmployeeStatistics(isArabic, emp, ref),

        const SizedBox(height: 20),
      ],
    );
  }

  if (loginRole == "Schools" || loginRole == "Govt" || loginRole == "Hotels") {
    final buildingList = binResponse?.buildingDetails;
    final building = (buildingList != null && buildingList.isNotEmpty)
        ? buildingList.first
        : null;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        if (building != null)
          _buildModernBuildingCard(context, isArabic, building)
        else
          _buildEmptyPlaceholder(isArabic, 'building', context),

        const SizedBox(height: 14),

        _buildModernActionButtons(
          isArabic,
          binTagId: building?.binTagId,
          binId: building?.binId,
          userRole: binResponse?.loginRole,
          userId: userID,
          context: context,
          ref: ref,
          binResponse: binResponse,
          onProceedCampaign: (campaignId, binTagId, userRole) {
            _proceedWithCampaign(
              campaignId,
              binTagId: binTagId,
              userRole: userRole,
              context: context,
              ref: ref,
            );
          },
        ),

        const SizedBox(height: 14),

        if (building != null) _buildBuildingStatistics(isArabic, building, ref),

        const SizedBox(height: 20),
      ],
    );
  }

  return ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(16),
    children: [_buildEmptyPlaceholder(isArabic, 'data', context)],
  );
}

Widget _buildEmptyPlaceholder(
  bool isArabic,
  String type,
  BuildContext context,
) {
  final scheme = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  final Map<String, Map<String, String>> messages = {
    'employee': {'ar': 'لا توجد بيانات موظف', 'en': 'No employee data found'},
    'building': {'ar': 'لا توجد بيانات مبنى', 'en': 'No building data found'},
    'data': {'ar': 'لا توجد بيانات', 'en': 'No data available'},
  };
  final msg = messages[type] ?? messages['data']!;

  return Container(
    margin: const EdgeInsets.only(top: 40),
    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
    decoration: BoxDecoration(
      color: isDark
          ? scheme.surfaceContainerHigh
          : scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
      ),
    ),
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.inbox_rounded,
            size: 40,
            color: scheme.onSurfaceVariant.withValues(alpha: .4),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          isArabic ? msg['ar']! : msg['en']!,
          style: TextStyle(
            fontSize: 14,
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

// ═════════════════════════════════════════════════════════════════════
// ── Profile Card (Employee)
// ═════════════════════════════════════════════════════════════════════
Widget _buildModernProfileCard(
  BuildContext context,
  bool isArabic,
  EmpBinDetails emp,
  bool isEmployee,
  String? userPicture,
) {
  final scheme = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return Container(
    decoration: BoxDecoration(
      color: isDark
          ? scheme.surfaceContainerHigh
          : scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(
        color: scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? .3 : .04),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned(
          top: -25,
          right: -25,
          child: Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kGradStart.withValues(alpha: isDark ? .08 : .04),
            ),
          ),
        ),
        Positioned(
          bottom: -15,
          left: -15,
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kGold.withValues(alpha: isDark ? .06 : .03),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                  _buildAvatar(
                    context: context,
                    userPicture: userPicture,
                    fallbackIcon: Icons.person_rounded,
                    size: 72,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          emp.nameEn ??
                              Translations.get(
                                'manjami.notAvailable',
                                isArabic ? 'ar' : 'en',
                              ),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                            letterSpacing: -0.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _buildBadge(
                              context: context,
                              label: Translations.get(
                                'manjami.employee',
                                isArabic ? 'ar' : 'en',
                              ),
                              color: kGradStart,
                              outlined: true,
                            ),
                            const SizedBox(width: 6),
                            _buildBadge(
                              context: context,
                              label: Translations.get(
                                'manjami.active',
                                isArabic ? 'ar' : 'en',
                              ),
                              color: const Color(0xFF16A34A),
                              outlined: false,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Divider(
                color: scheme.outlineVariant.withValues(
                  alpha: isDark ? .3 : .5,
                ),
                height: 1,
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _buildInfoTile(
                      context: context,
                      icon: Icons.inventory_2_rounded,
                      label: Translations.get(
                        'manjami.binId',
                        isArabic ? 'ar' : 'en',
                      ),
                      value: emp.binId ?? '--',
                      color: kGradStart,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildInfoTile(
                      context: context,
                      icon: Icons.qr_code_2_rounded,
                      label: Translations.get(
                        'manjami.tagId',
                        isArabic ? 'ar' : 'en',
                      ),
                      value: emp.binTagId ?? '--',
                      color: kGold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

// ═════════════════════════════════════════════════════════════════════
// ── Building Card
// ═════════════════════════════════════════════════════════════════════
Widget _buildModernBuildingCard(
  BuildContext context,
  bool isArabic,
  BuildingDetails building,
) {
  final scheme = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return Container(
    decoration: BoxDecoration(
      color: isDark
          ? scheme.surfaceContainerHigh
          : scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(
        color: scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? .3 : .04),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned(
          top: -25,
          right: -25,
          child: Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kGradStart.withValues(alpha: isDark ? .08 : .04),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                  _buildAvatar(
                    context: context,
                    fallbackIcon: Icons.business_rounded,
                    size: 72,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isArabic
                              ? (building.nameAr ??
                                    Translations.get(
                                      'service.notAvailable',
                                      'ar',
                                    ))
                              : (building.nameEn ??
                                    Translations.get(
                                      'service.notAvailable',
                                      'en',
                                    )),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                            letterSpacing: -0.3,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _buildBadge(
                              context: context,
                              label: Translations.get(
                                'manjami.organization',
                                isArabic ? 'ar' : 'en',
                              ),
                              color: kGradStart,
                              outlined: true,
                              icon: Icons.business_center_rounded,
                            ),
                            const SizedBox(width: 6),
                            _buildBadge(
                              context: context,
                              label: Translations.get(
                                'manjami.active',
                                isArabic ? 'ar' : 'en',
                              ),
                              color: const Color(0xFF16A34A),
                              outlined: false,
                              showDot: true,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Divider(
                color: scheme.outlineVariant.withValues(
                  alpha: isDark ? .3 : .5,
                ),
                height: 1,
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _buildInfoTile(
                      context: context,
                      icon: Icons.inventory_2_rounded,
                      label: Translations.get(
                        'manjami.binId',
                        isArabic ? 'ar' : 'en',
                      ),
                      value: building.binId ?? '--',
                      color: kGradStart,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildInfoTile(
                      context: context,
                      icon: Icons.qr_code_2_rounded,
                      label: Translations.get(
                        'manjami.tagId',
                        isArabic ? 'ar' : 'en',
                      ),
                      value: building.binTagId ?? '--',
                      color: kGold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

// ═════════════════════════════════════════════════════════════════════
// ── Shared UI Components
// ═════════════════════════════════════════════════════════════════════
Widget _buildAvatar({
  required BuildContext context,
  String? userPicture,
  required IconData fallbackIcon,
  double size = 72,
}) {
  final scheme = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return Stack(
    children: [
      Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [kGradStart, kGradEnd]),
          borderRadius: BorderRadius.circular(size * 0.25),
          boxShadow: [
            BoxShadow(
              color: kGradMiddle.withValues(alpha: .25),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.25),
          child: (userPicture != null && userPicture.isNotEmpty)
              ? Builder(
                  builder: (context) {
                    try {
                      final base64Str = userPicture.contains(',')
                          ? userPicture.split(',').last
                          : userPicture;
                      final bytes = base64Decode(base64Str);
                      return Image.memory(bytes, fit: BoxFit.cover);
                    } catch (_) {
                      return Icon(
                        fallbackIcon,
                        size: size * 0.5,
                        color: Colors.white,
                      );
                    }
                  },
                )
              : Icon(fallbackIcon, size: size * 0.5, color: Colors.white),
        ),
      ),
      Positioned(
        bottom: 0,
        right: 0,
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [kGold, Color(0xFFF59E0B)]),
            shape: BoxShape.circle,
            border: Border.all(color: scheme.surface, width: 2),
          ),
          child: const Icon(
            Icons.verified_rounded,
            size: 12,
            color: Colors.white,
          ),
        ),
      ),
    ],
  );
}

Widget _buildBadge({
  required BuildContext context,
  required String label,
  required Color color,
  bool outlined = false,
  IconData? icon,
  bool showDot = false,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: outlined
          ? Colors.transparent
          : color.withValues(alpha: isDark ? .15 : .1),
      borderRadius: BorderRadius.circular(8),
      border: outlined ? Border.all(color: color.withValues(alpha: .3)) : null,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
        ],
        if (showDot) ...[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
        ],
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    ),
  );
}

Widget _buildInfoTile({
  required BuildContext context,
  required IconData icon,
  required String label,
  required String value,
  required Color color,
}) {
  final scheme = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color.withValues(alpha: isDark ? .12 : .06),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: color.withValues(alpha: isDark ? .2 : .1)),
    ),
    child: Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: color.withValues(alpha: .8),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: scheme.onSurface,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
  );
}

// ═════════════════════════════════════════════════════════════════════
// ── Subscription Helper
// ═════════════════════════════════════════════════════════════════════
List<dynamic>? getSubscriptionList(ManjamiBinResponse binResponse) {
  final subscriptions = <dynamic>[];

  if (binResponse.empBinDetails != null &&
      binResponse.empBinDetails!.isNotEmpty) {
    final emp = binResponse.empBinDetails!.first;
    if (emp.subscriptions != null && emp.subscriptions!.isNotEmpty) {
      subscriptions.addAll(emp.subscriptions!);
    }
  }

  if (binResponse.buildingDetails != null &&
      binResponse.buildingDetails!.isNotEmpty) {
    final building = binResponse.buildingDetails!.first;
    if (building.subscriptions != null && building.subscriptions!.isNotEmpty) {
      subscriptions.addAll(building.subscriptions!);
    }
  }

  if (subscriptions.isEmpty) return null;

  final uniqueSubscriptions = <dynamic>[];
  final seenCampaigns = <dynamic>{};
  for (var sub in subscriptions) {
    final id = sub['Capaign'];
    if (id != null && !seenCampaigns.contains(id)) {
      seenCampaigns.add(id);
      uniqueSubscriptions.add(sub);
    }
  }
  return uniqueSubscriptions;
}

// ═════════════════════════════════════════════════════════════════════
// ── Employee Statistics
// ═════════════════════════════════════════════════════════════════════
Widget buildEmployeeStatistics(
  bool isArabic,
  EmpBinDetails emp,
  WidgetRef ref,
) {
  final scheme = Theme.of(ref.context).colorScheme;
  final language = ref.watch(languageProvider.notifier);

  final cal = calculateEmployeeStats(
    EmployeeStats(
      totalCollection: emp.totalCollection ?? 0,
      lastReqCollection: emp.totalCollection ?? 0,
      totalRequest: 0,
      lastReqDate: null,
      totalHoursConsumed: emp.totalHoursConsumed ?? 0,
    ),
  );

  final consumedDays = cal["consumedDays"] as int;
  final consumedHours = cal["consumedHours"] as double;

  return _buildStatsCard(
    context: ref.context,
    title: Translations.get('manjami.collectionStats', isArabic ? 'ar' : 'en'),
    icon: Icons.bar_chart_rounded,
    children: [
      _buildStatRow(
        context: ref.context,
        icon: Icons.inventory_2_rounded,
        label: language.t('manjami.totalCollections'),
        value: "${emp.totalCollection?.toStringAsFixed(1) ?? '0.0'} KG",
        color: kGradStart,
      ),
      _buildStatRow(
        context: ref.context,
        icon: Icons.receipt_long_rounded,
        label: language.t('manjami.totalRequests'),
        value: emp.totalRequest?.toString() ?? '0',
        color: const Color(0xFF2563EB),
      ),
      _buildStatRow(
        context: ref.context,
        icon: Icons.scale_rounded,
        label: language.t('manjami.lastReqCollection'),
        value: "${emp.lastReqCollection?.toString() ?? '0.0'} KG",
        color: kGold,
      ),
      _buildStatRow(
        context: ref.context,
        icon: Icons.calendar_today_rounded,
        label: language.t('manjami.lastReqDate'),
        value: emp.lastReqDate ?? "N/A",
        color: const Color(0xFFDC2626),
      ),
      _buildStatRow(
        context: ref.context,
        icon: Icons.confirmation_num_rounded,
        label: language.t('manjami.lastReqRefNo'),
        value: emp.lastReqRefNo ?? "--",
        color: scheme.onSurfaceVariant,
      ),
      _buildStatRow(
        context: ref.context,
        icon: Icons.access_time_rounded,
        label: language.t('manjami.consumedDays'),
        value:
            "$consumedDays${Translations.get('manjami.dayShort', isArabic ? 'ar' : 'en')} ${consumedHours.toStringAsFixed(0)}${Translations.get('manjami.hourShort', isArabic ? 'ar' : 'en')}",
        color: kGradStart,
        isLast: true,
      ),
    ],
  );
}

// ═════════════════════════════════════════════════════════════════════
// ── Building Statistics
// ═════════════════════════════════════════════════════════════════════
Widget _buildBuildingStatistics(
  bool isArabic,
  BuildingDetails building,
  WidgetRef ref,
) {
  final language = ref.watch(languageProvider.notifier);
  final points = (building.totalCollection ?? 0) / 5;

  return _buildStatsCard(
    context: ref.context,
    title: Translations.get('manjami.collectionStats', isArabic ? 'ar' : 'en'),
    icon: Icons.bar_chart_rounded,
    children: [
      _buildStatRow(
        context: ref.context,
        icon: Icons.inventory_2_rounded,
        label: language.t('manjami.totalCollections'),
        value: "${building.totalCollection?.toStringAsFixed(1) ?? '0.0'} KG",
        color: kGradStart,
      ),
      _buildStatRow(
        context: ref.context,
        icon: Icons.stars_rounded,
        label: Translations.get('manjami.pointsLabel', isArabic ? 'ar' : 'en'),
        value:
            "${points.toStringAsFixed(1)} ${Translations.get('manjami.pts', isArabic ? 'ar' : 'en')}",
        color: kGold,
      ),
      _buildStatRow(
        context: ref.context,
        icon: Icons.receipt_long_rounded,
        label: language.t('manjami.totalRequests'),
        value: building.totalRequest?.toString() ?? '0',
        color: const Color(0xFF2563EB),
      ),
      _buildStatRow(
        context: ref.context,
        icon: Icons.scale_rounded,
        label: language.t('manjami.lastReqCollection'),
        value: "${building.lastReqCollection?.toString() ?? '0.0'} KG",
        color: kGradStart,
      ),
      _buildStatRow(
        context: ref.context,
        icon: Icons.calendar_today_rounded,
        label: language.t('manjami.lastReqDate'),
        value: building.lastReqDate ?? "N/A",
        color: const Color(0xFFDC2626),
      ),
      _buildStatRow(
        context: ref.context,
        icon: Icons.confirmation_num_rounded,
        label: language.t('manjami.lastReqRefNo'),
        value: building.lastReqRefNo ?? "--",
        color: const Color(0xFF6B7280),
        isLast: true,
      ),
    ],
  );
}

// ═════════════════════════════════════════════════════════════════════
// ── Stats Card Shell
// ═════════════════════════════════════════════════════════════════════
Widget _buildStatsCard({
  required BuildContext context,
  required String title,
  required IconData icon,
  required List<Widget> children,
}) {
  final scheme = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return Container(
    decoration: BoxDecoration(
      color: isDark
          ? scheme.surfaceContainerHigh
          : scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? .3 : .04),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      children: [
        // ── Header ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                kGradStart.withValues(alpha: isDark ? .2 : .08),
                kGradEnd.withValues(alpha: isDark ? .1 : .03),
              ],
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kGradStart, kGradEnd],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: kGradMiddle.withValues(alpha: .3),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 14),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(children: children),
        ),
      ],
    ),
  );
}

Widget _buildStatRow({
  required BuildContext context,
  required IconData icon,
  required String label,
  required String value,
  required Color color,
  bool isLast = false,
}) {
  final scheme = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: isDark ? .18 : .08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 14),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
      if (!isLast)
        Container(
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.transparent,
                scheme.outlineVariant.withValues(alpha: isDark ? .3 : .5),
                Colors.transparent,
              ],
            ),
          ),
        ),
    ],
  );
}

// ═════════════════════════════════════════════════════════════════════
// ── Action Buttons
// ═════════════════════════════════════════════════════════════════════
Widget _buildModernActionButtons(
  bool isArabic, {
  String? binTagId,
  String? binId,
  String? userRole,
  required String userId,
  required BuildContext context,
  required WidgetRef ref,
  required ManjamiBinResponse? binResponse,
  required void Function(dynamic campaignId, String? binTagId, String? userRole)
  onProceedCampaign,
}) {
  final scheme = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  final state = ref.watch(manjamiProvider);
  final user = state.user;
  if (user == null) return const SizedBox();

  final emp = (binResponse?.empBinDetails?.isNotEmpty ?? false)
      ? binResponse!.empBinDetails!.first
      : null;

  final cal = calculateEmployeeStats(
    EmployeeStats(
      totalCollection: emp?.totalCollection ?? 0.0,
      lastReqCollection: emp?.totalCollection ?? 0.0,
      totalRequest: 0,
      lastReqDate: null,
      totalHoursConsumed: emp?.totalHoursConsumed ?? 0.0,
    ),
  );

  final remainingDays = cal["remainingDays"] as int;
  final remainingHours = cal["remainingHours"] as double;
  final consumedDays = cal["consumedDays"] as int;
  final consumedHours = cal["consumedHours"] as double;

  final building =
      (binResponse?.buildingDetails != null &&
          binResponse!.buildingDetails!.isNotEmpty)
      ? binResponse.buildingDetails!.first
      : null;
  final points = (building?.totalCollection ?? 0) / 5;

  final actions = <_ActionItem>[
    _ActionItem(
      icon: Icons.location_on_rounded,
      titleEn: 'Update Location',
      titleAr: 'تحديث الموقع',
      subtitleEn: 'Update collection point',
      subtitleAr: 'تحديث موقع الجمع',
      color: const Color(0xFFEF4444),
      onTap: () {
        GoRouter.of(context).pushNamed(
          'updateLocation',
          extra: {'binTagId': binTagId, 'binId': binId, 'userID': userId},
        );
      },
    ),
    _ActionItem(
      icon: Icons.card_giftcard_rounded,
      titleEn: 'Reward Inquiry',
      titleAr: 'استعلام المكافأة',
      subtitleEn: 'Check your rewards',
      subtitleAr: 'تحقق من المكافآت',
      color: const Color(0xFFF59E0B),
      onTap: () {
        final loginRole = binResponse!.loginRole;
        if (loginRole == 'Employee') {
          context.push(
            '/more/absence-management',
            extra: {
              'remainingDays': remainingDays,
              'remainingHours': remainingHours,
              'consumedDays': consumedDays,
              'consumedHours': consumedHours,
              'financeNo': emp!.finance!,
            },
          );
        } else {
          if (building != null && building.id != null) {
            context.pushNamed(
              'pointsManagement',
              extra: {
                'totalPoints': points,
                'username': user.fullNameEn,
                'userType': user.customerType,
                'userMobile': user.mobile,
                'userId': building.id!,
              },
            );
          }
        }
      },
    ),
    _ActionItem(
      icon: Icons.event_note_rounded,
      titleEn: 'Leave Requests',
      titleAr: 'طلبات الإجازات',
      subtitleEn: 'View all leave requests',
      subtitleAr: 'عرض جميع طلبات الإجازة',
      color: const Color(0xFF8B5CF6),
      onTap: () {
        GoRouter.of(context).pushNamed(
          'leaveRequestsManjami',
          extra: {'userId': emp!.encryptedFinanceNo!},
        );
      },
    ),
    _ActionItem(
      icon: Icons.local_shipping_rounded,
      titleEn: 'Submit Request',
      titleAr: 'طلب تجميع',
      subtitleEn: 'New collection request',
      subtitleAr: 'طلب جديد للتجميع',
      color: const Color(0xFF16A34A),
      onTap: () {
        final subscriptions = getSubscriptionList(binResponse!);
        if (subscriptions == null || subscriptions.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      Icons.error_outline_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      Translations.get(
                        'manjami.noActiveSubscription',
                        isArabic ? 'ar' : 'en',
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              backgroundColor: const Color(0xFFDC2626),
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.all(16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          );
          return;
        }

        final uniqueSubscriptions = {
          for (var sub in subscriptions)
            if (sub['Capaign'] != null) sub['Capaign']: sub,
        }.values.toList();

        if (uniqueSubscriptions.length == 1) {
          final campaignId = uniqueSubscriptions.first['Capaign'];
          if (campaignId == null) return;
          onProceedCampaign(campaignId, binTagId, userRole);
          return;
        }

        _showCampaignSelectionDialog(
          uniqueSubscriptions,
          binTagId,
          userRole,
          context,
          ref,
        );
      },
    ),
  ];

  return Container(
    decoration: BoxDecoration(
      color: isDark
          ? scheme.surfaceContainerHigh
          : scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? .3 : .04),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      children: [
        // ── Header ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                kGradStart.withValues(alpha: isDark ? .15 : .06),
                kGradEnd.withValues(alpha: isDark ? .08 : .02),
              ],
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kGradStart, kGradEnd],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: kGradMiddle.withValues(alpha: .3),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.touch_app_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                Translations.get(
                  'manjami.quickActions',
                  isArabic ? 'ar' : 'en',
                ),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),

        // ── Action Items ──
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
          child: Column(
            children: actions.asMap().entries.map((entry) {
              final index = entry.key;
              final action = entry.value;
              final isLast = index == actions.length - 1;

              return Column(
                children: [
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: action.onTap,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 6,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: action.color.withValues(
                                  alpha: isDark ? .2 : .08,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                action.icon,
                                color: action.color,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isArabic ? action.titleAr : action.titleEn,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    isArabic
                                        ? action.subtitleAr
                                        : action.subtitleEn,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: action.color.withValues(
                                  alpha: isDark ? .15 : .08,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isArabic
                                    ? Icons.arrow_back_ios_rounded
                                    : Icons.arrow_forward_ios_rounded,
                                color: action.color,
                                size: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (!isLast)
                    Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            scheme.outlineVariant.withValues(
                              alpha: isDark ? .3 : .5,
                            ),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    ),
  );
}

// ═════════════════════════════════════════════════════════════════════
// ── Action Item Model
// ═════════════════════════════════════════════════════════════════════
class _ActionItem {
  final IconData icon;
  final String titleEn;
  final String titleAr;
  final String subtitleEn;
  final String subtitleAr;
  final Color color;
  final VoidCallback onTap;

  const _ActionItem({
    required this.icon,
    required this.titleEn,
    required this.titleAr,
    required this.subtitleEn,
    required this.subtitleAr,
    required this.color,
    required this.onTap,
  });
}
