import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/thinkgreen/update_location_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:smartfujairah/widgets/thinkgreen/update_location_widgets.dart';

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
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      opacity: _visible ? 1.0 : 0.0,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
        offset: _visible ? Offset.zero : const Offset(0, 0.08),
        child: widget.child,
      ),
    );
  }
}

class UpdateLocationScreen extends ConsumerWidget {
  final String? binId;
  final String? binTagId;
  final String? userID;

  const UpdateLocationScreen({
    super.key,
    required this.binId,
    required this.binTagId,
    required this.userID,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(updateLocationProvider);
    final notifier = ref.read(updateLocationProvider.notifier);
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.read(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('updateLocation.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('updateLocation.category'),
              icon: Icons.location_on_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: () => context.pop(),
            ),

            // Refresh location button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: notifier.getCurrentLocation,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [kGradStart, kGradMiddle, kGradEnd],
                        ),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: kGradMiddle.withValues(alpha: .3),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            state.isLoadingLocation
                                ? Icons.hourglass_empty_rounded
                                : Icons.my_location_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            t.t('updateLocation.refreshLocation'),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: state.isLoadingLocation
                  ? _buildLoadingState(t, scheme)
                  : _buildContentState(
                      context,
                      isArabic,
                      t,
                      state,
                      notifier,
                      scheme,
                      isDark,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── TOGGLE CARD ──────────────────────────────────────────
  Widget _buildToggleCard(
    bool isArabic,
    LanguageNotifier t,
    UpdateLocationState state,
    UpdateLocationNotifier notifier,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kGradStart, kGradEnd]),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: kGradMiddle.withValues(alpha: .3),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(Icons.map_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.t('updateLocation.selectFromMap'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  t.t('updateLocation.selectFromMapDesc'),
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: state.isSelectFromMap,
            onChanged: (_) => notifier.toggleMapMode(),
            activeThumbColor: kGradStart,
            activeTrackColor: kGradStart.withValues(alpha: .3),
          ),
        ],
      ),
    );
  }

  // ─── SUBMIT BUTTON ────────────────────────────────────────
  Widget _buildSubmitButton(
    bool isArabic,
    LanguageNotifier t,
    UpdateLocationState state,
    UpdateLocationNotifier notifier,
    BuildContext context,
    ColorScheme scheme,
    bool isDark,
  ) {
    final location = notifier.activeLocation;
    final isDisabled = location == null || state.isSubmitting;

    return GestureDetector(
      onTap: isDisabled
          ? null
          : () async {
              final confirm = await DialogUtils.showConfirmation(
                context,
                t.t('updateLocation.confirmMessage'),
                title: t.t('updateLocation.confirmTitle'),
                confirmText: t.t('updateLocation.update'),
                cancelText: t.t('updateLocation.cancel'),
              );
              if (confirm != true) return;

              await notifier.submit(
                context: context,
                binTagId: binTagId!,
                userID: userID!,
                isArabic: isArabic,
              );
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: isDisabled
              ? null
              : const LinearGradient(
                  colors: [kGradStart, kGradMiddle, kGradEnd],
                ),
          color: isDisabled
              ? scheme.outlineVariant.withValues(alpha: .3)
              : null,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isDisabled
              ? null
              : [
                  BoxShadow(
                    color: kGradMiddle.withValues(alpha: .35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Center(
          child: state.isSubmitting
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.5,
                  ),
                )
              : Text(
                  t.t('updateLocation.update'),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: isDisabled ? scheme.onSurfaceVariant : Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
        ),
      ),
    );
  }

  // ─── LOADING STATE ────────────────────────────────────────
  Widget _buildLoadingState(LanguageNotifier t, ColorScheme scheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: kGradMiddle, strokeWidth: 3),
          const SizedBox(height: 20),
          Text(
            t.t('updateLocation.gettingLocation'),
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

  // ─── COORDINATES CARD ─────────────────────────────────────
  Widget _buildCoordinatesCard(
    bool isArabic,
    LanguageNotifier t,
    UpdateLocationState state,
    UpdateLocationNotifier notifier,
    ColorScheme scheme,
    bool isDark,
  ) {
    final location = notifier.activeLocation;

    return Container(
      padding: const EdgeInsets.all(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF8B5CF6).withValues(alpha: .15),
                      const Color(0xFF8B5CF6).withValues(alpha: .05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFF8B5CF6).withValues(alpha: .2),
                  ),
                ),
                child: const Icon(
                  Icons.pin_drop_rounded,
                  color: Color(0xFF8B5CF6),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                t.t('updateLocation.coordinates'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (location != null) ...[
            _buildCoordinateRow(
              label: t.t('updateLocation.latitude'),
              value: location.latitude.toStringAsFixed(6),
              icon: Icons.south_rounded,
              scheme: scheme,
              isDark: isDark,
            ),
            const SizedBox(height: 10),
            _buildCoordinateRow(
              label: t.t('updateLocation.longitude'),
              value: location.longitude.toStringAsFixed(6),
              icon: Icons.east_rounded,
              scheme: scheme,
              isDark: isDark,
            ),
          ] else
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  t.t('updateLocation.noLocation'),
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCoordinateRow({
    required String label,
    required String value,
    required IconData icon,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest
            : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF8B5CF6), size: 16),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  // ─── CONTENT STATE ────────────────────────────────────────
  Widget _buildContentState(
    BuildContext context,
    bool isArabic,
    LanguageNotifier t,
    UpdateLocationState state,
    UpdateLocationNotifier notifier,
    ColorScheme scheme,
    bool isDark,
  ) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        children: [
          _FadeInItem(
            delay: 0,
            child: _buildToggleCard(
              isArabic,
              t,
              state,
              notifier,
              scheme,
              isDark,
            ),
          ),
          const SizedBox(height: 14),
          _FadeInItem(
            delay: 100,
            child: state.isSelectFromMap
                ? buildMapCard(isArabic, state, notifier)
                : buildCurrentLocationCard(isArabic, state),
          ),
          const SizedBox(height: 14),
          if (binTagId != null) ...[
            _FadeInItem(
              delay: 200,
              child: buildBinInfoCard(isArabic, binTagId),
            ),
            const SizedBox(height: 14),
          ],
          _FadeInItem(
            delay: 300,
            child: _buildCoordinatesCard(
              isArabic,
              t,
              state,
              notifier,
              scheme,
              isDark,
            ),
          ),
          const SizedBox(height: 20),
          _FadeInItem(
            delay: 400,
            child: _buildSubmitButton(
              isArabic,
              t,
              state,
              notifier,
              context,
              scheme,
              isDark,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── HEADER ACTION HELPER ─────────────────────────────────
class _HeaderAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final ColorScheme scheme;
  final bool isDark;

  const _HeaderAction({
    required this.icon,
    required this.onTap,
    required this.scheme,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}
