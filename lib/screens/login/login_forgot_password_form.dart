import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/helper/password_policy.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/login/policy_info_row.dart';
import 'package:smartfujairah/screens/login/login_enums.dart';
import 'package:smartfujairah/screens/login/login_shared_widgets.dart';

class ForgotPasswordForm extends ConsumerStatefulWidget {
  final String customerType;
  final String prefillUsername;
  final VoidCallback onBack;
  final VoidCallback onPasswordUpdated;
  final bool forcePasswordUpdate;

  const ForgotPasswordForm({
    super.key,
    required this.customerType,
    required this.prefillUsername,
    required this.onBack,
    required this.onPasswordUpdated,
    this.forcePasswordUpdate = false,
  });

  @override
  ConsumerState<ForgotPasswordForm> createState() => _ForgotPasswordFormState();
}

class _ForgotPasswordFormState extends ConsumerState<ForgotPasswordForm> {
  // ForgotStep _forgotStep = ForgotStep.enterUsername;
  late ForgotStep _forgotStep;

  bool _forgotLoading = false;

  String _userMobile = '';
  String _maskedMobile = '';
  final String _forgotToken = '';

  final _forgotUsernameCtr = TextEditingController();
  final _otpCtr = TextEditingController();
  final _newPasswordCtr = TextEditingController();
  final _confirmPasswordCtr = TextEditingController();
  bool _showNewPassword = false;
  bool _showConfirmPassword = false;

  @override
  void initState() {
    super.initState();

    _forgotUsernameCtr.text = widget.prefillUsername;

    _forgotStep = widget.forcePasswordUpdate
        ? ForgotStep.updatePassword
        : ForgotStep.enterUsername;
  }

  @override
  void dispose() {
    _forgotUsernameCtr.dispose();
    _otpCtr.dispose();
    _newPasswordCtr.dispose();
    _confirmPasswordCtr.dispose();
    super.dispose();
  }

  String _maskMobile(String mobile) {
    if (mobile.length < 7) return mobile;
    final code = mobile.substring(0, 3);
    final lastDig = mobile.substring(mobile.length - 3);
    return '$code****$lastDig';
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    showLoginSnack(context, msg, isError: isError);
  }

  // ── Step 1: Get user mobile ──
  Future<void> _handleGetUserMobile() async {
    final t = ref.read(languageProvider.notifier);
    final username = _forgotUsernameCtr.text.trim();
    if (username.isEmpty) {
      _showSnack(t.t('login.enterUsername'), isError: true);
      return;
    }
    setState(() => _forgotLoading = true);
    try {
      final res = await Apis.getUserNumber(
        username: username,
        customerType: widget.customerType,
      );
      if (res['success'] == true && mounted) {
        final mobile = (res['mobile'] ?? '').toString();
        final apiMessage = (res['message'] ?? '').toString();
        setState(() {
          _userMobile = mobile;
          if (apiMessage.contains('*')) {
            final match = RegExp(r'(\d+\*+\d+)').firstMatch(apiMessage);
            _maskedMobile = match?.group(0) ?? _maskMobile(mobile);
          } else {
            _maskedMobile = _maskMobile(mobile);
          }
          _forgotStep = ForgotStep.showMobile;
          _forgotLoading = false;
        });
      } else {
        if (mounted) {
          _showSnack(
            res['message']?.toString() ?? t.t('login.mobileNotFound'),
            isError: true,
          );
        }
      }
    } catch (e) {
      debugPrint('GetUserNumber error: $e');
      if (mounted) _showSnack(t.t('login.somethingWentWrong'), isError: true);
    } finally {
      if (mounted) setState(() => _forgotLoading = false);
    }
  }

  // ── Step 2: Generate OTP (confirm dialog) ──
  void _handleGenerateOtp() {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = ref.read(languageProvider).isRTL;
    final t = ref.read(languageProvider.notifier);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        bool sending = false;
        return StatefulBuilder(
          builder: (_, setDialogState) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            backgroundColor: isDark
                ? scheme.surfaceContainerHigh
                : scheme.surfaceContainerLowest,
            titlePadding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
            contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            actionsPadding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            title: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        kGradStart.withValues(alpha: .12),
                        kGradEnd.withValues(alpha: .06),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: kGradStart.withValues(alpha: .15),
                    ),
                  ),
                  child: const Icon(
                    Icons.sms_rounded,
                    size: 28,
                    color: kGradStart,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  t.t('login.sendOtp'),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  t.t('login.sendOtpToNumber'),
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: kGradStart.withValues(alpha: isDark ? .08 : .04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: kGradStart.withValues(alpha: .15),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: kGradStart.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.phone_android_rounded,
                          size: 16,
                          color: kGradStart,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _maskedMobile,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: scheme.onSurface,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  t.t('login.wantToProceed'),
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            actions: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GestureDetector(
                    onTap: sending
                        ? null
                        : () async {
                            setDialogState(() => sending = true);
                            try {
                              final res = await Apis.generatePinCode(
                                mobileNumber: _userMobile,
                                customerType: widget.customerType,
                                username: _forgotUsernameCtr.text.trim(),
                              );
                              if (res['success'] == true && mounted) {
                                Navigator.pop(ctx);
                                setState(
                                  () => _forgotStep = ForgotStep.enterOtp,
                                );
                                _showSnack(
                                  res['message']?.toString() ??
                                      t.t('login.otpSentShort'),
                                  isError: false,
                                );
                              } else {
                                Navigator.pop(ctx);
                                _showSnack(
                                  res['message']?.toString() ??
                                      t.t('login.otpSendFailedShort'),
                                  isError: true,
                                );
                              }
                            } catch (e) {
                              debugPrint('GeneratePinCode error: $e');
                              Navigator.pop(ctx);
                              _showSnack(
                                t.t('login.somethingWentWrong'),
                                isError: true,
                              );
                            }
                          },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        gradient: sending
                            ? null
                            : const LinearGradient(
                                colors: [kGradStart, kGradMiddle, kGradEnd],
                              ),
                        color: sending
                            ? kGradMiddle.withValues(alpha: .4)
                            : null,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: sending
                            ? null
                            : [
                                BoxShadow(
                                  color: kGradMiddle.withValues(alpha: .25),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                      ),
                      child: Center(
                        child: sending
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                t.t('login.sendOtp'),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: sending ? null : () => Navigator.pop(ctx),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest.withValues(
                          alpha: isDark ? .3 : .5,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: scheme.outlineVariant.withValues(alpha: .3),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          t.t('common.cancel'),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Step 3: Verify OTP ──
  Future<void> _handleVerifyOtp() async {
    final t = ref.read(languageProvider.notifier);
    final otp = _otpCtr.text.trim();
    if (otp.isEmpty || otp.length < 5) {
      _showSnack(
        otp.isEmpty ? t.t('login.enterOtp') : t.t("_enterOTPValidDigit"),
        isError: true,
      );
      return;
    }
    setState(() => _forgotLoading = true);
    try {
      final res = await Apis.verifyPinCode(
        pinCode: otp,
        customerType: widget.customerType,
        username: _forgotUsernameCtr.text.trim(),
      );
      if (res['success'] == true && mounted) {
        setState(() {
          _forgotStep = ForgotStep.updatePassword;
          _forgotLoading = false;
        });
      } else {
        if (mounted) {
          _showSnack(
            res['message']?.toString() ?? 'Wrong PIN Code',
            isError: true,
          );
        }
      }
    } catch (e) {
      debugPrint('VerifyPinCode error: $e');
      if (mounted) _showSnack(t.t('login.somethingWentWrong'), isError: true);
    } finally {
      if (mounted) setState(() => _forgotLoading = false);
    }
  }

  // ── Step 4: Update Password ──
  Future<void> _handleUpdatePassword() async {
    final t = ref.read(languageProvider.notifier);
    final isArabic = ref.read(languageProvider).isRTL;

    final newPassword = _newPasswordCtr.text.trim();
    final confirmPassword = _confirmPasswordCtr.text.trim();

    if (!PasswordPolicy.hasMinimumLength(newPassword)) {
      _showSnack(t.t('login.passwordTooShort'), isError: true);
      return;
    }

    if (!PasswordPolicy.hasUppercase(newPassword)) {
      _showSnack(t.t('login.needUppercase'), isError: true);
      return;
    }

    if (!PasswordPolicy.hasLowercase(newPassword)) {
      _showSnack(t.t('login.needLowercase'), isError: true);
      return;
    }

    if (!PasswordPolicy.hasNumber(newPassword)) {
      _showSnack(t.t('login.needNumber'), isError: true);
      return;
    }

    if (!PasswordPolicy.hasSpecialCharacter(newPassword)) {
      _showSnack(t.t('login.needSpecial'), isError: true);
      return;
    }

    if (newPassword != confirmPassword) {
      _showSnack(t.t('login.passwordMismatch'), isError: true);
      return;
    }

    setState(() => _forgotLoading = true);

    try {
      final res = await Apis.updatePassword(
        username: _forgotUsernameCtr.text.trim(),
        customerType: widget.customerType,
        newPassword: newPassword,
      );

      if (!mounted) return;

      if (res['success'] == true) {
        widget.onPasswordUpdated();
      } else {
        _showSnack(
          res['message']?.toString() ?? t.t('login.unableUpdatePassword'),
          isError: true,
        );
      }
    } catch (e) {
      debugPrint('Update password error: $e');

      if (mounted) {
        _showSnack(t.t('login.somethingWentWrong'), isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _forgotLoading = false);
      }
    }
  }

  void _handleBack() {
    switch (_forgotStep) {
      case ForgotStep.updatePassword:
        setState(() {
          _forgotStep = ForgotStep.verifyOtp;
          _newPasswordCtr.clear();
          _confirmPasswordCtr.clear();
        });
        break;
      case ForgotStep.verifyOtp:
        setState(() => _forgotStep = ForgotStep.enterOtp);
        break;
      case ForgotStep.enterOtp:
        setState(() {
          _forgotStep = ForgotStep.showMobile;
          _otpCtr.clear();
        });
        break;
      case ForgotStep.showMobile:
        setState(() => _forgotStep = ForgotStep.enterUsername);
        break;
      case ForgotStep.enterUsername:
        widget.onBack();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = ref.read(languageProvider).isRTL;
    final stepIndex = _forgotStep.index;

    return loginCardWrap(
      scheme,
      isDark,
      children: [
        // ── Icon ──
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [kGradStart, kGradEnd],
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
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Icon(
              _forgotStep == ForgotStep.enterUsername
                  ? Icons.lock_reset_rounded
                  : _forgotStep == ForgotStep.showMobile
                  ? Icons.phone_android_rounded
                  : _forgotStep == ForgotStep.enterOtp
                  ? Icons.sms_rounded
                  : _forgotStep == ForgotStep.verifyOtp
                  ? Icons.verified_rounded
                  : Icons.lock_open_rounded,
              key: ValueKey(_forgotStep),
              size: 26,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 10),

        // ── Title ──
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            _forgotStep == ForgotStep.enterUsername
                ? t.t('login.forgotPassword')
                : _forgotStep == ForgotStep.showMobile
                ? t.t('login.registeredMobile')
                : _forgotStep == ForgotStep.enterOtp
                ? t.t('login.enterOtpTitle')
                : _forgotStep == ForgotStep.verifyOtp
                ? t.t('login.verifyOtpTitle')
                : t.t('login.updatePasswordTitle'),
            key: ValueKey('title_$_forgotStep'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 4),

        // ── Subtitle ──
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            _forgotStep == ForgotStep.enterUsername
                ? t.t('login.enterUsernameToContinue')
                : _forgotStep == ForgotStep.showMobile
                ? t.t('login.tapGenerateOtp')
                : _forgotStep == ForgotStep.enterOtp
                ? t
                      .t('login.enterOtpSentTo')
                      .replaceAll('{mobile}', _maskedMobile)
                : _forgotStep == ForgotStep.verifyOtp
                ? t.t('login.confirmOtpTapVerify')
                : t.t('login.enterNewPassword'),
            key: ValueKey('sub_$_forgotStep'),
            style: TextStyle(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 12),

        // ── Step Indicator ──
        if (!widget.forcePasswordUpdate) ...[
          _buildStepIndicator(stepIndex, scheme, isDark, isArabic),
          const SizedBox(height: 18),
        ] else ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: isDark ? .10 : .06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.withValues(alpha: .25)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.schedule_rounded,
                  color: Colors.orange.shade700,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    t.t('login.passwordExpiredContinue'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.orange.shade800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
        ],

        const SizedBox(height: 18),

        // ── Step Content ──
        if (_forgotStep == ForgotStep.enterUsername)
          _buildEnterUsername(isArabic, scheme, isDark),
        if (_forgotStep == ForgotStep.showMobile)
          _buildShowMobile(isArabic, scheme, isDark),
        if (_forgotStep == ForgotStep.enterOtp)
          _buildEnterOtp(isArabic, scheme, isDark),
        if (_forgotStep == ForgotStep.verifyOtp)
          _buildVerifyOtp(isArabic, scheme, isDark),
        if (_forgotStep == ForgotStep.updatePassword)
          _buildUpdatePassword(isArabic, scheme, isDark),

        const SizedBox(height: 14),

        // ── Back to login ──
        GestureDetector(
          onTap: widget.onBack,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isArabic
                    ? Icons.arrow_forward_rounded
                    : Icons.arrow_back_rounded,
                size: 14,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Text(
                t.t('login.backToLogin'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════════════
  // STEP BUILDERS (keeping them here since they use local state)
  // ════════════════════════════════════════════════════════

  Widget _buildEnterUsername(bool isArabic, ColorScheme scheme, bool isDark) {
    final t = ref.read(languageProvider.notifier);
    return Column(
      children: [
        loginThemedField(
          label: t.t('login.username'),
          hint: t.t('login.enterUsername'),
          controller: _forgotUsernameCtr,
          icon: Icons.person_outline_rounded,
          scheme: scheme,
          isDark: isDark,
          accentColor: kGradStart,
        ),
        const SizedBox(height: 16),
        loginGradientBtn(
          label: _forgotLoading
              ? t.t('login.searching')
              : t.t('common.continue'),
          isLoading: _forgotLoading,
          onTap: _forgotLoading ? null : _handleGetUserMobile,
        ),
      ],
    );
  }

  Widget _buildShowMobile(bool isArabic, ColorScheme scheme, bool isDark) {
    final t = ref.read(languageProvider.notifier);
    return Column(
      children: [
        // Username chip
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: kGradStart.withValues(alpha: isDark ? .08 : .04),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: kGradStart.withValues(alpha: .15)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: kGradStart.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  size: 14,
                  color: kGradStart,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.t('login.username'),
                      style: TextStyle(
                        fontSize: 10,
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      _forgotUsernameCtr.text.trim(),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () =>
                    setState(() => _forgotStep = ForgotStep.enterUsername),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: scheme.onSurfaceVariant.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    Icons.edit_rounded,
                    size: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Mobile number display
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.green.withValues(alpha: isDark ? .08 : .04),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.green.withValues(alpha: .2)),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: .12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.phone_android_rounded,
                  size: 24,
                  color: Colors.green.shade600,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                t.t('login.registeredMobileNumber'),
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.green.shade700,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _maskedMobile,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Colors.green.shade800,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                t.t('login.otpWillBeSent'),
                style: TextStyle(fontSize: 10, color: Colors.green.shade600),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        loginGradientBtn(
          label: t.t('login.generateOtp'),
          isLoading: false,
          onTap: _handleGenerateOtp,
        ),
      ],
    );
  }

  Widget _buildEnterOtp(bool isArabic, ColorScheme scheme, bool isDark) {
    final t = ref.read(languageProvider.notifier);
    return Column(
      children: [
        // Mobile chip
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.green.withValues(alpha: isDark ? .08 : .04),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.green.withValues(alpha: .2)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 14,
                  color: Colors.green.shade600,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.t('login.otpSentTo'),
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.green.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      _maskedMobile,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Colors.green.shade800,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // OTP input
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.t('login.verificationCodeOtp'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _otpCtr,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: TextStyle(
                fontSize: 28,
                letterSpacing: 12,
                fontWeight: FontWeight.w900,
                color: kGradStart,
              ),
              decoration: InputDecoration(
                counterText: '',
                filled: true,
                fillColor: scheme.surfaceContainerHighest.withValues(
                  alpha: isDark ? .3 : .5,
                ),
                hintText: '• • • • • •',
                hintStyle: TextStyle(
                  color: scheme.onSurfaceVariant.withValues(alpha: .2),
                  letterSpacing: 10,
                  fontSize: 24,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: kGradMiddle, width: 2),
                ),
                prefixIcon: Container(
                  margin: const EdgeInsets.all(8),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        kGradStart.withValues(alpha: .12),
                        kGradEnd.withValues(alpha: .06),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.pin_rounded,
                    size: 16,
                    color: kGradStart,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        loginGradientBtn(
          label: t.t('common.continue'),
          isLoading: false,
          onTap: () {
            if (_otpCtr.text.trim().isEmpty) {
              _showSnack(t.t('login.enterOtpCodeShort'), isError: true);
              return;
            }
            setState(() => _forgotStep = ForgotStep.verifyOtp);
          },
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: _handleGenerateOtp,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.refresh_rounded, size: 14, color: kGradStart),
              const SizedBox(width: 4),
              Text(
                t.t('login.resendOtp'),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: kGradStart,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVerifyOtp(bool isArabic, ColorScheme scheme, bool isDark) {
    final t = ref.read(languageProvider.notifier);
    return Column(
      children: [
        // OTP entered badge
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: kGradStart.withValues(alpha: isDark ? .08 : .04),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: kGradStart.withValues(alpha: .15)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: kGradStart.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: const Icon(
                  Icons.sms_rounded,
                  size: 14,
                  color: kGradStart,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.t('login.otpEntered'),
                      style: TextStyle(
                        fontSize: 10,
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      _otpCtr.text.trim().replaceRange(
                        0,
                        _otpCtr.text.trim().length > 2
                            ? _otpCtr.text.trim().length - 2
                            : 0,
                        '•' *
                            (_otpCtr.text.trim().length > 2
                                ? _otpCtr.text.trim().length - 2
                                : 0),
                      ),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                        letterSpacing: 4,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _forgotStep = ForgotStep.enterOtp),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: scheme.onSurfaceVariant.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    Icons.edit_rounded,
                    size: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Info text
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.amber.withValues(alpha: isDark ? .08 : .04),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.amber.withValues(alpha: .2)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: Colors.amber.shade700,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  t.t('login.tapVerifyHint'),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.amber.shade800,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        loginGradientBtn(
          label: _forgotLoading
              ? t.t('login.verifying')
              : t.t('login.verifyOtp'),
          isLoading: _forgotLoading,
          onTap: _forgotLoading ? null : _handleVerifyOtp,
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: _handleGenerateOtp,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.refresh_rounded, size: 14, color: kGradStart),
              const SizedBox(width: 4),
              Text(
                t.t('login.resendOtp'),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: kGradStart,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUpdatePassword(bool isArabic, ColorScheme scheme, bool isDark) {
    final t = ref.read(languageProvider.notifier);
    return Column(
      children: [
        // Verified badge
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.green.withValues(alpha: isDark ? .08 : .04),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.green.withValues(alpha: .2)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(
                  Icons.verified_rounded,
                  size: 14,
                  color: Colors.green.shade600,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t.t('login.verifiedEnterNew'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.green.shade700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        loginPasswordField(
          label: t.t('login.newPassword'),
          hint: t.t('login.enterNewPasswordHint'),
          controller: _newPasswordCtr,
          showPassword: _showNewPassword,
          onToggle: () => setState(() => _showNewPassword = !_showNewPassword),
          scheme: scheme,
          isDark: isDark,
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 12),
        loginPasswordField(
          label: t.t('login.confirmPassword'),
          hint: t.t('login.reenterPassword'),
          controller: _confirmPasswordCtr,
          showPassword: _showConfirmPassword,
          onToggle: () =>
              setState(() => _showConfirmPassword = !_showConfirmPassword),
          scheme: scheme,
          isDark: isDark,
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 6),
        // Password requirements
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: isDark ? .06 : .03),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.blue.withValues(alpha: .1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.t('login.passwordRequirements'),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.blue.shade700,
                ),
              ),
              const SizedBox(height: 4),
              loginReqRow(
                t.t('login.atLeast8Chars'),
                PasswordPolicy.hasMinimumLength(_newPasswordCtr.text),
              ),
              loginReqRow(
                t.t('login.oneUppercase'),
                PasswordPolicy.hasUppercase(_newPasswordCtr.text),
              ),
              loginReqRow(
                t.t('login.oneLowercase'),
                PasswordPolicy.hasLowercase(_newPasswordCtr.text),
              ),
              loginReqRow(
                t.t('login.oneNumeric'),
                PasswordPolicy.hasNumber(_newPasswordCtr.text),
              ),
              loginReqRow(
                t.t('login.oneSpecial'),
                PasswordPolicy.hasSpecialCharacter(_newPasswordCtr.text),
              ),
              loginReqRow(
                t.t('login.passwordsMatch'),
                _newPasswordCtr.text.isNotEmpty &&
                    _newPasswordCtr.text == _confirmPasswordCtr.text,
              ),
              const SizedBox(height: 8),
              policyInfoRow(
                Icons.history_rounded,
                t.t('login.noReuseLast5'),
                scheme,
              ),
              policyInfoRow(
                Icons.event_repeat_rounded,
                t.t('login.expires90Days'),
                scheme,
              ),
              policyInfoRow(
                Icons.lock_clock_rounded,
                t.t('login.locksAfter5'),
                scheme,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        loginGradientBtn(
          label: _forgotLoading
              ? t.t('login.updating')
              : t.t('login.updatePasswordTitle'),
          isLoading: _forgotLoading,
          onTap: _forgotLoading ? null : _handleUpdatePassword,
        ),
      ],
    );
  }

  Widget _buildStepIndicator(
    int activeStep,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
  ) {
    final t = ref.read(languageProvider.notifier);
    final steps = [
      {'icon': Icons.person_outline_rounded, 'label': t.t('login.stepUser')},
      {'icon': Icons.phone_android_rounded, 'label': t.t('login.stepMobile')},
      {'icon': Icons.sms_rounded, 'label': 'OTP'},
      {'icon': Icons.verified_rounded, 'label': t.t('login.verify')},
      {'icon': Icons.lock_open_rounded, 'label': t.t('login.stepUpdate')},
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: headerPrimary.withValues(alpha: isDark ? .08 : .04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: headerPrimary.withValues(alpha: .12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(steps.length * 2 - 1, (i) {
          if (i.isOdd) {
            final before = i ~/ 2;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              width: 12,
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: activeStep > before
                    ? headerPrimary
                    : (isDark
                          ? Colors.white.withValues(alpha: .08)
                          : Colors.grey.shade200),
                borderRadius: BorderRadius.circular(1),
              ),
            );
          }
          final idx = i ~/ 2;
          final step = steps[idx];
          final isActive = idx == activeStep;
          final isDone = idx < activeStep;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: (isActive || isDone)
                      ? const LinearGradient(colors: [kGradStart, kGradMiddle])
                      : null,
                  color: (!isActive && !isDone)
                      ? (isDark
                            ? Colors.white.withValues(alpha: .06)
                            : Colors.grey.shade200)
                      : null,
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: kGradMiddle.withValues(alpha: .3),
                            blurRadius: 4,
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  isDone ? Icons.check_rounded : step['icon'] as IconData,
                  size: 10,
                  color: (isActive || isDone)
                      ? Colors.white
                      : (isDark ? Colors.white38 : Colors.grey.shade400),
                ),
              ),
              const SizedBox(width: 3),
              Text(
                step['label'] as String,
                style: TextStyle(
                  fontSize: 8,
                  fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
                  color: isActive ? headerPrimary : scheme.onSurfaceVariant,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
