import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/service_tracking_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class TrackingScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;

  const TrackingScreen({super.key, this.onBack});

  @override
  ConsumerState<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends ConsumerState<TrackingScreen> {
  bool get _isAr => ref.read(languageProvider).isRTL;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.invalidate(trackingProvider);
      final notifier = ref.read(trackingProvider.notifier);
      notifier.reset();
      notifier.init(ref.read(languageProvider.notifier));
    });
  }

  @override
  void dispose() {
    RouteTracker.popScreen();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(languageProvider.notifier);
    final state = ref.watch(trackingProvider);
    final notifier = ref.read(trackingProvider.notifier);

    if (state.error.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showSnack(state.error, isError: true);
        notifier.clearError();
      });
    }

    return Directionality(
      textDirection: _isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('tracking.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('tracking.category'),
              icon: Icons.track_changes_rounded,
              isArabic: _isAr,
              bottomWaveColor: scheme.surface,
              onBack: widget.onBack ?? () => Navigator.pop(context),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                child: Column(
                  children: [
                    _buildInfoCard(t, scheme, isDark),
                    const SizedBox(height: 16),
                    _buildSearchBox(t, scheme, isDark, notifier),
                    const SizedBox(height: 12),
                    _buildSearchButton(t, scheme, isDark, state, notifier),
                    if (state.result != null)
                      _buildResultCard(t, scheme, isDark, state, notifier),
                    if (state.result == null &&
                        !state.loading &&
                        notifier.controller.text.isNotEmpty)
                      _buildEmptyState(t, scheme, isDark),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── INFO CARD ────────────────────────────────────────────
  Widget _buildInfoCard(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kGradStart, kGradMiddle, kGradEnd],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: kGradMiddle.withValues(alpha: .25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.manage_search_rounded,
              size: 24,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.t('tracking.infoTitle'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  t.t('tracking.infoSubtitle'),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: .7),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── SEARCH BOX ───────────────────────────────────────────
  Widget _buildSearchBox(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    TrackingNotifier notifier,
  ) {
    final controller = notifier.controller;

    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: StatefulBuilder(
        builder: (context, localSetState) {
          return TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: scheme.onSurface,
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: t.t('tracking.searchHint'),
              hintStyle: TextStyle(
                fontSize: 13,
                color: scheme.onSurfaceVariant.withValues(alpha: .5),
              ),
              prefixIcon: Container(
                margin: const EdgeInsets.all(10),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: kGradMiddle.withValues(alpha: isDark ? .12 : .08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.search_rounded,
                  color: kGradMiddle,
                  size: 16,
                ),
              ),
              suffixIcon: controller.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                      onPressed: () {
                        controller.clear();
                        notifier.clear();
                        localSetState(() {});
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 16,
                horizontal: 14,
              ),
            ),
            onChanged: (_) => localSetState(() {}),
            onSubmitted: (value) async {
              final text = value.trim();
              if (text.isEmpty) return;
              await notifier.getTracking(
                requestId: text,
                customerType: "1",
                userId: notifier.user?.encryptedUserID ?? "",
              );
            },
          );
        },
      ),
    );
  }

  // ─── SEARCH BUTTON ────────────────────────────────────────
  Widget _buildSearchButton(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    TrackingState state,
    TrackingNotifier notifier,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: state.loading
                ? null
                : () async {
                    final text = notifier.controller.text.trim();
                    if (text.isEmpty) return;
                    final user = await UserPreferences.getUser();
                    if (user == null) return;
                    await notifier.getTracking(
                      requestId: text,
                      customerType: user.customerType == "Customer" ? "1" : "0",
                      userId: user.encryptedUserID,
                    );
                  },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              decoration: BoxDecoration(
                gradient: state.loading
                    ? null
                    : const LinearGradient(
                        colors: [kGradStart, kGradMiddle, kGradEnd],
                      ),
                color: state.loading
                    ? scheme.onSurfaceVariant.withValues(alpha: .15)
                    : null,
                borderRadius: BorderRadius.circular(14),
                boxShadow: state.loading
                    ? null
                    : [
                        BoxShadow(
                          color: kGradMiddle.withValues(alpha: .3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: state.loading
                    ? [
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          t.t('tracking.searching'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ]
                    : [
                        const Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          t.t('tracking.checkStatus'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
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

  // ─── RESULT CARD ──────────────────────────────────────────
  Widget _buildResultCard(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    TrackingState state,
    TrackingNotifier notifier,
  ) {
    final r = state.result!["request"];
    final logs = state.result!["logs"] as List<dynamic>;
    final user = notifier.user;

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Container(
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
          ),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gradient header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [kGradStart, kGradMiddle, kGradEnd],
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.assignment_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.t('tracking.requestDetails'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          r["RefNumber"] ?? "-",
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: .6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildStatusBadge(r["status"] ?? "-"),
                ],
              ),
            ),

            // Info rows
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Column(
                children: [
                  _infoRow(
                    Icons.miscellaneous_services_rounded,
                    t.t('tracking.service'),
                    r["NameEn"] ?? "-",
                    scheme,
                    isDark,
                  ),
                  _infoRow(
                    Icons.tag_rounded,
                    t.t('tracking.reference'),
                    r["RefNumber"] ?? "-",
                    scheme,
                    isDark,
                  ),
                  _infoRow(
                    Icons.person_rounded,
                    t.t('tracking.applicant'),
                    user?.fullNameEn ?? "-",
                    scheme,
                    isDark,
                  ),
                  _infoRow(
                    Icons.calendar_today_rounded,
                    t.t('tracking.date'),
                    notifier.parseDate(r["TranDate"]),
                    scheme,
                    isDark,
                  ),
                ],
              ),
            ),

            // Timeline
            if (logs.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Divider(
                  color: scheme.outlineVariant.withValues(
                    alpha: isDark ? .15 : .3,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: kGradMiddle.withValues(
                          alpha: isDark ? .12 : .08,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.timeline_rounded,
                        size: 14,
                        color: kGradMiddle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      t.t('tracking.timeline'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: kGradMiddle.withValues(
                          alpha: isDark ? .12 : .08,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${logs.length}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: kGradMiddle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  children: logs.asMap().entries.map((e) {
                    final i = e.key;
                    final log = e.value;
                    return _buildTimelineItem(
                      log["TranStatus"] ?? "-",
                      notifier.parseDate(log["logDate"]),
                      i == 0,
                      i == logs.length - 1,
                      scheme,
                      isDark,
                    );
                  }).toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: .2)),
      ),
      child: Text(
        status,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _infoRow(
    IconData icon,
    String label,
    String value,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: kGradMiddle.withValues(alpha: isDark ? .12 : .06),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 14, color: kGradMiddle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineItem(
    String status,
    String date,
    bool isFirst,
    bool isLast,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: isFirst
                    ? const LinearGradient(colors: [kGradStart, kGradEnd])
                    : null,
                color: isFirst
                    ? null
                    : kGradMiddle.withValues(alpha: isDark ? .3 : .2),
                border: isFirst
                    ? null
                    : Border.all(
                        color: kGradMiddle.withValues(alpha: isDark ? .4 : .3),
                        width: 1.5,
                      ),
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      kGradMiddle.withValues(alpha: isDark ? .3 : .2),
                      kGradMiddle.withValues(alpha: isDark ? .1 : .08),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isFirst
                    ? kGradMiddle.withValues(alpha: isDark ? .08 : .04)
                    : scheme.surfaceContainerHighest.withValues(
                        alpha: isDark ? .2 : .3,
                      ),
                borderRadius: BorderRadius.circular(12),
                border: isFirst
                    ? Border.all(
                        color: kGradMiddle.withValues(alpha: isDark ? .2 : .12),
                      )
                    : null,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          status,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isFirst
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: isFirst ? kGradMiddle : scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 11,
                              color: scheme.onSurfaceVariant.withValues(
                                alpha: .5,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              date,
                              style: TextStyle(
                                fontSize: 11,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (isFirst)
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: kGradMiddle.withValues(
                          alpha: isDark ? .15 : .08,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.check_circle_rounded,
                        size: 14,
                        color: kGradMiddle,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ─── EMPTY STATE ──────────────────────────────────────────
  Widget _buildEmptyState(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kGradMiddle.withValues(alpha: isDark ? .08 : .06),
            ),
            child: Icon(
              Icons.search_off_rounded,
              size: 36,
              color: kGradMiddle.withValues(alpha: .4),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            t.t('tracking.noResults'),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              t.t('tracking.noResultsHint'),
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
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}
