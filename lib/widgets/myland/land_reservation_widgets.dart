import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/models/plot_model.dart';
import 'package:smartfujairah/network/urls.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/myland/land_reservation_provider.dart';
import 'package:smartfujairah/screens/myland/kml_map_screen.dart';

import 'package:smartfujairah/providers/language_provider.dart';

Widget infoChip(String title, String value, Color color, BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return Chip(
    backgroundColor: isDark
        ? color.withValues(alpha: 0.15)
        : color.withValues(alpha: 0.10),
    side: BorderSide(
      color: color.withValues(alpha: isDark ? 0.4 : 0.25),
      width: 1,
    ),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    label: Text(
      "$title: $value",
      style: TextStyle(
        color: isDark ? Colors.white : color.withValues(alpha: 0.9),
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
      overflow: TextOverflow.ellipsis,
    ),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
  );
}

Widget infoRow(String title, String value, BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        /// TITLE
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: isDark ? Colors.grey[300] : Colors.grey[700],
            ),
          ),
        ),

        const SizedBox(width: 8),

        /// VALUE
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 13,
              color: scheme.onSurface,
            ),
          ),
        ),
      ],
    ),
  );
}

Widget buildGradientButton({
  required String label,
  required IconData icon,
  required Gradient gradient,
  required VoidCallback onTap,
  required BuildContext context,
  bool isLoading = false,
}) {
  final scheme = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return SizedBox(
    height: 48,
    child: Material(
      borderRadius: BorderRadius.circular(16),
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.12),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: isLoading ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                /// ICON
                Icon(icon, color: Colors.white, size: 20),

                const SizedBox(width: 6),

                /// LABEL
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),

                /// LOADING
                if (isLoading) ...[
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.white,
                      ),
                      strokeWidth: 2,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Widget buildTopButton({
  required IconData icon,
  required String label,
  required Color color,
  required BuildContext context,
  VoidCallback? onTap,
}) {
  final scheme = Theme.of(context).colorScheme;

  final isDark = Theme.of(context).brightness == Brightness.dark;

  return Expanded(
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              /// ICON
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDark ? 0.15 : 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 18),
              ),

              const SizedBox(width: 6),

              /// LABEL
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget buildPlotCard(
  UserPlot plot,
  Color statusColor,
  bool showActionButtons,
  String firstCoordinate,
  LandReservationNotifier notifier,
  bool isArabic,
  BuildContext context,
  WidgetRef ref,
  bool uploadFileButton,
) {
  final scheme = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        /// ================= MAIN CARD =================
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: scheme.surface,
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.grey.shade100,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
              if (!isDark)
                BoxShadow(
                  color: statusColor.withValues(alpha: 0.04),
                  blurRadius: 20,
                  spreadRadius: -2,
                  offset: const Offset(0, 8),
                ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// ── Status accent strip
              Container(
                height: 3,
                margin: const EdgeInsets.symmetric(horizontal: 24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      statusColor.withValues(alpha: 0.0),
                      statusColor.withValues(alpha: 0.6),
                      statusColor.withValues(alpha: 0.0),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(16, 32, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    /// HEADER ROW
                    Row(
                      children: [
                        /// Plot icon
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(
                              alpha: isDark ? 0.12 : 0.08,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.landscape_rounded,
                            size: 16,
                            color: statusColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Plot #${plot.plotNo}",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              if (plot.statusDate.isNotEmpty)
                                Text(
                                  plot.statusDate,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: scheme.onSurface.withValues(
                                      alpha: 0.45,
                                    ),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                            ],
                          ),
                        ),

                        /// Status badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(
                              alpha: isDark ? 0.15 : 0.10,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: statusColor.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: statusColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                plot.status,
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    /// REMARKS
                    if ((plot.remarks).isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        plot.remarks
                            .replaceAll("ReservationFinal Confirmation", "")
                            .trim(),
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurface.withValues(alpha: 0.6),
                          height: 1.4,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],

                    const SizedBox(height: 14),

                    /// CHIPS
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _plotInfoChip(
                          "Scheme",
                          plot.scheme,
                          Colors.teal,
                          isDark,
                        ),
                        _plotInfoChip(
                          "Block",
                          plot.blockCode,
                          Colors.deepOrange,
                          isDark,
                        ),
                        _plotInfoChip("Size", plot.size, Colors.indigo, isDark),
                        _plotInfoChip(
                          "Use",
                          plot.plotTypeName,
                          Colors.purple,
                          isDark,
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    /// INFO BOX
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.04)
                            : scheme.surfaceContainerHighest.withValues(
                                alpha: 0.5,
                              ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.06)
                              : Colors.grey.shade100,
                        ),
                      ),
                      child: Column(
                        children: [
                          _plotInfoRow(
                            Icons.confirmation_number_rounded,
                            Translations.get(
                              'land.reserveCode',
                              isArabic ? 'ar' : 'en',
                            ),
                            plot.reserveCode,
                            scheme,
                            isDark,
                          ),
                          Divider(
                            height: 12,
                            thickness: 0.5,
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.06)
                                : Colors.grey.shade200,
                          ),
                          _plotInfoRow(
                            Icons.calendar_today_rounded,
                            Translations.get(
                              'land.statusDate',
                              isArabic ? 'ar' : 'en',
                            ),
                            plot.statusDate,
                            scheme,
                            isDark,
                          ),
                          Divider(
                            height: 12,
                            thickness: 0.5,
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.06)
                                : Colors.grey.shade200,
                          ),
                          _plotInfoRow(
                            Icons.location_on_rounded,
                            Translations.get(
                              'land.coordinates',
                              isArabic ? 'ar' : 'en',
                            ),
                            firstCoordinate.isNotEmpty
                                ? firstCoordinate
                                : "N/A",
                            scheme,
                            isDark,
                          ),
                        ],
                      ),
                    ),

                    /// ACTION BUTTONS
                    if (showActionButtons) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: buildGradientButton(
                              label: Translations.get(
                                'land.purchase',
                                isArabic ? 'ar' : 'en',
                              ),
                              context: context,
                              icon: Icons.shopping_bag_outlined,
                              gradient: LinearGradient(
                                colors: [
                                  Colors.green.shade600,
                                  Colors.green.shade400,
                                ],
                              ),
                              onTap: () async {
                                await notifier.submitPurchaseRequest(
                                  context: context,
                                  plotID: plot.plotId,
                                  reserveCode: plot.reserveCode,
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: buildGradientButton(
                              label: Translations.get(
                                'common.cancel',
                                isArabic ? 'ar' : 'en',
                              ),
                              context: context,
                              icon: Icons.cancel_outlined,
                              gradient: LinearGradient(
                                colors: [
                                  Colors.red.shade500,
                                  Colors.red.shade400,
                                ],
                              ),
                              isLoading: notifier.state.isCanceling,
                              onTap: () async {
                                final user = await UserPreferences.getUser();
                                if (user != null) {
                                  await notifier.cancelReservation(
                                    context: context,
                                    plotID: plot.plotId,
                                    reserveCode: plot.reserveCode,
                                    username: user.username,
                                    password: user.password,
                                    userId: user.encryptedUserID,
                                    ref: ref,
                                  );
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),

        /// ================= TOP ACTION BAR =================
        Positioned(
          top: -20,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              height: 48,
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.grey.shade100,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.10),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  if (uploadFileButton) ...[
                    _topActionButton(
                      icon: Icons.upload_file_rounded,
                      label: Translations.get(
                        'land.upload',
                        isArabic ? 'ar' : 'en',
                      ),
                      color: Colors.blue,
                      scheme: scheme,
                      onTap: () {},
                    ),
                    _topBarDivider(isDark),
                    _topActionButton(
                      icon: Icons.history_rounded,
                      label: Translations.get(
                        'land.history',
                        isArabic ? 'ar' : 'en',
                      ),
                      color: Colors.orange,
                      scheme: scheme,
                      onTap: () =>
                          notifier.navigateToPlotHistory(context, plot),
                    ),
                  ] else ...[
                    _topActionButton(
                      icon: Icons.directions_rounded,
                      label: Translations.get(
                        'land.directions',
                        isArabic ? 'ar' : 'en',
                      ),
                      color: Colors.blue,
                      scheme: scheme,
                      onTap: firstCoordinate.isNotEmpty
                          ? () => notifier.navigateToDirections(
                              context,
                              plot.coordinates,
                            )
                          : null,
                    ),
                    _topBarDivider(isDark),
                    _topActionButton(
                      icon: Icons.map_rounded,
                      label: Translations.get(
                        'map.map',
                        isArabic ? 'ar' : 'en',
                      ),
                      color: Colors.green,
                      scheme: scheme,
                      onTap: () async {
                        final currentLang = ref
                            .read(landReservationProvider)
                            .currentLanguage;
                        final kmlPath = await Apis.lrsPlotViewOnMapService(
                          plot.schemeId,
                          plot.plotId,
                          currentLang,
                        );
                        if (kmlPath != null && kmlPath.isNotEmpty) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => KmlMapScreen(
                                kmlUrl: '$KMLFilePathBaseURL$kmlPath',
                                reservationCode: '',
                                simulator: false,
                              ),
                            ),
                          );
                        }
                      },
                    ),
                    _topBarDivider(isDark),
                    _topActionButton(
                      icon: Icons.history_rounded,
                      label: Translations.get(
                        'land.history',
                        isArabic ? 'ar' : 'en',
                      ),
                      color: Colors.orange,
                      scheme: scheme,
                      onTap: () =>
                          notifier.navigateToPlotHistory(context, plot),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

// ── Plot card helper: compact info chip ──
Widget _plotInfoChip(String title, String value, Color color, bool isDark) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: isDark ? 0.12 : 0.07),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withValues(alpha: isDark ? 0.25 : 0.12)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          "$title ",
          style: TextStyle(
            color: color.withValues(alpha: isDark ? 0.7 : 0.55),
            fontWeight: FontWeight.w500,
            fontSize: 10,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: isDark ? Colors.white.withValues(alpha: 0.85) : color,
            fontWeight: FontWeight.w700,
            fontSize: 11,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
  );
}

// ── Plot card helper: info row with icon ──
Widget _plotInfoRow(
  IconData icon,
  String title,
  String value,
  ColorScheme scheme,
  bool isDark,
) {
  return Row(
    children: [
      Icon(icon, size: 14, color: isDark ? Colors.grey[500] : Colors.grey[400]),
      const SizedBox(width: 8),
      Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 11,
          color: isDark ? Colors.grey[400] : Colors.grey[600],
        ),
      ),
      const Spacer(),
      Flexible(
        child: Text(
          value,
          textAlign: TextAlign.end,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 11,
            color: scheme.onSurface,
            letterSpacing: -0.1,
          ),
        ),
      ),
    ],
  );
}

// ── Plot card helper: top bar action button ──
Widget _topActionButton({
  required IconData icon,
  required String label,
  required Color color,
  required ColorScheme scheme,
  VoidCallback? onTap,
}) {
  final isDisabled = onTap == null;

  return Expanded(
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Opacity(
          opacity: isDisabled ? 0.4 : 1.0,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 16),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

// ── Plot card helper: vertical divider in top bar ──
Widget _topBarDivider(bool isDark) {
  return Container(
    width: 1,
    height: 20,
    color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.grey.shade200,
  );
}

// ================= INPUT =================

Widget buildFamilyCheckbox(
  LandReservationState state,
  WidgetRef ref,
  BuildContext context,
) {
  final scheme = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final languageState = ref.read(languageProvider);
  final isArabic = languageState.isRTL;
  return AnimatedContainer(
    duration: const Duration(milliseconds: 350),
    curve: Curves.easeOutCubic,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white,
      border: Border.all(
        color: state.showFamily
            ? scheme.primary.withValues(alpha: 0.5)
            : (isDark ? Colors.white12 : Colors.grey.shade200),
        width: state.showFamily ? 1.5 : 1,
      ),
      boxShadow: [
        if (!isDark)
          BoxShadow(
            color: state.showFamily
                ? scheme.primary.withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
      ],
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => ref.read(landReservationProvider.notifier).toggleFamily(),
      child: Row(
        children: [
          /// ICON
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: state.showFamily
                  ? scheme.primary.withValues(alpha: 0.12)
                  : (isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.grey.shade100),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.family_restroom_rounded,
              size: 22,
              color: state.showFamily
                  ? scheme.primary
                  : (isDark ? Colors.grey[400] : Colors.grey[500]),
            ),
          ),

          const SizedBox(width: 12),

          /// TEXT
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ref.read(languageProvider.notifier).t('_showFamily'),
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  Translations.get(
                    'land.showFamilyMembers',
                    isArabic ? 'ar' : 'en',
                  ),
                  style: TextStyle(
                    color: isDark ? Colors.grey[500] : Colors.grey[500],
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),

          /// TOGGLE
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Switch.adaptive(
              key: ValueKey(state.showFamily),
              value: state.showFamily,
              activeColor: scheme.primary,
              onChanged: (_) =>
                  ref.read(landReservationProvider.notifier).toggleFamily(),
            ),
          ),
        ],
      ),
    ),
  );
}
