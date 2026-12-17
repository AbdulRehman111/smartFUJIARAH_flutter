import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/providers/myland/land_reservation_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/widgets/executive_sliver_header.dart';
import 'package:smartfujairah/widgets/myland/land_reservation_widgets.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';

class LandManagementScreen extends ConsumerStatefulWidget {
  const LandManagementScreen({super.key});

  @override
  ConsumerState<LandManagementScreen> createState() =>
      _LandManagementScreenState();
}

class _LandManagementScreenState extends ConsumerState<LandManagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPlots());
  }

  Future<void> _loadPlots() async {
    final user = await UserPreferences.getUser();
    if (user == null || !mounted) return;
    final langState = ref.read(languageProvider);
    await ref
        .read(landReservationProvider.notifier)
        .refreshPlots(user.encryptedUserID, langState.languageCode);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(landReservationProvider);
    final notifier = ref.read(landReservationProvider.notifier);
    final languageState = ref.watch(languageProvider);
    final isArabic = languageState.isRTL;
    final t = ref.read(languageProvider.notifier);
    final plots = state.userPlots;
    final reserved = plots.where((p) => p.status == "RESERVED").length;
    final allocated = plots.where((p) => p.status != "RESERVED").length;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: CustomScrollView(
          slivers: [
            ExecutiveSliverHeader(
              title: t.t('landManagement.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('landManagement.category'),
              icon: Icons.home_work_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onLanguageTap: () async {
                await showLanguagePicker(context, ref);
                _loadPlots();
              },
              onBack: () => Navigator.pop(context),
            ),

            // Stats bar
            if (!state.isLoadingPlots && plots.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? scheme.surfaceContainerHigh
                          : scheme.surfaceContainerHighest.withValues(
                              alpha: .25,
                            ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: .3),
                      ),
                    ),
                    child: Row(
                      children: [
                        _miniStat(
                          Icons.layers_rounded,
                          '${plots.length}',
                          t.t('landManagement.totalPlots'),
                          kGradMiddle,
                          scheme,
                        ),
                        _divider(scheme),
                        _miniStat(
                          Icons.pending_rounded,
                          '$reserved',
                          t.t('landManagement.reserved'),
                          Colors.orange.shade700,
                          scheme,
                        ),
                        _divider(scheme),
                        _miniStat(
                          Icons.check_circle_rounded,
                          '$allocated',
                          t.t('landManagement.allocated'),
                          const Color(0xFF059669),
                          scheme,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Section header
            if (!state.isLoadingPlots && plots.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: kGradMiddle.withValues(
                            alpha: isDark ? .12 : .08,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.map_rounded,
                          color: kGradMiddle,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          t.t('landManagement.myPlots'),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: kGradMiddle.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${plots.length}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: kGradMiddle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Content
            if (state.isLoadingPlots)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildLoading(t, scheme),
              )
            else if (plots.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmpty(t, scheme),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((ctx, i) {
                    final plot = plots[i];
                    final isReserved = plot.status == "RESERVED";
                    final firstCoord = (plot.coordinates ?? '').isNotEmpty
                        ? plot.coordinates.split(' ').first
                        : '';
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: i < plots.length - 1 ? 10 : 0,
                      ),
                      child: buildPlotCard(
                        plot,
                        isReserved ? Colors.orange : Colors.green,
                        isReserved,
                        firstCoord,
                        notifier,
                        isArabic,
                        context,
                        ref,
                        true,
                      ),
                    );
                  }, childCount: plots.length),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _miniStat(
    IconData icon,
    String value,
    String label,
    Color color,
    ColorScheme scheme,
  ) {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 14, color: color),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: scheme.onSurface,
                  height: 1.1,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _divider(ColorScheme scheme) {
    return Container(
      width: 1,
      height: 28,
      color: scheme.outlineVariant.withValues(alpha: .4),
    );
  }

  Widget _buildLoading(LanguageNotifier t, ColorScheme scheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kGradMiddle.withValues(alpha: .08),
            ),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(
                color: kGradMiddle,
                strokeWidth: 2.5,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            t.t('landManagement.loading'),
            style: TextStyle(
              fontSize: 13,
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(LanguageNotifier t, ColorScheme scheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kGradMiddle.withValues(alpha: .08),
              ),
              child: const Icon(
                Icons.home_work_rounded,
                size: 40,
                color: kGradMiddle,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t.t('landManagement.noPlots'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                t.t('landManagement.noPlotsHint'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
