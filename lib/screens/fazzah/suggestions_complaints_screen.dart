import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/screens/login/uae_pass_web_view.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:smartfujairah/main.dart' show currentUser;

class SuggestionsComplaintsScreen extends ConsumerWidget {
  const SuggestionsComplaintsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.watch(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('suggestions.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('suggestions.category'),
              icon: Icons.account_balance_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: () => context.go('/'),
            ),
            Expanded(
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                children: [
                  _buildCategoryLabel(t, scheme, isDark),
                  const SizedBox(height: 14),
                  _buildServiceCards(context, t, ref, scheme, isDark, isArabic),
                  const SizedBox(height: 20),
                  _buildAssuranceCard(t, scheme, isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── CATEGORY LABEL ───────────────────────────────────────
  Widget _buildCategoryLabel(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 22,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [kGradStart, kGradMiddle],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.t('suggestions.eServices'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: scheme.onSurface,
              ),
            ),
            Text(
              t.t('suggestions.selectService'),
              style: TextStyle(
                fontSize: 11.5,
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ─── SERVICE CARDS ────────────────────────────────────────
  Widget _buildServiceCards(
    BuildContext context,
    LanguageNotifier t,
    WidgetRef ref,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    final services = [
      _ServiceData(
        number: "01",
        icon: Icons.report_problem_rounded,
        titleKey: 'suggestions.complaints',
        descKey: 'suggestions.complaintsDesc',
        tagKey: 'suggestions.emergency',
        accentColor: const Color(0xFFB91C1C),
        onTap: (ctx) => ctx.push('/suggestions&complaints/complaintsfazzah'),
      ),
      _ServiceData(
        number: "02",
        icon: Icons.lightbulb_rounded,
        titleKey: 'suggestions.suggestionsLabel',
        descKey: 'suggestions.suggestionsDesc',
        tagKey: 'suggestions.ideas',
        accentColor: kGradMiddle,
        onTap: (ctx) => ctx.push('/suggestions&complaints/Suggestions_ideas'),
      ),
      _ServiceData(
        number: "03",
        icon: Icons.mark_email_read_rounded,
        titleKey: 'suggestions.reportToUs',
        descKey: 'suggestions.reportDesc',
        tagKey: 'suggestions.official',
        accentColor: const Color(0xFF15803D),
        onTap: (ctx) => _handleReportTap(ctx, ref, t, isArabic, isDark),
      ),
    ];

    return Column(
      children: services.asMap().entries.map((entry) {
        final i = entry.key;
        final s = entry.value;
        return Padding(
          padding: EdgeInsets.only(bottom: i < services.length - 1 ? 12 : 0),
          child: _buildServiceCard(context, s, t, scheme, isDark, isArabic),
        );
      }).toList(),
    );
  }

  Widget _buildServiceCard(
    BuildContext context,
    _ServiceData item,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    return Material(
      color: isDark
          ? scheme.surfaceContainerHigh
          : scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => item.onTap(context),
        borderRadius: BorderRadius.circular(18),
        splashColor: item.accentColor.withValues(alpha: .06),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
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
          child: Row(
            children: [
              // Icon with number badge
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: item.accentColor.withValues(
                        alpha: isDark ? .12 : .08,
                      ),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(item.icon, color: item.accentColor, size: 25),
                  ),
                  Positioned(
                    top: -4,
                    right: isArabic ? null : -4,
                    left: isArabic ? -4 : null,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: item.accentColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDark
                              ? scheme.surfaceContainerHigh
                              : scheme.surfaceContainerLowest,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: item.accentColor.withValues(alpha: .3),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          item.number,
                          style: const TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),

              // Title + description
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            t.t(item.titleKey),
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: item.accentColor.withValues(
                              alpha: isDark ? .15 : .08,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            t.t(item.tagKey),
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: item.accentColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t.t(item.descKey),
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // Arrow
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: item.accentColor.withValues(alpha: isDark ? .12 : .08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isArabic
                      ? Icons.arrow_back_ios_new_rounded
                      : Icons.arrow_forward_ios_rounded,
                  size: 13,
                  color: item.accentColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── REPORT TAP HANDLER ───────────────────────────────────
  Future<void> _handleReportTap(
    BuildContext context,
    WidgetRef ref,
    LanguageNotifier t,
    bool isArabic,
    bool isDark,
  ) async {
    final user = currentUser.value;

    // ------------------------------------------------------------
    // Only Customer can access Report To Us
    // ------------------------------------------------------------
    if (user != null && user.customerType != 'Customer') {
      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.t('suggestions.customersOnly'))));

      return;
    }

    // ------------------------------------------------------------
    // Already authenticated with UAE PASS
    // ------------------------------------------------------------
    if (user?.loginType == '2') {
      if (!context.mounted) return;

      context.push('/suggestions&complaints/report_to_us');
      return;
    }

    // ------------------------------------------------------------
    // Ask user to authenticate with UAE PASS
    // ------------------------------------------------------------
    final shouldOpenUAEPass = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final scheme = Theme.of(sheetCtx).colorScheme;

        return Container(
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // --------------------------------------------------
                // Handle
                // --------------------------------------------------
                Container(
                  width: 42,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: scheme.onSurfaceVariant.withValues(alpha: .3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                // --------------------------------------------------
                // UAE PASS Icon
                // --------------------------------------------------
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kGradStart, kGradEnd],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: kGradMiddle.withValues(alpha: .25),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.verified_user_rounded,
                    size: 36,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 18),

                // --------------------------------------------------
                // Title
                // --------------------------------------------------
                Text(
                  t.t('suggestions.uaePassAuth'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),

                const SizedBox(height: 10),

                // --------------------------------------------------
                // Description
                // --------------------------------------------------
                Text(
                  t.t('suggestions.uaePassFormDesc'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 24),

                // --------------------------------------------------
                // Continue with UAE PASS
                // --------------------------------------------------
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      // IMPORTANT:
                      // Only close this bottom sheet.
                      //
                      // DO NOT use:
                      // Navigator.of(sheetCtx, rootNavigator: true).pop();
                      //
                      // Returning true tells the caller to open
                      // UAE PASS AFTER the sheet has completely closed.
                      Navigator.of(sheetCtx).pop(true);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kGradStart,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      t.t('suggestions.continueDigitalId'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // --------------------------------------------------
                // Not Now
                // --------------------------------------------------
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(sheetCtx).pop(false);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.onSurfaceVariant,
                      side: BorderSide(
                        color: scheme.outline.withValues(alpha: .5),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      t.t('common.notNow'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    // ------------------------------------------------------------
    // Bottom sheet is now completely closed.
    //
    // Only open UAE PASS after the sheet has returned.
    // ------------------------------------------------------------
    if (!context.mounted || shouldOpenUAEPass != true) {
      return;
    }

    debugPrint('🚀 Opening UAE PASS from Suggestions & Complaints');

    // ------------------------------------------------------------
    // Open UAE PASS WebView
    // ------------------------------------------------------------
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => UAEPassWebViewScreen(
          lang: isArabic ? 'ar' : 'en',
          returnResultOnSuccess: true,
        ),
      ),
    );

    if (!context.mounted) {
      return;
    }

    debugPrint('📥 UAE PASS WebView result: $result');

    // ------------------------------------------------------------
    // UAE PASS completed successfully
    // ------------------------------------------------------------
    if (result == true) {
      final authenticatedUser = currentUser.value;
      if (authenticatedUser == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t.t('login.uaePassAuthFailed'))));
        return;
      }

      if (authenticatedUser.customerType != 'Customer') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.t('suggestions.customersOnly'))),
        );
        return;
      }

      debugPrint('✅ UAE PASS completed — opening Report To Us');

      context.push('/suggestions&complaints/report_to_us');
    }
  }

  // ─── ASSURANCE CARD ───────────────────────────────────────
  Widget _buildAssuranceCard(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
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
                  color: kGradMiddle.withValues(alpha: .06),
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
              gradient: const LinearGradient(colors: [kGradStart, kGradMiddle]),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.verified_rounded, color: kGold, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.t('suggestions.responseGuarantee'),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  t.t('suggestions.responseTime'),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: kGold.withValues(alpha: isDark ? .15 : .10),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: kGold.withValues(alpha: isDark ? .3 : .25),
              ),
            ),
            child: const Text(
              "24/7",
              style: TextStyle(
                color: kGold,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── SERVICE DATA MODEL ─────────────────────────────────────
class _ServiceData {
  final String number;
  final IconData icon;
  final String titleKey;
  final String descKey;
  final String tagKey;
  final Color accentColor;
  final void Function(BuildContext) onTap;

  const _ServiceData({
    required this.number,
    required this.icon,
    required this.titleKey,
    required this.descKey,
    required this.tagKey,
    required this.accentColor,
    required this.onTap,
  });
}
