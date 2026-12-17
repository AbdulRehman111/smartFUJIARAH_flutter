import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/myland/plot_history_provider.dart';
import 'package:smartfujairah/widgets/myland/plot_history_timeline.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class PlotHistoryScreen extends ConsumerStatefulWidget {
  final String plotId;
  final String isArabic;

  const PlotHistoryScreen({
    super.key,
    required this.plotId,
    required this.isArabic,
  });

  @override
  ConsumerState<PlotHistoryScreen> createState() => _PlotHistoryScreenState();
}

class _PlotHistoryScreenState extends ConsumerState<PlotHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final user = await UserPreferences.getUser();
    if (user == null || !mounted) return;
    ref
        .read(plotHistoryProvider.notifier)
        .loadUserPlotsHistory(
          plotId: widget.plotId,
          userId: user.encryptedUserID,
          language: widget.isArabic,
        );
  }

  Future<void> _refresh() async {
    final user = await UserPreferences.getUser();
    if (user == null || !mounted) return;
    await ref
        .read(plotHistoryProvider.notifier)
        .refresh(
          plotId: widget.plotId,
          userId: user.encryptedUserID,
          language: widget.isArabic,
        );
  }

  bool get _isAr => widget.isArabic == 'ar';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(plotHistoryProvider);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.read(languageProvider.notifier);

    return Directionality(
      textDirection: _isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            // Header
            ExecutiveHeader(
              title: t.t('plotHistory.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('plotHistory.category'),
              icon: Icons.history_rounded,
              isArabic: _isAr,
              bottomWaveColor: scheme.surface,
              onBack: () => Navigator.pop(context),
            ),

            // Body
            Expanded(
              child: state.isLoading
                  ? _buildLoading(t, scheme)
                  : state.history.isEmpty
                  ? _buildEmpty(t, scheme)
                  : RefreshIndicator(
                      onRefresh: _refresh,
                      color: kGradMiddle,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                        children: [
                          // Info card
                          _buildInfoCard(
                            state.history.length,
                            t,
                            scheme,
                            isDark,
                          ),
                          const SizedBox(height: 16),

                          // Section header
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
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
                                    Icons.timeline_rounded,
                                    color: kGradMiddle,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    t.t('plotHistory.timeline'),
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
                                    '${state.history.length}',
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

                          // Timeline
                          PlotHistoryTimeline(
                            history: state.history,
                            isArabic: widget.isArabic,
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(
    int count,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kGradStart, kGradMiddle, kGradEnd],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.history_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.t('plotHistory.activityTimeline'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${t.t('plotHistory.plotId')}: ${widget.plotId}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: .55),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: .20)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.event_note_rounded,
                  size: 13,
                  color: Colors.white,
                ),
                const SizedBox(width: 5),
                Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
            t.t('plotHistory.loading'),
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
                Icons.history_toggle_off_rounded,
                size: 40,
                color: kGradMiddle,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t.t('plotHistory.noHistory'),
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
                t.t('plotHistory.noHistoryHint'),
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
