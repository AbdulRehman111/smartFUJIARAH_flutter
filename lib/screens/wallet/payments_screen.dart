// lib/screens/wallet/payments_screen.dart

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/wallet/payment_list_provider.dart';
import 'package:smartfujairah/providers/wallet/quick_pay_provider.dart';
import 'package:smartfujairah/providers/wallet/quickpay_prefill_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

const _govNavy = Color(0xFF0C2340);

class PaymentsScreen extends ConsumerStatefulWidget {
  final String userId;
  final String customerType;

  const PaymentsScreen({
    super.key,
    required this.userId,
    required this.customerType,
  });

  @override
  ConsumerState<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends ConsumerState<PaymentsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  int _selectedTab = 0; // 0 = all, 1 = completed, 2 = pending

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchData();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    await ref
        .read(paymentListProvider.notifier)
        .fetchPayments(
          userId: widget.userId,
          customerType: widget.customerType,
          language: ref.read(languageProvider).languageCode,
        );
  }

  Future<void> _goToQuickPay(String mainRefNo) async {
    final reference = mainRefNo.trim();
    final isArabic = ref.read(languageProvider).isRTL;

    if (reference.isEmpty) {
      _showSnack(
        ref.read(languageProvider.notifier).t('payments.refUnavailable'),
        isError: true,
      );
      return;
    }

    HapticFeedback.lightImpact();

    ref.read(quickPayProvider.notifier).reset();

    ref.read(quickPayPrefillProvider.notifier).state = reference;

    final paymentCompleted = await context.push<bool>('/quickpay');

    ref.read(quickPayPrefillProvider.notifier).state = null;

    if (!mounted) return;

    if (paymentCompleted == true) {
      await _fetchData();

      if (!mounted) return;

      _showSnack(
        ref.read(languageProvider.notifier).t('payments.completedUpdated'),
      );
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // DOWNLOAD & OPEN RECEIPT (like CrmFilesScreen pattern)
  // ══════════════════════════════════════════════════════════════════════════
  Future<void> _downloadAndOpenReceipt(PaymentItem item, bool isArabic) async {
    if (!item.hasReceipt) return;

    final notifier = ref.read(paymentListProvider.notifier);

    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: kGradMiddle),
              const SizedBox(height: 16),
              Text(
                ref.read(languageProvider.notifier).t('payments.downloading'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    try {
      final success = await notifier.downloadReceipt(item);

      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      if (!mounted) return;

      if (!success) {
        _showSnack(
          ref.read(languageProvider.notifier).t('payments.downloadFailed'),
          isError: true,
        );
        return;
      }

      // Get downloaded bytes from state
      final state = ref.read(paymentListProvider);
      final bytes = state.downloadedBytes;
      if (bytes == null) {
        _showSnack(
          ref.read(languageProvider.notifier).t('payments.downloadFailed'),
          isError: true,
        );
        return;
      }

      // Save to temp directory and open
      final tempDir = await getTemporaryDirectory();
      final fileName = item.fileName ?? 'receipt_${item.refNo}.pdf';
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(bytes);

      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done && mounted) {
        _showSnack(
          ref.read(languageProvider.notifier).t('payments.openFailed'),
          isError: true,
        );
      }

      // Clear downloaded bytes from state
      notifier.clearDownload();
    } catch (e) {
      debugPrint("❌ downloadReceipt error: $e");
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      if (mounted) {
        _showSnack(
          ref.read(languageProvider.notifier).t('payments.downloadFailed'),
          isError: true,
        );
      }
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isError
            ? const Color(0xFFDC2626)
            : const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.read(languageProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final payState = ref.watch(paymentListProvider);

    final scaffoldBg = isDark
        ? const Color(0xFF0A0F1E)
        : const Color(0xFFF4F6FA);

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scaffoldBg,
        body: Column(
          children: [
            // ── Header ──────────────────────────────────────────────────
            ExecutiveHeader(
              title: t.t('wallet.payments'),
              subtitle: t.t('home.municipality'),
              category: t.t('nav.wallet'),
              icon: Icons.receipt_long_rounded,
              isArabic: isArabic,
              bottomWaveColor: scaffoldBg,
              onBack: () {
                final router = GoRouter.of(context);
                if (router.canPop()) {
                  router.pop();
                  Future.delayed(
                    const Duration(milliseconds: 200),
                    () => RouteTracker.updateAfterPop(context),
                  );
                } else {
                  WidgetsBinding.instance.addPostFrameCallback(
                    (_) => RouteTracker.updateAfterPop(context),
                  );
                  context.go('/');
                }
              },
            ),
            const SizedBox(height: 6),

            // ── Summary bar ──────────────────────────────────────────
            if (!payState.isLoading && !payState.hasError && !payState.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildSummaryBar(isArabic, isDark, scheme, payState),
              ),

            if (!payState.isLoading && !payState.hasError && !payState.isEmpty)
              const SizedBox(height: 10),

            // ── Tab selector ──────────────────────────────────────────
            if (!payState.isLoading && !payState.hasError && !payState.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildTabSelector(isArabic, isDark, scheme, payState),
              ),

            if (!payState.isLoading && !payState.hasError && !payState.isEmpty)
              const SizedBox(height: 12),

            // ── Body ──────────────────────────────────────────────────
            Expanded(
              child: payState.isLoading
                  ? _buildLoading(isArabic, isDark, scheme)
                  : payState.hasError
                  ? _buildError(isArabic, isDark, scheme)
                  : payState.isEmpty
                  ? _buildEmpty(isArabic, isDark, scheme)
                  : _buildList(isArabic, isDark, scheme, payState),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // SUMMARY BAR
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildSummaryBar(
    bool isAr,
    bool isDark,
    ColorScheme scheme,
    PaymentListState state,
  ) {
    final total = state.completedPayments.length + state.pendingPayments.length;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh.withValues(alpha: 0.5)
            : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? scheme.outlineVariant.withValues(alpha: 0.2)
              : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: _govNavy.withValues(alpha: isDark ? 0.12 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _summaryTile(
              icon: Icons.receipt_long_rounded,
              label: ref.read(languageProvider.notifier).t('payments.total'),
              count: total,
              color: kGradStart,
              isDark: isDark,
              scheme: scheme,
            ),
          ),
          _summaryDivider(isDark, scheme),
          Expanded(
            child: _summaryTile(
              icon: Icons.check_circle_rounded,
              label: ref
                  .read(languageProvider.notifier)
                  .t('tracking.completed'),
              count: state.completedPayments.length,
              color: const Color(0xFF15803D),
              isDark: isDark,
              scheme: scheme,
            ),
          ),
          _summaryDivider(isDark, scheme),
          Expanded(
            child: _summaryTile(
              icon: Icons.schedule_rounded,
              label: ref.read(languageProvider.notifier).t('tracking.pending'),
              count: state.pendingPayments.length,
              color: const Color(0xFFF59E0B),
              isDark: isDark,
              scheme: scheme,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryTile({
    required IconData icon,
    required String label,
    required int count,
    required Color color,
    required bool isDark,
    required ColorScheme scheme,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.15 : 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 14, color: color),
          ),
          const SizedBox(height: 6),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: isDark ? scheme.onSurface : _govNavy,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: isDark ? scheme.onSurfaceVariant : const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryDivider(bool isDark, ColorScheme scheme) => Container(
    width: 1,
    height: 42,
    color: isDark
        ? scheme.outlineVariant.withValues(alpha: 0.2)
        : const Color(0xFFE2E8F0),
  );

  // ══════════════════════════════════════════════════════════════════════════
  // TAB SELECTOR
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildTabSelector(
    bool isAr,
    bool isDark,
    ColorScheme scheme,
    PaymentListState state,
  ) {
    final t = ref.read(languageProvider.notifier);
    final tabs = [
      (
        t.t('common.all'),
        state.completedPayments.length + state.pendingPayments.length,
      ),
      (t.t('tracking.completed'), state.completedPayments.length),
      (t.t('tracking.pending'), state.pendingPayments.length),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh.withValues(alpha: 0.5)
            : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? scheme.outlineVariant.withValues(alpha: 0.2)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final isActive = _selectedTab == i;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _selectedTab = i);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  gradient: isActive
                      ? const LinearGradient(colors: [kGradStart, kGradMiddle])
                      : null,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: kGradStart.withValues(alpha: 0.22),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      tabs[i].$1,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: isActive
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: isActive
                            ? Colors.white
                            : (isDark
                                  ? scheme.onSurfaceVariant
                                  : const Color(0xFF64748B)),
                      ),
                    ),
                    if (tabs[i].$2 > 0) ...[
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: isActive
                              ? Colors.white.withValues(alpha: 0.22)
                              : kGradStart.withValues(
                                  alpha: isDark ? 0.12 : 0.07,
                                ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${tabs[i].$2}',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: isActive
                                ? Colors.white
                                : (isDark ? kGradMiddle : kGradStart),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // LIST
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildList(
    bool isAr,
    bool isDark,
    ColorScheme scheme,
    PaymentListState state,
  ) {
    final showCompleted = _selectedTab == 0 || _selectedTab == 1;
    final showPending = _selectedTab == 0 || _selectedTab == 2;

    return RefreshIndicator(
      color: kGradStart,
      onRefresh: () async => _fetchData(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 36),
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        children: [
          // ── Pending ─────────────────────────────────────────────────
          if (showPending && state.pendingPayments.isNotEmpty) ...[
            _sectionLabel(
              icon: Icons.schedule_rounded,
              label: ref
                  .read(languageProvider.notifier)
                  .t('payments.pendingPayments'),
              count: state.pendingPayments.length,
              color: const Color(0xFFF59E0B),
              isDark: isDark,
              scheme: scheme,
            ),
            const SizedBox(height: 10),
            ...state.pendingPayments.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _pendingCard(item, isAr, isDark, scheme, state),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // ── Completed ───────────────────────────────────────────────
          if (showCompleted && state.completedPayments.isNotEmpty) ...[
            _sectionLabel(
              icon: Icons.check_circle_rounded,
              label: ref
                  .read(languageProvider.notifier)
                  .t('payments.completedPayments'),
              count: state.completedPayments.length,
              color: const Color(0xFF15803D),
              isDark: isDark,
              scheme: scheme,
            ),
            const SizedBox(height: 10),
            ...state.completedPayments.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _completedCard(item, isAr, isDark, scheme, state),
              ),
            ),
          ],

          // ── Tab-specific empty ───────────────────────────────────────
          if (showCompleted && !showPending && state.completedPayments.isEmpty)
            _tabEmpty(
              ref.read(languageProvider.notifier).t('payments.noCompleted'),
              isDark,
              scheme,
            ),
          if (showPending && !showCompleted && state.pendingPayments.isEmpty)
            _tabEmpty(
              ref.read(languageProvider.notifier).t('payments.noPending'),
              isDark,
              scheme,
            ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // PENDING CARD
  // ══════════════════════════════════════════════════════════════════════════
  Widget _pendingCard(
    PaymentItem item,
    bool isAr,
    bool isDark,
    ColorScheme scheme,
    PaymentListState state,
  ) {
    final cardBg = isDark ? const Color(0xFF141D30) : Colors.white;
    final borderClr = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFDDE3EC);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderClr),
        boxShadow: [
          BoxShadow(
            color: _govNavy.withValues(alpha: isDark ? 0.15 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── Amber status stripe ─────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFFF59E0B)
                      .withValues(alpha: isDark ? 0.12 : 0.06),
                  const Color(0xFFF59E0B)
                      .withValues(alpha: isDark ? 0.04 : 0.02),
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(17),
                topRight: Radius.circular(17),
              ),
              border: Border(
                bottom: BorderSide(
                  color: const Color(0xFFF59E0B)
                      .withValues(alpha: isDark ? 0.15 : 0.10),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B)
                        .withValues(alpha: isDark ? 0.18 : 0.12),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: const Icon(
                    Icons.schedule_rounded,
                    size: 13,
                    color: Color(0xFFF59E0B),
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  ref
                      .read(languageProvider.notifier)
                      .t('payments.pendingPayment'),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFF59E0B),
                    letterSpacing: 0.2,
                  ),
                ),
                const Spacer(),
                _refBadge(item.refNo, isDark, scheme),
              ],
            ),
          ),

          // ── Body ───────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [kGradStart, kGradMiddle],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.description_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.serName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : _govNavy,
                              height: 1.3,
                            ),
                          ),
                          if (item.mainRefNo != item.refNo) ...[
                            const SizedBox(height: 3),
                            Text(
                              '${ref.read(languageProvider.notifier).t('payments.mainRef')}: ${item.mainRefNo}',
                              style: TextStyle(
                                fontSize: 10,
                                color: isDark
                                    ? scheme.onSurfaceVariant
                                    : const Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // ── Pay Now button → opens existing QuickPay ──────────
                GestureDetector(
                  onTap: () => _goToQuickPay(item.mainRefNo),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF15803D), Color(0xFF16A34A)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF15803D)
                              .withValues(alpha: 0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.payment_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          ref
                              .read(languageProvider.notifier)
                              .t('quickpay.payNow'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.20),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '#${item.mainRefNo}',
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              fontFamily: 'monospace',
                            ),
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
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // COMPLETED CARD
  // ══════════════════════════════════════════════════════════════════════════
  Widget _completedCard(
    PaymentItem item,
    bool isAr,
    bool isDark,
    ColorScheme scheme,
    PaymentListState state,
  ) {
    final cardBg = isDark ? const Color(0xFF141D30) : Colors.white;
    final borderClr = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFDDE3EC);
    final isDownloading = state.downloadingRefs.contains(item.refNo);

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderClr),
        boxShadow: [
          BoxShadow(
            color: _govNavy.withValues(alpha: isDark ? 0.15 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── Green status stripe ─────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF15803D)
                      .withValues(alpha: isDark ? 0.12 : 0.06),
                  const Color(0xFF15803D)
                      .withValues(alpha: isDark ? 0.04 : 0.02),
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(17),
                topRight: Radius.circular(17),
              ),
              border: Border(
                bottom: BorderSide(
                  color: const Color(0xFF15803D)
                      .withValues(alpha: isDark ? 0.15 : 0.10),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF15803D)
                        .withValues(alpha: isDark ? 0.18 : 0.12),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    size: 13,
                    color: Color(0xFF15803D),
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  ref.read(languageProvider.notifier).t('tracking.completed'),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF15803D),
                    letterSpacing: 0.2,
                  ),
                ),
                const Spacer(),
                _refBadge(item.refNo, isDark, scheme),
              ],
            ),
          ),

          // ── Body ───────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [kGradStart, kGradMiddle],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.description_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.serName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : _govNavy,
                              height: 1.3,
                            ),
                          ),
                          if (item.mainRefNo != item.refNo) ...[
                            const SizedBox(height: 3),
                            Text(
                              '${ref.read(languageProvider.notifier).t('payments.mainRef')}: ${item.mainRefNo}',
                              style: TextStyle(
                                fontSize: 10,
                                color: isDark
                                    ? scheme.onSurfaceVariant
                                    : const Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),

                // ── Receipt file info + Download ──────────────────────
                if (item.hasReceipt) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: kGradStart.withValues(alpha: isDark ? 0.07 : 0.03),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: kGradStart.withValues(
                          alpha: isDark ? 0.12 : 0.06,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626)
                                .withValues(alpha: isDark ? 0.12 : 0.08),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(
                            Icons.picture_as_pdf_rounded,
                            size: 14,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.fileName ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? scheme.onSurfaceVariant
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  GestureDetector(
                    onTap: isDownloading
                        ? null
                        : () => _downloadAndOpenReceipt(item, isAr),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        gradient: isDownloading
                            ? null
                            : const LinearGradient(
                                colors: [kGradStart, kGradMiddle],
                              ),
                        color: isDownloading
                            ? kGradStart.withValues(alpha: 0.35)
                            : null,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: isDownloading
                            ? null
                            : [
                                BoxShadow(
                                  color: kGradStart.withValues(alpha: 0.22),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (isDownloading)
                            const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                                strokeCap: StrokeCap.round,
                              ),
                            )
                          else
                            const Icon(
                              Icons.download_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          const SizedBox(width: 8),
                          Text(
                            isDownloading
                                ? ref
                                      .read(languageProvider.notifier)
                                      .t('payments.downloading')
                                : ref
                                      .read(languageProvider.notifier)
                                      .t('payments.downloadReceipt'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // SHARED HELPERS
  // ══════════════════════════════════════════════════════════════════════════
  Widget _refBadge(String refNo, bool isDark, ColorScheme scheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '#$refNo',
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          fontFamily: 'monospace',
          color: isDark ? scheme.onSurfaceVariant : const Color(0xFF64748B),
        ),
      ),
    );
  }

  Widget _sectionLabel({
    required IconData icon,
    required String label,
    required int count,
    required Color color,
    required bool isDark,
    required ColorScheme scheme,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.15 : 0.10),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(icon, size: 13, color: color),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : _govNavy,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.12 : 0.08),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabEmpty(String msg, bool isDark, ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.only(top: 50),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: kGradStart.withValues(alpha: isDark ? 0.08 : 0.05),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.inbox_rounded,
              size: 26,
              color: kGradStart.withValues(alpha: isDark ? 0.45 : 0.30),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            msg,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isDark ? scheme.onSurfaceVariant : const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // LOADING / ERROR / EMPTY
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildLoading(bool isAr, bool isDark, ColorScheme scheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _pulseController,
            builder: (_, child) {
              final s = 1.0 + (_pulseController.value * 0.08);
              return Transform.scale(
                scale: s,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [kGradStart, kGradMiddle, kGradEnd],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: kGradMiddle.withValues(
                          alpha: 0.18 + (_pulseController.value * 0.14),
                        ),
                        blurRadius: 24,
                        spreadRadius: 2,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            ref.read(languageProvider.notifier).t('payments.loading'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isDark ? scheme.onSurface : _govNavy,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            ref.read(languageProvider.notifier).t('login.pleaseWait'),
            style: TextStyle(
              fontSize: 13,
              color: isDark ? scheme.onSurfaceVariant : const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(bool isAr, bool isDark, ColorScheme scheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626).withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 36,
                color: Color(0xFFDC2626),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              ref.read(languageProvider.notifier).t('login.somethingWentWrong'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: isDark ? scheme.onSurface : _govNavy,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              ref.read(languageProvider.notifier).t('payments.loadFailed'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: isDark
                    ? scheme.onSurfaceVariant
                    : const Color(0xFF94A3B8),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: _fetchData,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kGradStart, kGradMiddle, kGradEnd],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: kGradMiddle.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.refresh_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      ref.read(languageProvider.notifier).t('common.retry'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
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

  Widget _buildEmpty(bool isAr, bool isDark, ColorScheme scheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: kGradStart.withValues(alpha: isDark ? 0.10 : 0.06),
              shape: BoxShape.circle,
              border: Border.all(
                color: kGradStart.withValues(alpha: 0.12),
                width: 2,
              ),
            ),
            child: Icon(
              Icons.receipt_long_rounded,
              size: 38,
              color: kGradStart.withValues(alpha: isDark ? 0.40 : 0.28),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            ref.read(languageProvider.notifier).t('payments.empty'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: isDark ? scheme.onSurface : _govNavy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            ref.read(languageProvider.notifier).t('payments.emptySubtitle'),
            style: TextStyle(
              fontSize: 13,
              color: isDark ? scheme.onSurfaceVariant : const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }
}
