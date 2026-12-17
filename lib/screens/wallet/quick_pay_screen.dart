import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/models/payment_request.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/wallet/payment_provider.dart';
import 'package:smartfujairah/providers/wallet/quick_pay_provider.dart';
import 'package:smartfujairah/providers/wallet/quickpay_prefill_provider.dart';
import 'package:smartfujairah/widgets/bottom_sheet_payment_response.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

const _govNavy = Color(0xFF0C2340);
const _govNavyLight = Color(0xFF163A5F);
const _govGoldDark = Color(0xFFB8860B);
const _govGoldLight = Color(0xFFD4A520);

class QuickPayScreen extends ConsumerStatefulWidget {
  const QuickPayScreen({super.key});

  @override
  ConsumerState<QuickPayScreen> createState() => _QuickPayScreenState();
}

class _QuickPayScreenState extends ConsumerState<QuickPayScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _refController = TextEditingController();
  final FocusNode _refFocus = FocusNode();
  late AnimationController _pulseController;
  bool _isTestingCompletePayment = true;
  // ── Route listener to clear state on navigation ──
  GoRouter? _router;
  VoidCallback? _routeListener;
  bool _hasNavigatedAway = false;
  bool _isFromPayments = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      ref.read(paymentProvider.notifier).initializeSDK();

      // Listen for route changes to clear state when navigating away
      try {
        _router = GoRouter.of(context);
        _routeListener = _onRouteChange;
        _router!.routerDelegate.addListener(_routeListener!);
      } catch (_) {}

      final prefill = ref.read(quickPayPrefillProvider);
      if (prefill != null && prefill.isNotEmpty) {
        _isFromPayments = true;
        _refController.text = prefill;
        ref.read(quickPayPrefillProvider.notifier).state = null;
        Future.delayed(const Duration(milliseconds: 150), () {
          if (mounted) _performSearch(ref.read(languageProvider).isRTL);
        });
      }
    });
  }

  void _onRouteChange() {
    if (!mounted || _router == null) return;

    try {
      final location = _router!.routeInformationProvider.value.uri.path;
      final isOnQuickPay = location.contains('quickpay');

      if (!isOnQuickPay && !_hasNavigatedAway) {
        // User navigated away — clear state
        _hasNavigatedAway = true;
        _isFromPayments = false;
        Future(() {
          if (!mounted) return;
          ref.read(quickPayProvider.notifier).reset();
          _refController.clear();
        });
      } else if (isOnQuickPay && _hasNavigatedAway) {
        // User came back
        _hasNavigatedAway = false;
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    if (_routeListener != null) {
      _router?.routerDelegate.removeListener(_routeListener!);
    }
    _refController.dispose();
    _refFocus.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _performSearch(bool isArabic) async {
    _refFocus.unfocus();
    ref
        .read(quickPayProvider.notifier)
        .searchInvoice(_refController.text, isArabic: isArabic);
  }

  Future<void> _testCompletePayment(bool isArabic) async {
    if (_isTestingCompletePayment) return;

    setState(() => _isTestingCompletePayment = true);
    final result = await Apis.completePayment({
      'ResultInvoice': '722963',
      'OracleAmount': '68.0',
      'OracleN0': '260891',
      'ReferenceNo': '260891',
      'Fbranch': '1',
      'PaymentMode': 'VISA',
      'BankTranNo': '60084062-f591-42b9-bb27-543a931cc529',
      'AuthCode': 'AB0012',
      'Billing_Email': 'abdulsaboor38@gmail.com',
      'submissionNo': '260891',
      'PGTimestamp': '',
    });

    if (!mounted) return;
    setState(() => _isTestingCompletePayment = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result['message']?.toString() ?? 'No response message'),
        backgroundColor: result['success'] == true
            ? const Color(0xFF15803D)
            : const Color(0xFFB91C1C),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _startPayment(PaymentMethod method, bool isArabic) async {
    final quickPay = ref.read(quickPayProvider);
    final invoiceResult = quickPay.invoiceResult;
    if (invoiceResult == null) return;

    final paymentNotifier = ref.read(paymentProvider.notifier);
    final paymentState = ref.read(paymentProvider);

    if (!paymentState.isSDKReady) {
      await paymentNotifier.initializeSDK();
      final updatedState = ref.read(paymentProvider);
      if (!updatedState.isSDKReady) {
        if (!mounted) return;
        _showPaymentDialog(
          isArabic: isArabic,
          isSuccess: false,
          title: ref.read(languageProvider.notifier).t('common.error'),
          message: ref
              .read(languageProvider.notifier)
              .t('quickpay.gatewayInitFailed'),
        );
        return;
      }
    }

    final request = PaymentRequest(
      referenceNumber: invoiceResult['refNo'],
      amount: invoiceResult['amountValue'],
      currency: 'AED',
      customerEmail: invoiceResult['customerEmail'] ?? '',
      description: invoiceResult['description'],
    );

    final result = await paymentNotifier.processPayment(
      method: method,
      request: request,
    );

    if (!mounted) return;

    if (result.isSuccess) {
      await showSuccessBottomSheetPayment(
        context,
        message: ref
            .read(languageProvider.notifier)
            .t('quickpay.paidViaNgenius'),
        refNo: result.responseCode ?? result.transactionId ?? '',
        isAr: isArabic,
      );
    } else if (result.isCancelled) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ref.read(languageProvider.notifier).t('quickpay.paymentCancelled'),
          ),
          backgroundColor: const Color(0xFFF59E0B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } else {
      if (!mounted) return;
      await showPaymentFailedBottomSheetPayment(
        context,
        message: result.message ?? '',
        isAr: isArabic,
      );
    }
  }

  void _showPaymentDialog({
    required bool isArabic,
    required bool isSuccess,
    required String title,
    required String message,
    String? transactionId,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: Dialog(
          backgroundColor: isDark ? const Color(0xFF141D30) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isSuccess
                          ? [
                              const Color(0xFF15803D).withValues(alpha: 0.15),
                              const Color(0xFF15803D).withValues(alpha: 0.05),
                            ]
                          : [
                              const Color(0xFFB91C1C).withValues(alpha: 0.15),
                              const Color(0xFFB91C1C).withValues(alpha: 0.05),
                            ],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSuccess
                          ? const Color(0xFF15803D).withValues(alpha: 0.20)
                          : const Color(0xFFB91C1C).withValues(alpha: 0.20),
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    isSuccess
                        ? Icons.check_circle_rounded
                        : Icons.error_rounded,
                    color: isSuccess
                        ? const Color(0xFF15803D)
                        : const Color(0xFFB91C1C),
                    size: 42,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : _govNavy,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.55)
                        : const Color(0xFF64748B),
                    height: 1.5,
                  ),
                ),
                if (transactionId != null && transactionId.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF0A0F1E)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.07)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: kGradStart.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.receipt_long_rounded,
                            size: 14,
                            color: isDark ? kGradMiddle : kGradStart,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            transactionId,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'monospace',
                              color: isDark ? Colors.white : _govNavy,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      if (isSuccess) {
                        ref.read(paymentProvider.notifier).reset();
                        ref.read(quickPayProvider.notifier).reset();
                        _refController.clear();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isSuccess
                          ? kGradStart
                          : const Color(0xFFB91C1C),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      ref.read(languageProvider.notifier).t('common.ok'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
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

  @override
  Widget build(BuildContext context) {
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final languageNotifier = ref.watch(languageProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final paymentState = ref.watch(paymentProvider);
    final quickPay = ref.watch(quickPayProvider);

    final scaffoldBg = isDark
        ? const Color(0xFF0A0F1E)
        : const Color(0xFFF4F6FA);

    return PopScope(
      canPop: !paymentState.isProcessing,
      onPopInvokedWithResult: (didPop, _) {},
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
        child: Directionality(
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            backgroundColor: scaffoldBg,
            body: Stack(
              children: [
                Column(
                  children: [
                    ExecutiveHeader(
                      title: languageNotifier.t('nav.quickpay'),
                      subtitle: languageNotifier.t('home.municipality'),
                      category: languageNotifier.t('wallet.category'),
                      icon: Icons.account_balance_wallet_rounded,
                      isArabic: isArabic,
                      bottomWaveColor: scaffoldBg,
                      onBack: () {
                        if (paymentState.isProcessing) return;
                        final router = GoRouter.of(context);
                        if (router.canPop()) {
                          router.pop();
                          Future.delayed(const Duration(milliseconds: 200), () {
                            RouteTracker.updateAfterPop(context);
                          });
                        } else {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            RouteTracker.updateAfterPop(context);
                          });
                          context.go('/');
                        }
                      },
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                        physics: const BouncingScrollPhysics(),
                        children: [
                          _buildSearchCard(isArabic, isDark, quickPay),
                          const SizedBox(height: 16),
                          if (quickPay.isSearching)
                            _buildLoadingIndicator(isArabic, isDark),
                          if (quickPay.hasSearched &&
                              quickPay.invoiceResult == null &&
                              !quickPay.isSearching)
                            _buildNoResultCard(isArabic, isDark, quickPay),
                          if (quickPay.invoiceResult != null) ...[
                            _buildInvoiceCard(isArabic, isDark, quickPay),
                            const SizedBox(height: 16),
                            _buildPaymentMethodsCard(
                              isArabic,
                              isDark,
                              paymentState,
                            ),
                          ],
                          const SizedBox(height: 20),
                          _buildStepsCard(isArabic, isDark),
                          const SizedBox(height: 16),
                          _buildSecurityBadge(isArabic, isDark),
                        ],
                      ),
                    ),
                  ],
                ),
                if (paymentState.isProcessing)
                  _buildBlockingOverlay(isArabic, isDark, paymentState),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBlockingOverlay(
    bool isArabic,
    bool isDark,
    PaymentState paymentState,
  ) {
    return Container(
      color: (isDark ? Colors.black : Colors.white).withValues(alpha: 0.85),
      child: Center(
        child: TweenAnimationBuilder(
          duration: const Duration(milliseconds: 400),
          tween: Tween(begin: 0.8, end: 1.0),
          builder: (_, value, child) => Transform.scale(
            scale: value,
            child: Opacity(opacity: value, child: child),
          ),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 40),
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 28),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF141D30) : Colors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: kGradStart.withValues(alpha: 0.15),
                  blurRadius: 30,
                  offset: const Offset(0, 8),
                ),
              ],
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : const Color(0xFFDDE3EC),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        kGradStart.withValues(alpha: 0.12),
                        kGradMiddle.withValues(alpha: 0.06),
                      ],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: kGradStart.withValues(alpha: 0.20),
                      width: 2,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 56,
                        height: 56,
                        child: CircularProgressIndicator(
                          color: kGradStart,
                          strokeWidth: 3,
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                      Icon(
                        paymentState.phase == PaymentPhase.submitting
                            ? Icons.cloud_upload_rounded
                            : Icons.payment_rounded,
                        color: isDark ? kGradMiddle : kGradStart,
                        size: 24,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  isArabic
                      ? paymentState.phaseLabelAr
                      : paymentState.phaseLabel,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : _govNavy,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  ref
                      .read(languageProvider.notifier)
                      .t('quickpay.doNotCloseApp'),
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.45)
                        : const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 20),
                _buildPhaseSteps(isArabic, isDark, paymentState),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhaseSteps(
    bool isArabic,
    bool isDark,
    PaymentState paymentState,
  ) {
    final phases = [
      (
        PaymentPhase.creatingToken,
        Icons.vpn_key_rounded,
        ref.read(languageProvider.notifier).t('quickpay.connecting'),
        ref.read(languageProvider.notifier).t('quickpay.gateway'),
      ),
      (
        PaymentPhase.creatingOrder,
        Icons.receipt_rounded,
        ref.read(languageProvider.notifier).t('quickpay.creating'),
        ref.read(languageProvider.notifier).t('quickpay.order'),
      ),
      (
        PaymentPhase.processing,
        Icons.credit_card_rounded,
        ref.read(languageProvider.notifier).t('quickpay.processing'),
        ref.read(languageProvider.notifier).t('quickpay.payment'),
      ),
      (
        PaymentPhase.submitting,
        Icons.cloud_upload_rounded,
        ref.read(languageProvider.notifier).t('quickpay.confirming'),
        ref.read(languageProvider.notifier).t('quickpay.payment'),
      ),
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: phases.map((p) {
        final phaseEnum = p.$1;
        final icon = p.$2;
        final label = p.$3;

        final currentIndex = phases.indexWhere(
          (e) => e.$1 == paymentState.phase,
        );
        final thisIndex = phases.indexWhere((e) => e.$1 == phaseEnum);
        final isActive = phaseEnum == paymentState.phase;
        final isDone = thisIndex < currentIndex;

        final color = isActive
            ? (isDark ? kGradMiddle : kGradStart)
            : isDone
            ? const Color(0xFF15803D)
            : (isDark
                  ? Colors.white.withValues(alpha: 0.15)
                  : const Color(0xFFCBD5E1));

        return Column(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withValues(
                  alpha: isDone
                      ? 0.12
                      : isActive
                      ? 0.15
                      : 0.08,
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color: color.withValues(alpha: 0.40),
                  width: isActive ? 2 : 1,
                ),
              ),
              child: Icon(
                isDone ? Icons.check_rounded : icon,
                size: 14,
                color: color,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive
                    ? (isDark ? Colors.white : _govNavy)
                    : (isDark
                          ? Colors.white.withValues(alpha: 0.30)
                          : const Color(0xFF94A3B8)),
              ),
            ),
          ],
        );
      }).toList(),
    );
  }

  // ═══════════════════════════════════════════════
  // SEARCH CARD
  // ═══════════════════════════════════════════════
  Widget _buildSearchCard(bool isArabic, bool isDark, QuickPayState quickPay) {
    final cardBg = isDark ? const Color(0xFF141D30) : Colors.white;
    final borderClr = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFDDE3EC);
    final inputBg = isDark ? const Color(0xFF0A0F1E) : const Color(0xFFF8FAFC);
    final labelClr = isDark ? Colors.white : _govNavy;
    final hintClr = isDark
        ? Colors.white.withValues(alpha: 0.25)
        : const Color(0xFF94A3B8);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderClr),
        boxShadow: [
          BoxShadow(
            color: _govNavy.withValues(alpha: isDark ? 0.20 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [kGradStart, kGradMiddle]),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.search_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ref
                        .read(languageProvider.notifier)
                        .t('quickpay.searchByRef'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: labelClr,
                      letterSpacing: -0.2,
                    ),
                  ),
                  Text(
                    ref
                        .read(languageProvider.notifier)
                        .t('quickpay.enterRequestNumber'),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.45)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            decoration: BoxDecoration(
              color: inputBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: quickPay.errorMessage != null
                    ? const Color(0xFFB91C1C)
                    : isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : const Color(0xFFE2E8F0),
                width: quickPay.errorMessage != null ? 1.5 : 1,
              ),
            ),
            child: TextField(
              controller: _refController,
              focusNode: _refFocus,
              textDirection: TextDirection.ltr,
              keyboardType: TextInputType.text,
              onChanged: (_) {
                ref.read(quickPayProvider.notifier).clearError();
              },
              readOnly: _isFromPayments,
              onSubmitted: (_) => _performSearch(isArabic),
              decoration: InputDecoration(
                hintText: ref
                    .read(languageProvider.notifier)
                    .t('quickpay.enterRefHint'),
                hintStyle: TextStyle(fontSize: 13, color: hintClr),
                prefixIcon: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: kGradStart.withValues(alpha: isDark ? 0.15 : 0.08),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      Icons.tag_rounded,
                      size: 14,
                      color: isDark ? kGradMiddle : kGradStart,
                    ),
                  ),
                ),
                filled: true,
                fillColor: Colors.transparent,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 15,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: labelClr,
                letterSpacing: 0.5,
              ),
            ),
          ),
          if (quickPay.errorMessage != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 13,
                  color: Color(0xFFB91C1C),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    quickPay.errorMessage!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFFB91C1C),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: Container(
              decoration: BoxDecoration(
                gradient: (quickPay.isSearching || _isFromPayments)
                    ? null
                    : const LinearGradient(colors: [kGradStart, kGradMiddle]),
                color: (quickPay.isSearching || _isFromPayments)
                    ? kGradStart.withValues(alpha: 0.5)
                    : null,
                borderRadius: BorderRadius.circular(14),
                boxShadow: (quickPay.isSearching || _isFromPayments)
                    ? null
                    : [
                        BoxShadow(
                          color: kGradStart.withValues(alpha: 0.30),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),

              child: ElevatedButton(
                onPressed: (quickPay.isSearching || _isFromPayments)
                    ? null
                    : () => _performSearch(isArabic),

                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.transparent,
                  disabledForegroundColor: Colors.white.withValues(alpha: 0.7),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: quickPay.isSearching
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white.withValues(alpha: 0.8),
                          strokeWidth: 2.5,
                          strokeCap: StrokeCap.round,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.search_rounded, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            ref
                                .read(languageProvider.notifier)
                                .t('quickpay.searchInvoice'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),

          // SizedBox(
          //   width: double.infinity,
          //   child: OutlinedButton.icon(
          //     onPressed: _isTestingCompletePayment
          //         ? null
          //         : () => _testCompletePayment(isArabic),
          //     icon: _isTestingCompletePayment
          //         ? const SizedBox(
          //             width: 16,
          //             height: 16,
          //             child: CircularProgressIndicator(strokeWidth: 2),
          //           )
          //         : const Icon(Icons.science_outlined),
          //     label: Text(
          //       isArabic ? 'اختبار إكمال الدفع' : 'Test Complete Payment API',
          //     ),
          //   ),
          // ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════
  // LOADING
  // ═══════════════════════════════════════════════
  Widget _buildLoadingIndicator(bool isArabic, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 44),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141D30) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFDDE3EC),
        ),
      ),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _pulseController,
            builder: (_, child) => Transform.scale(
              scale: 1.0 + (_pulseController.value * 0.08),
              child: child,
            ),
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: kGradStart.withValues(alpha: isDark ? 0.12 : 0.08),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    color: kGradStart,
                    strokeWidth: 3,
                    strokeCap: StrokeCap.round,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            ref.read(languageProvider.notifier).t('quickpay.searchingInvoice'),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : _govNavy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            ref.read(languageProvider.notifier).t('landReservation.pleaseWait'),
            style: TextStyle(
              fontSize: 11,
              color: isDark
                  ? Colors.white.withValues(alpha: 0.4)
                  : const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════
  // NO RESULT
  // ═══════════════════════════════════════════════
  Widget _buildNoResultCard(
    bool isArabic,
    bool isDark,
    QuickPayState quickPay,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141D30) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFDDE3EC),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B)
                  .withValues(alpha: isDark ? 0.12 : 0.08),
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.20),
                width: 2,
              ),
            ),
            child: Icon(
              Icons.search_off_rounded,
              color: const Color(0xFFF59E0B)
                  .withValues(alpha: isDark ? 0.8 : 0.7),
              size: 32,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            ref.read(languageProvider.notifier).t('quickpay.noResults'),
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : _govNavy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            quickPay.errorMessage ??
                ref.read(languageProvider.notifier).t('quickpay.verifyRef'),
            style: TextStyle(
              fontSize: 12.5,
              color: isDark
                  ? Colors.white.withValues(alpha: 0.45)
                  : const Color(0xFF64748B),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════
  // INVOICE DETAILS CARD
  // ═══════════════════════════════════════════════
  Widget _buildInvoiceCard(bool isArabic, bool isDark, QuickPayState quickPay) {
    final invoiceResult = quickPay.invoiceResult!;
    final cardBg = isDark ? const Color(0xFF141D30) : Colors.white;
    final borderClr = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFDDE3EC);
    final labelClr = isDark
        ? Colors.white.withValues(alpha: 0.45)
        : const Color(0xFF64748B);
    final valueClr = isDark ? Colors.white : _govNavy;

    return TweenAnimationBuilder(
      duration: const Duration(milliseconds: 400),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (_, value, child) => Transform.translate(
        offset: Offset(0, 16 * (1 - value)),
        child: Opacity(opacity: value, child: child),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderClr),
          boxShadow: [
            BoxShadow(
              color: _govNavy.withValues(alpha: isDark ? 0.20 : 0.06),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [
                          _govNavy.withValues(alpha: 0.50),
                          _govNavyLight.withValues(alpha: 0.30),
                        ]
                      : [
                          _govNavy.withValues(alpha: 0.06),
                          kGradStart.withValues(alpha: 0.04),
                        ],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(19),
                  topRight: Radius.circular(19),
                ),
                border: Border(bottom: BorderSide(color: borderClr)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [kGradStart, kGradMiddle],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: kGradStart.withValues(alpha: 0.30),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.receipt_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ref
                            .read(languageProvider.notifier)
                            .t('quickpay.invoiceDetails'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : _govNavy,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '#${invoiceResult['refNo'] ?? ''}',
                        style: TextStyle(fontSize: 11, color: labelClr),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B)
                          .withValues(alpha: isDark ? 0.18 : 0.10),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.30),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF59E0B),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          ref
                              .read(languageProvider.notifier)
                              .t('quickpay.unpaid'),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFF59E0B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _invoiceDetailRow(
                    icon: Icons.miscellaneous_services_rounded,
                    label: ref
                        .read(languageProvider.notifier)
                        .t('quickpay.service'),
                    value: invoiceResult['serviceType'] ?? '',
                    labelClr: labelClr,
                    valueClr: valueClr,
                    isDark: isDark,
                  ),
                  _divider(isDark),
                  _invoiceDetailRow(
                    icon: Icons.receipt_rounded,
                    label: ref
                        .read(languageProvider.notifier)
                        .t('quickpay.invoiceNo'),
                    value: invoiceResult['invoiceNo'] ?? '',
                    labelClr: labelClr,
                    valueClr: valueClr,
                    isDark: isDark,
                  ),
                  _divider(isDark),
                  _invoiceDetailRow(
                    icon: Icons.numbers_rounded,
                    label: ref
                        .read(languageProvider.notifier)
                        .t('quickpay.oracleRef'),
                    value: invoiceResult['oracleRefNo'] ?? '',
                    labelClr: labelClr,
                    valueClr: valueClr,
                    isDark: isDark,
                  ),
                  _divider(isDark),
                  _invoiceDetailRow(
                    icon: Icons.person_rounded,
                    label: ref
                        .read(languageProvider.notifier)
                        .t('quickpay.customerType'),
                    value: invoiceResult['customerName'] ?? '',
                    labelClr: labelClr,
                    valueClr: valueClr,
                    isDark: isDark,
                  ),
                  _divider(isDark),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [
                                kGradStart.withValues(alpha: 0.12),
                                kGradMiddle.withValues(alpha: 0.06),
                              ]
                            : [
                                kGradStart.withValues(alpha: 0.06),
                                kGradMiddle.withValues(alpha: 0.03),
                              ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: kGradStart.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: kGradStart.withValues(
                              alpha: isDark ? 0.20 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.account_balance_wallet_rounded,
                            size: 18,
                            color: isDark ? kGradMiddle : kGradStart,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ref
                                  .read(languageProvider.notifier)
                                  .t('quickpay.amountDue'),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: labelClr,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              invoiceResult['amount'] ?? '',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: isDark ? kGradMiddle : kGradStart,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _invoiceDetailRow({
    required IconData icon,
    required String label,
    required String value,
    required Color labelClr,
    required Color valueClr,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: kGradStart.withValues(alpha: isDark ? 0.12 : 0.07),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 14,
              color: isDark ? kGradMiddle : kGradStart,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: labelClr,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: valueClr,
              ),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider(bool isDark) {
    return Container(
      width: double.infinity,
      height: 1,
      color: isDark
          ? Colors.white.withValues(alpha: 0.06)
          : const Color(0xFFF1F3F7),
    );
  }

  // ═══════════════════════════════════════════════
  // PAYMENT METHODS CARD
  // ═══════════════════════════════════════════════
  Widget _buildPaymentMethodsCard(
    bool isArabic,
    bool isDark,
    PaymentState paymentState,
  ) {
    final cardBg = isDark ? const Color(0xFF141D30) : Colors.white;
    final borderClr = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFDDE3EC);

    return TweenAnimationBuilder(
      duration: const Duration(milliseconds: 450),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (_, value, child) => Transform.translate(
        offset: Offset(0, 16 * (1 - value)),
        child: Opacity(opacity: value, child: child),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderClr),
          boxShadow: [
            BoxShadow(
              color: _govNavy.withValues(alpha: isDark ? 0.20 : 0.06),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 4,
                  height: 18,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kGradStart, kGradMiddle],
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  ref
                      .read(languageProvider.notifier)
                      .t('quickpay.chooseMethod'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : _govNavy,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: kGradStart.withValues(alpha: isDark ? 0.12 : 0.06),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_rounded,
                        size: 10,
                        color: isDark ? kGradMiddle : kGradStart,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        ref
                            .read(languageProvider.notifier)
                            .t('quickpay.secure'),
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: isDark ? kGradMiddle : kGradStart,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (paymentState.isProcessing)
              Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  color: kGradStart.withValues(alpha: isDark ? 0.10 : 0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kGradStart.withValues(alpha: 0.20)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: kGradStart.withValues(alpha: 0.8),
                        strokeWidth: 2.5,
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      isArabic
                          ? paymentState.phaseLabelAr
                          : paymentState.phaseLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : kGradStart,
                      ),
                    ),
                  ],
                ),
              )
            else if (Platform.isAndroid)
              SizedBox(
                width: double.infinity,
                height: 54,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF15803D), Color(0xFF16A34A)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF15803D).withValues(alpha: 0.30),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () =>
                        _startPayment(PaymentMethod.card, isArabic),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.payment_rounded, size: 20),
                        const SizedBox(width: 10),
                        Text(
                          ref
                              .read(languageProvider.notifier)
                              .t('quickpay.payNow'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            "VISA",
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            "MC",
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            "GPay",
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              Column(
                children: [
                  if (paymentState.isWalletAvailable) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: () =>
                            _startPayment(PaymentMethod.applePay, isArabic),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isDark ? Colors.white : Colors.black,
                          foregroundColor: isDark ? Colors.black : Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.apple, size: 24),
                            const SizedBox(width: 8),
                            Text(
                              ref
                                  .read(languageProvider.notifier)
                                  .t(
                                    Platform.isIOS
                                        ? 'quickpay.payWithApplePay'
                                        : 'quickpay.payWithGooglePay',
                                  ),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _divider(isDark)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Text(
                            ref
                                .read(languageProvider.notifier)
                                .t('quickpay.or'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.3)
                                  : const Color(0xFF94A3B8),
                            ),
                          ),
                        ),
                        Expanded(child: _divider(isDark)),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF15803D), Color(0xFF16A34A)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF15803D)
                                .withValues(alpha: 0.30),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: () =>
                            _startPayment(PaymentMethod.card, isArabic),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.credit_card_rounded, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              ref
                                  .read(languageProvider.notifier)
                                  .t('quickpay.payWithCard'),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                "VISA",
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                "MC",
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════
  // HOW TO PAY STEPS
  // ═══════════════════════════════════════════════
  Widget _buildStepsCard(bool isArabic, bool isDark) {
    final t = ref.read(languageProvider.notifier);
    final walletName = Platform.isIOS ? 'Apple Pay' : 'Google Pay';
    final steps = [
      (
        icon: Icons.tag_rounded,
        title: t.t('quickpay.stepEnterRef'),
        desc: t.t('quickpay.stepEnterRefDesc'),
      ),
      (
        icon: Icons.search_rounded,
        title: t.t('quickpay.stepSearchInvoice'),
        desc: t.t('quickpay.stepSearchInvoiceDesc'),
      ),
      (
        icon: Icons.payment_rounded,
        title: t.t('quickpay.stepChoosePayment'),
        desc: t
            .t('quickpay.stepChoosePaymentDesc')
            .replaceAll('{wallet}', walletName),
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141D30) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFDDE3EC),
        ),
      ),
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
                  Icons.help_outline_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                ref.read(languageProvider.notifier).t('quickpay.howToPay'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : _govNavy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ...steps.asMap().entries.map((entry) {
            final i = entry.key;
            final step = entry.value;
            return Padding(
              padding: EdgeInsets.only(bottom: i < steps.length - 1 ? 16 : 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: kGradStart.withValues(
                            alpha: isDark ? 0.15 : 0.08,
                          ),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: kGradStart.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Icon(
                          step.icon,
                          size: 16,
                          color: isDark ? kGradMiddle : kGradStart,
                        ),
                      ),
                      if (i < steps.length - 1)
                        Container(
                          width: 2,
                          height: 22,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                kGradStart.withValues(alpha: 0.20),
                                kGradStart.withValues(alpha: 0.05),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              step.title,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white : _govNavy,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: kGradStart.withValues(
                                  alpha: isDark ? 0.12 : 0.06,
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${i + 1}',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? kGradMiddle : kGradStart,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          step.desc,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.40)
                                : const Color(0xFF64748B),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════
  // SECURITY BADGE
  // ═══════════════════════════════════════════════
  Widget _buildSecurityBadge(bool isArabic, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF141D30), const Color(0xFF0F1729)]
              : [Colors.white, const Color(0xFFF8FAFC)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFDDE3EC),
        ),
        boxShadow: [
          BoxShadow(
            color: _govNavy.withValues(alpha: isDark ? 0.20 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kGradStart, kGradMiddle]),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: kGradStart.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.shield_rounded,
                  size: 26,
                  color: Colors.white.withValues(alpha: 0.20),
                ),
                const Icon(Icons.lock_rounded, color: kGold, size: 20),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        ref
                            .read(languageProvider.notifier)
                            .t('quickpay.securedByNgenius'),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : _govNavy,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.verified_rounded,
                      size: 14,
                      color: kGradMiddle.withValues(alpha: 0.6),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  ref
                      .read(languageProvider.notifier)
                      .t('quickpay.pciCertified'),
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.45)
                        : const Color(0xFF64748B),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF15803D)
                  .withValues(alpha: isDark ? 0.15 : 0.10),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: const Color(0xFF15803D)
                    .withValues(alpha: isDark ? 0.30 : 0.25),
              ),
            ),
            child: const Text(
              "PCI",
              style: TextStyle(
                color: Color(0xFF15803D),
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
