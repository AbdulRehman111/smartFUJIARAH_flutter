import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/thinkgreen/manjami_provider.dart';
import 'package:smartfujairah/widgets/common/bottom_sheet_response.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:smartfujairah/widgets/thinkgreen/manjami_widgets.dart';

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

class ManjamiScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;
  const ManjamiScreen({super.key, this.onBack});

  @override
  ConsumerState<ManjamiScreen> createState() => _ManjamiScreenState();
}

class _ManjamiScreenState extends ConsumerState<ManjamiScreen> {
  User? user;

  bool _hasInternet = true;
  bool _feedbackChecked = false;
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  final Connectivity _connectivity = Connectivity();

  static const String _feedbackDismissedKey = 'manjami_feedback_dismissed';
  static const String _feedbackDismissedDateKey =
      'manjami_feedback_dismissed_date';

  @override
  void initState() {
    super.initState();
    _initConnectivity();
    Future.microtask(() {
      ref.read(manjamiProvider.notifier).init();
    });
  }

  void _updateInternet(List<ConnectivityResult> results) {
    if (!mounted) return;
    final connected =
        results.isNotEmpty &&
        (results.contains(ConnectivityResult.wifi) ||
            results.contains(ConnectivityResult.mobile));
    setState(() => _hasInternet = connected);
    if (!mounted) return;
    ref.read(manjamiProvider.notifier).setInternet(connected);
  }

  Future<void> _initConnectivity() async {
    final results = await _connectivity.checkConnectivity();
    _updateInternet(results);
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      _updateInternet,
    );
  }

  // ══════════════════════════════════════════════════════════════
  // FEEDBACK DISMISSED CHECK
  // ══════════════════════════════════════════════════════════════
  Future<bool> _wasFeedbackDismissedToday() async {
    final prefs = await SharedPreferences.getInstance();
    final dismissed = prefs.getBool(_feedbackDismissedKey) ?? false;
    if (!dismissed) return false;
    final dismissedDate = prefs.getString(_feedbackDismissedDateKey) ?? '';
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return dismissedDate == today;
  }

  Future<void> _markFeedbackDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    await prefs.setBool(_feedbackDismissedKey, true);
    await prefs.setString(_feedbackDismissedDateKey, today);
  }

  Future<void> _clearFeedbackDismissed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_feedbackDismissedKey);
    await prefs.remove(_feedbackDismissedDateKey);
  }

  // ══════════════════════════════════════════════════════════════
  // FEEDBACK CHECK
  // ══════════════════════════════════════════════════════════════
  Future<void> _checkFeedbackStatus() async {
    if (_feedbackChecked) return;
    _feedbackChecked = true;

    final dismissedToday = await _wasFeedbackDismissedToday();
    if (dismissedToday) return;

    final state = ref.read(manjamiProvider);
    final manjamiBinData = state.data;
    if (manjamiBinData == null) return;

    final isArabic = ref.read(languageProvider).isRTL;
    final String deviceID = await getAppDeviceId();
    final loginRole = manjamiBinData.loginRole;
    String? financeNo;

    if (loginRole == "Employee") {
      financeNo = manjamiBinData.empBinDetails?.first.encryptedFinanceNo;
    } else if (loginRole == "Schools" ||
        loginRole == "Govt" ||
        loginRole == "Hotels") {
      final building =
          (manjamiBinData.buildingDetails != null &&
              manjamiBinData.buildingDetails!.isNotEmpty)
          ? manjamiBinData.buildingDetails!.first
          : null;
      financeNo = building?.encryptedFinanceNo ?? building?.id;
    }

    if (financeNo == null || financeNo.isEmpty) return;

    try {
      final result = await Apis.getlastRequestFeedback(
        financeNo: financeNo,
        requestTypeID: manjamiReqType,
        customerType: loginRole!,
        deviceID: deviceID,
      );
      if (result == null) return;
      final bool isSuccess = result['IsSucsess'] ?? false;
      if (!isSuccess) return;
      final typeList = result['TypeList'];
      if (typeList == null) return;
      final bool lastReqRated = typeList['LastReqRated'] ?? true;

      if (!lastReqRated && mounted) {
        final String lastReqId = typeList['LastReqid']?.toString() ?? '';
        _showFeedbackPopup(lastReqId, isArabic);
      }
    } catch (e) {
      debugPrint("❌ _checkFeedbackStatus ERROR: $e");
    }
  }

  // ══════════════════════════════════════════════════════════════
  // FEEDBACK POPUP
  // ══════════════════════════════════════════════════════════════
  void _showFeedbackPopup(String lastReqId, bool isArabic) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Feedback',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 400),
      transitionBuilder: (ctx, anim1, anim2, child) {
        final curved = CurvedAnimation(
          parent: anim1,
          curve: Curves.easeOutBack,
        );
        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 6 * anim1.value,
            sigmaY: 6 * anim1.value,
          ),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1.0).animate(curved),
            child: FadeTransition(opacity: anim1, child: child),
          ),
        );
      },
      pageBuilder: (ctx, anim1, anim2) {
        return _FeedbackDialog(
          lastReqId: lastReqId,
          isArabic: isArabic,
          scheme: scheme,
          isDark: isDark,
          onSubmit: (smiley) {
            Navigator.pop(ctx);
            _submitFeedback(lastReqId, smiley);
          },
          onDismiss: () {
            Navigator.pop(ctx);
            _markFeedbackDismissed();
          },
        );
      },
    );
  }

  // ══════════════════════════════════════════════════════════════
  // SUBMIT FEEDBACK
  // ══════════════════════════════════════════════════════════════
  Future<void> _submitFeedback(String lastReqId, String smiley) async {
    final state = ref.read(manjamiProvider);
    final manjamiBinData = state.data;
    if (manjamiBinData == null) return;

    final isArabic = ref.read(languageProvider).isRTL;
    final t = ref.read(languageProvider.notifier);

    try {
      final String deviceID = await getAppDeviceId();
      final loginRole = manjamiBinData.loginRole ?? 'Employee';

      String? financeNo;
      if (loginRole == "Employee") {
        financeNo = manjamiBinData.empBinDetails?.first.finance;
      } else if (loginRole == "Schools" ||
          loginRole == "Hotels" ||
          loginRole == "Govt") {
        financeNo =
            (manjamiBinData.buildingDetails != null &&
                manjamiBinData.buildingDetails!.isNotEmpty)
            ? manjamiBinData.buildingDetails!.first.id
            : null;
      }

      if (financeNo == null || financeNo.isEmpty) return;

      final result = await Apis.sendServiceFeedBack(
        financeNo: financeNo,
        requestTypeID: lastReqId,
        customerType: loginRole,
        deviceID: deviceID,
        feedback: smiley,
      );

      if (!mounted) return;

      if (result != null && (result['IsSucsess'] ?? false)) {
        await _clearFeedbackDismissed();
        _showThankYouDialog(isArabic, t);
      }
    } catch (e) {
      debugPrint("❌ submitFeedback ERROR: $e");
    }
  }

  // ══════════════════════════════════════════════════════════════
  // THANK YOU DIALOG
  // ══════════════════════════════════════════════════════════════
  void _showThankYouDialog(bool isArabic, LanguageNotifier t) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'ThankYou',
      barrierColor: Colors.black45,
      transitionDuration: const Duration(milliseconds: 350),
      transitionBuilder: (ctx, anim1, anim2, child) {
        final curved = CurvedAnimation(
          parent: anim1,
          curve: Curves.easeOutBack,
        );
        return ScaleTransition(
          scale: Tween<double>(begin: 0.7, end: 1.0).animate(curved),
          child: FadeTransition(opacity: anim1, child: child),
        );
      },
      pageBuilder: (ctx, anim1, anim2) {
        return Directionality(
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 40),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
              decoration: BoxDecoration(
                color: isDark ? scheme.surfaceContainer : Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: isDark
                      ? kGradMiddle.withValues(alpha: .3)
                      : scheme.outlineVariant.withValues(alpha: .6),
                ),
                boxShadow: [
                  BoxShadow(
                    color: isDark
                        ? kGradMiddle.withValues(alpha: .2)
                        : kGradMiddle.withValues(alpha: .15),
                    blurRadius: 40,
                    offset: const Offset(0, 16),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? .3 : .06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.elasticOut,
                      builder: (_, val, child) =>
                          Transform.scale(scale: val, child: child),
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [Color(0xFF22C55E), Color(0xFF16A34A)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF16A34A)
                                  .withValues(alpha: .35),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 44,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      t.t('manjami.thankYou'),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      t.t('manjami.feedbackSuccess'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: scheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 28),
                    GestureDetector(
                      onTap: () => Navigator.pop(ctx),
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
                        child: Center(
                          child: Text(
                            t.t('manjami.done'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.3,
                            ),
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
      },
    );
  }

  // ══════════════════════════════════════════════════════════════
  // SNACKBAR
  // ══════════════════════════════════════════════════════════════
  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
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
              child: Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: Colors.white,
                size: 16,
              ),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 6,
      ),
    );
  }

  void _showErrorBottomSheet(String message) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = ref.read(languageProvider).isRTL;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          decoration: BoxDecoration(
            color: isDark ? scheme.surfaceContainerHigh : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? .3 : .06),
                blurRadius: 24,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.onSurfaceVariant.withValues(alpha: .3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFFDC2626)
                          .withValues(alpha: isDark ? .2 : .12),
                      const Color(0xFFDC2626)
                          .withValues(alpha: isDark ? .1 : .05),
                    ],
                  ),
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  size: 40,
                  color: Color(0xFFDC2626),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                ref.read(languageProvider.notifier).t('common.error'),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              GestureDetector(
                onTap: () => Navigator.pop(ctx),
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
                  child: Center(
                    child: Text(
                      ref.read(languageProvider.notifier).t('common.ok'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: MediaQuery.of(ctx).viewPadding.bottom),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    super.dispose();
  }

  // ══════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(manjamiProvider);
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.watch(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    ref.listen<ManjamiState>(manjamiProvider, (prev, next) {
      if (!mounted) return;

      if (prev?.data == null && next.data != null && !_feedbackChecked) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _checkFeedbackStatus();
        });
      }

      // ── Success → show bottom sheet ──
      if (next.successEvent != null &&
          next.successEvent != prev?.successEvent) {
        ref.read(manjamiProvider.notifier).clearEvents();
        showSuccessBottomSheet(
          context,
          message: t.t('manjami.submitSuccess'),
          refNo: next.successEvent!,
          isAr: isArabic,
        ).then((_) {
          ref.read(manjamiProvider.notifier).refresh();
        });
      }

      // ── Error → show bottom sheet ──
      if (next.errorEvent != null && next.errorEvent != prev?.errorEvent) {
        ref.read(manjamiProvider.notifier).clearEvents();
        _showErrorBottomSheet(next.errorEvent!);
      }
    });

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('manjami.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('manjami.category'),
              icon: Icons.recycling_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: widget.onBack ?? () => Navigator.pop(context),
            ),
            Expanded(
              child: RefreshIndicator(
                color: kGradMiddle,
                onRefresh: () async {
                  _feedbackChecked = false;
                  await ref.read(manjamiProvider.notifier).refresh();
                },
                child: _buildBody(state, isArabic, t, scheme, isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    ManjamiState state,
    bool isArabic,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    if (state.isLoading) return _buildLoadingState(t, scheme);
    if (state.error != null) return buildErrorState(isArabic, ref);
    if (state.user == null) return _buildLoadingState(t, scheme);
    return buildContentState(
      isArabic,
      context,
      ref,
      state.user!.encryptedUserID,
    );
  }

  Widget _buildLoadingState(LanguageNotifier t, ColorScheme scheme) {
    return ListView(
      children: [
        const SizedBox(height: 40),
        const Center(
          child: SizedBox(
            width: 36,
            height: 36,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: kGradMiddle,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            t.t('manjami.loading'),
            style: TextStyle(
              fontSize: 13,
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// FEEDBACK DIALOG
// ═══════════════════════════════════════════════════════════════
class _FeedbackDialog extends ConsumerStatefulWidget {
  final String lastReqId;
  final bool isArabic;
  final ColorScheme scheme;
  final bool isDark;
  final void Function(String smiley) onSubmit;
  final VoidCallback onDismiss;

  const _FeedbackDialog({
    required this.lastReqId,
    required this.isArabic,
    required this.scheme,
    required this.isDark,
    required this.onSubmit,
    required this.onDismiss,
  });

  @override
  ConsumerState<_FeedbackDialog> createState() => _FeedbackDialogState();
}

class _FeedbackDialogState extends ConsumerState<_FeedbackDialog> {
  String _selected = '';

  static const _options = [
    _FeedbackOption('SAD', '😞', 'Unhappy', 'غير راضٍ', Color(0xFFEF4444)),
    _FeedbackOption('NEUTRAL', '😐', 'Neutral', 'محايد', Color(0xFFF59E0B)),
    _FeedbackOption('HAPPY', '😊', 'Happy', 'راضٍ', Color(0xFF22C55E)),
  ];

  void _selectOption(String value) {
    setState(() => _selected = value);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = widget.scheme;
    final isDark = widget.isDark;

    return Directionality(
      textDirection: widget.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 28),
          decoration: BoxDecoration(
            color: isDark ? scheme.surfaceContainer : Colors.white,
            borderRadius: BorderRadius.circular(28),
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
                blurRadius: 48,
                offset: const Offset(0, 20),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? .3 : .06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Gradient Header ──
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 28,
                    horizontal: 24,
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [kGradStart, kGradMiddle, kGradEnd],
                    ),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(28),
                      topRight: Radius.circular(28),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.rate_review_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        ref.read(languageProvider.notifier).t('rate.title'),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        ref
                            .read(languageProvider.notifier)
                            .t('rate.helpsImprove'),
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: .8),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Body ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  child: Column(
                    children: [
                      Text(
                        ref
                            .read(languageProvider.notifier)
                            .t('rate.lastExperience'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // ── Smiley Options ──
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: _options.map((opt) {
                          final isActive = _selected == opt.value;
                          return GestureDetector(
                            onTap: () => _selectOption(opt.value),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeOutCubic,
                              width: 88,
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? opt.color.withValues(
                                        alpha: isDark ? .15 : .08,
                                      )
                                    : isDark
                                    ? scheme.surfaceContainerHighest
                                    : scheme.surfaceContainerLowest,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isActive
                                      ? opt.color.withValues(alpha: .5)
                                      : isDark
                                      ? scheme.outlineVariant.withValues(
                                          alpha: .5,
                                        )
                                      : scheme.outlineVariant.withValues(
                                          alpha: .6,
                                        ),
                                  width: isActive ? 2 : 1,
                                ),
                                boxShadow: isActive
                                    ? [
                                        BoxShadow(
                                          color: opt.color.withValues(
                                            alpha: isDark ? .25 : .15,
                                          ),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ]
                                    : [],
                              ),
                              child: Column(
                                children: [
                                  AnimatedScale(
                                    scale: isActive ? 1.2 : 1.0,
                                    duration: const Duration(milliseconds: 250),
                                    curve: Curves.easeOutBack,
                                    child: Text(
                                      opt.emoji,
                                      style: const TextStyle(fontSize: 36),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    widget.isArabic ? opt.labelAr : opt.labelEn,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: isActive
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isActive
                                          ? opt.color
                                          : scheme.onSurfaceVariant,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 32),

                      // ── Submit Button ──
                      GestureDetector(
                        onTap: _selected.isEmpty
                            ? null
                            : () => widget.onSubmit(_selected),
                        child: AnimatedOpacity(
                          opacity: _selected.isEmpty ? 0.45 : 1.0,
                          duration: const Duration(milliseconds: 200),
                          child: Container(
                            width: double.infinity,
                            height: 52,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [kGradStart, kGradMiddle, kGradEnd],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: _selected.isEmpty
                                  ? null
                                  : [
                                      BoxShadow(
                                        color: kGradMiddle.withValues(
                                          alpha: .3,
                                        ),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.send_rounded,
                                  size: 18,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  ref
                                      .read(languageProvider.notifier)
                                      .t('rate.submitFeedback'),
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
                      ),

                      const SizedBox(height: 12),

                      // ── Dismiss button ──
                      GestureDetector(
                        onTap: widget.onDismiss,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Text(
                            ref
                                .read(languageProvider.notifier)
                                .t('common.notNow'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedbackOption {
  final String value;
  final String emoji;
  final String labelEn;
  final String labelAr;
  final Color color;
  const _FeedbackOption(
    this.value,
    this.emoji,
    this.labelEn,
    this.labelAr,
    this.color,
  );
}
