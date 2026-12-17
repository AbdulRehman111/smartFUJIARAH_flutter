import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/core/constants/colors.dart';

import 'package:smartfujairah/services/uae_pass_service.dart';
import 'package:smartfujairah/screens/login/login_screen_helper.dart';
import 'package:smartfujairah/core/store/application_config.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/core/utils/common.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';
import 'package:smartfujairah/core/utils/utils.dart';
import 'package:smartfujairah/screens/login/uae_pass_web_view.dart';
import 'package:smartfujairah/main.dart' show currentUser;
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/providers/auth_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/service_providers.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/services/analytics_service.dart';
import 'package:smartfujairah/services/biometric_service.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

import 'package:smartfujairah/widgets/login/fade_in_item.dart';

import 'package:smartfujairah/screens/login/login_enums.dart';
import 'package:smartfujairah/screens/login/login_shared_widgets.dart';
import 'package:smartfujairah/screens/login/login_otp_helpers.dart';
import 'package:smartfujairah/screens/login/login_forgot_password_form.dart'
    show ForgotPasswordForm;
import 'package:smartfujairah/screens/login/login_forgot_username_form.dart'
    show ForgotUsernameForm;

class LoginScreen extends ConsumerStatefulWidget {
  final Function(UserType userType, String? userName) onLogin;
  final VoidCallback onBack;
  const LoginScreen({super.key, required this.onLogin, required this.onBack});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  LoginMethod? _selectedMethod;
  final _passwordCtr = TextEditingController();
  final _usernameCtr = TextEditingController();

  bool _showPassword = false;
  bool _loading = false;
  String _error = '';
  bool _autoLoginInProgress = false;

  bool _showForgotPassword = false;
  bool _showForgotUsername = false;
  String _customerType = 'Customer';
  bool _forcePasswordUpdate = false;

  @override
  void initState() {
    super.initState();
    if (UAEPassService.pendingAutoLogin) {
      UAEPassService.pendingAutoLogin = false;
      _autoLoginInProgress = true;
      _selectedMethod = LoginMethod.uaePass;
      _loading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _handleUAEPassLogin();
      });
    }
  }

  @override
  void dispose() {
    _passwordCtr.dispose();
    _usernameCtr.dispose();
    super.dispose();
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    showLoginSnack(context, msg, isError: isError);
  }

  // ══════════════════════════════════════════════════════════════
  // UAE PASS
  // ══════════════════════════════════════════════════════════════

  Future<void> _handleUAEPassLogin() async {
    final languageCode = ref.read(languageProvider).languageCode;

    debugPrint('[UAE PASS][LOGIN] Login button tapped.');
    debugPrint('[UAE PASS][LOGIN] Language: $languageCode');

    AnalyticsService.logEvent(
      'login',
      params: {'method': 'uae_pass', 'status': 'start'},
    );

    if (!mounted) {
      debugPrint('[UAE PASS][LOGIN] Screen is no longer mounted.');
      return;
    }

    setState(() => _loading = true);

    try {
      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (_) => UAEPassWebViewScreen(lang: languageCode),
        ),
      );
    } catch (error) {
      // Avoid logging authorization codes, tokens, or credential-bearing URLs.
      debugPrint(
        '[UAE PASS][LOGIN][ERROR] Login navigation failed: '
        '${error.runtimeType}',
      );
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _autoLoginInProgress = false;
        });

        debugPrint('[UAE PASS][LOGIN] Loading flags reset.');
      }
    }
  }

  // ══════════════════════════════════════════════════════════════
  // CUSTOMER LOGIN
  // ══════════════════════════════════════════════════════════════
  Future<void> _handleCustomerLogin() async {
    final t = ref.read(languageProvider.notifier);
    final username = _usernameCtr.text.trim();
    final password = _passwordCtr.text.trim();
    setState(() => _error = '');

    if (username.isEmpty || password.isEmpty) {
      setState(() => _error = t.t('login.fillAllFields'));
      return;
    }
    setState(() => _loading = true);

    try {
      final User? userData = await ref.read(
        loginUserProvider(
          LoginRequest(
            username: username,
            password: password,
            isCustomer: true,
          ),
        ).future,
      );
      if (userData == null) {
        AnalyticsService.logEvent(
          'login',
          params: {'method': 'customer', 'status': 'fail'},
        );
        _showSnack(t.t('login.invalidCredentials'), isError: true);
        return;
      }
      if (!isOtpRequired(userData)) {
        AnalyticsService.logEvent(
          'login',
          params: {'method': 'customer', 'status': 'success'},
        );
        await _completeLogin(userData);
        return;
      }

      // ── OTP once-a-day check ──
      if (await OtpStorage.isVerifiedToday(userData.id)) {
        AnalyticsService.logEvent(
          'login',
          params: {'method': 'customer', 'status': 'success', 'otp': 'skipped'},
        );
        await _completeLogin(userData);
        return;
      }

      final otpSent = await ref.read(
        sendOtpProvider(
          OtpParams(
            userId: userData.encryptedUserID,
            mobileNo: userData.mobile,
            email: userData.email,
            customerType: userData.customerType,
          ),
        ).future,
      );
      if (!otpSent) {
        _showSnack(t.t('login.otpSendFailed'), isError: true);
        return;
      }
      _showOtpDialogForUser(userData);
    } catch (e) {
      debugPrint('Login Error: $e');
      _showSnack(t.t('login.somethingWentWrong'), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ══════════════════════════════════════════════════════════════
  // COMPANY LOGIN
  // ══════════════════════════════════════════════════════════════
  Future<void> _handleCompanyLogin() async {
    final t = ref.read(languageProvider.notifier);
    final username = _usernameCtr.text.trim();
    final password = _passwordCtr.text.trim();
    setState(() => _error = '');

    if (username.isEmpty || password.isEmpty) {
      setState(() => _error = t.t('login.fillAllFields'));
      return;
    }
    setState(() => _loading = true);

    try {
      final User? userData = await ref.read(
        loginUserProvider(
          LoginRequest(
            username: username,
            password: password,
            isCustomer: false,
          ),
        ).future,
      );
      if (userData == null) {
        AnalyticsService.logEvent(
          'login',
          params: {'method': 'company', 'status': 'fail'},
        );
        _showSnack(t.t('login.invalidCredentials'), isError: true);
        return;
      }
      if (!isOtpRequired(userData)) {
        AnalyticsService.logEvent(
          'login',
          params: {'method': 'company', 'status': 'success'},
        );
        await _completeLogin(userData);
        return;
      }

      // ── OTP once-a-day check ──
      if (await OtpStorage.isVerifiedToday(userData.id)) {
        AnalyticsService.logEvent(
          'login',
          params: {'method': 'company', 'status': 'success', 'otp': 'skipped'},
        );
        await _completeLogin(userData);
        return;
      }

      final otpSent = await ref.read(
        sendOtpProvider(
          OtpParams(
            userId: userData.encryptedUserID,
            mobileNo: userData.mobile,
            email: userData.email,
            customerType: userData.customerType,
          ),
        ).future,
      );
      if (!otpSent) {
        _showSnack(t.t('login.otpSendFailed'), isError: true);
        return;
      }
      _showOtpDialogForUser(userData);
    } catch (e) {
      debugPrint('Login Error: $e');
      _showSnack(t.t('login.somethingWentWrong'), isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ══════════════════════════════════════════════════════════════
  // BIOMETRIC LOGIN
  // ══════════════════════════════════════════════════════════════
  Future<void> _handleBiometricLogin() async {
    final t = ref.read(languageProvider.notifier);

    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = '';
    });

    try {
      final prefs = await SharedPreferences.getInstance();

      final biometricEnabled = prefs.getBool('biometricAuthEnabled') ?? true;

      if (!biometricEnabled) {
        if (!mounted) return;

        setState(() {
          _error = t.t('login.biometricDisabled');
        });

        return;
      }

      AnalyticsService.logEvent(
        'login',
        params: {'method': 'biometric', 'status': 'start'},
      );

      final authenticated = await BiometricService().authenticate();

      if (!authenticated) {
        AnalyticsService.logEvent(
          'login',
          params: {'method': 'biometric', 'status': 'auth_fail'},
        );

        if (mounted) {
          _showSnack(t.t('login.biometricFailed'), isError: true);
        }

        return;
      }

      final partialUser = await UserPreferences.getPartialUser();

      if (partialUser == null) {
        AnalyticsService.logEvent(
          'login',
          params: {'method': 'biometric', 'status': 'no_user'},
        );

        if (!mounted) return;

        setState(() {
          _error = t.t('login.enableBiometricFirst');
        });

        return;
      }

      // ── Customer / Company biometric login ──
      if (partialUser.loginType == '0' || partialUser.loginType == '1') {
        final password = ApplicationConfig.getBioDecryptString(
          partialUser.bioAccess,
          AppConfig.encKey,
        );

        if (password.trim().isEmpty) {
          AnalyticsService.logEvent(
            'login',
            params: {'method': 'biometric', 'status': 'decrypt_fail'},
          );

          if (mounted) {
            _showSnack(t.t('login.enableBiometricFirst'), isError: true);
          }

          return;
        }

        final isCustomer = partialUser.loginType == '0';

        final userData = await ref.read(
          loginUserProvider(
            LoginRequest(
              username: partialUser.username,
              password: password,
              isCustomer: isCustomer,
            ),
          ).future,
        );

        if (userData == null) {
          AnalyticsService.logEvent(
            'login',
            params: {'method': 'biometric', 'status': 'fail'},
          );

          if (mounted) {
            _showSnack(t.t('login.invalidCredentials'), isError: true);
          }

          return;
        }

        AnalyticsService.setUserId(userData.encryptedUserID);

        // _completeLogin checks LastPasswordUpdateDate.
        // If expired, it opens the password-update flow.
        // Otherwise, it saves the session and navigates home.
        await _completeLogin(userData, analyticsMethod: 'biometric');

        return;
      }

      // ── UAE Pass biometric login ──
      // Password-expiry validation does not apply here.
      if (partialUser.loginType == '2') {
        final success = await BiometricService.authenticateUAE(
          partialUser.uuid,
          partialUser.idn,
        );

        if (success) {
          AnalyticsService.logEvent(
            'login',
            params: {'method': 'biometric_uae_pass', 'status': 'success'},
          );

          if (!mounted) return;

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _navigateAfterLogin(null);
          });
        } else {
          AnalyticsService.logEvent(
            'login',
            params: {'method': 'biometric_uae_pass', 'status': 'fail'},
          );

          if (mounted) {
            _showSnack(t.t('login.uaePassFailed'), isError: true);
          }
        }

        return;
      }

      if (mounted) {
        setState(() {
          _error = t.t('login.enableBiometricFirst');
        });
      }
    } catch (e, stackTrace) {
      AnalyticsService.logEvent(
        'login',
        params: {'method': 'biometric', 'status': 'exception'},
      );

      debugPrint('Biometric flow error: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        _showSnack(t.t('login.somethingWentWrong'), isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // ══════════════════════════════════════════════════════════════
  // OTP DIALOG WRAPPER
  // ══════════════════════════════════════════════════════════════
  void _showOtpDialogForUser(User userData) {
    final t = ref.read(languageProvider.notifier);
    showOtpDialog(
      context: context,
      userData: userData,
      otpSentLabel: t.t('login.otpSent'),
      enterOtpLabel: t.t('login.enterOtp'),
      enterOtpCodeError: t.t('login.enterOtpCode'),
      invalidOtpError: t.t('login.invalidOtp'),
      verifyLabel: t.t('login.verify'),
      cancelLabel: t.t('common.cancel'),
      onVerifyOtp: (otp) async {
        return await ref.read(
          verifyOtpProvider(
            VerifyOtpParams(
              userId: userData.encryptedUserID,
              otp: otp,
              customerType: userData.customerType,
            ),
          ).future,
        );
      },
      onVerified: () => _completeLogin(userData),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // NAVIGATION
  // ══════════════════════════════════════════════════════════════
  Future<void> _navigateAfterLogin(User? userData) async {
    if (userData != null) {
      await UserPreferences.saveUser(userData);

      if (!mounted) return;

      ref.read(authProvider.notifier).setUser(userData);
      currentUser.value = userData;
      unawaited(Apis.bindDeviceAfterLogin(userId: userData.id));

      await AnalyticsService.setUserContext(userData);

      AnalyticsService.logEvent(
        'login_success',
        params: {'method': 'biometric'},
      );
    } else {
      unawaited(Apis.bindDeviceAfterLogin());
    }

    final seen = await UserPreferences.isWalkthroughSeen();

    if (!mounted) return;

    if (!seen) {
      context.go('/more/walkthrough', extra: ref.read(languageProvider).isRTL);
    } else {
      context.go('/');
    }
  }

  Future<void> _completeLogin(User userData, {String? analyticsMethod}) async {
    if (requiresPasswordUpdate(userData)) {
      if (!mounted) return;

      _usernameCtr.text = userData.username;

      setState(() {
        _selectedMethod = userData.loginType == '1'
            ? LoginMethod.company
            : LoginMethod.customer;

        _customerType = userData.loginType == '1' ? 'Company' : 'Customer';

        _showForgotUsername = false;
        _forcePasswordUpdate = true;
        _showForgotPassword = true;
        _loading = false;
      });

      _showSnack(
        ref.read(languageProvider.notifier).t('login.passwordExpired'),
        isError: true,
      );

      return;
    }

    final deviceID = await getAppDeviceId();

    final success = await ref.read(
      updateLoginStatusProvider(
        UpdateLoginParams(
          customerID: normalizeEncrypted(userData.encryptedUserID),
          deviceID: deviceID,
          loginStatus: true,
        ),
      ).future,
    );

    if (!success) return;

    await UserPreferences.saveUser(userData);

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      'last_login_${userData.id}',
      DateTime.now().toIso8601String(),
    );

    if (!mounted) return;

    // Update Riverpod immediately.
    ref.read(authProvider.notifier).setUser(userData);

    // Update GoRouter refresh listener.
    currentUser.value = userData;
    unawaited(Apis.bindDeviceAfterLogin(userId: userData.id));

    // Update analytics context.
    await AnalyticsService.setUserContext(userData);

    AnalyticsService.logEvent(
      'login_success',
      params: {
        'method':
            analyticsMethod ??
            (userData.loginType == '1' ? 'company' : 'customer'),
      },
    );

    final seen = await UserPreferences.isWalkthroughSeen();

    if (!mounted) return;

    if (!seen) {
      context.go('/more/walkthrough', extra: ref.read(languageProvider).isRTL);
    } else {
      context.go('/');
    }
  }

  // ══════════════════════════════════════════════════════════════
  // SUCCESS SHEET
  // ══════════════════════════════════════════════════════════════
  void _showUpdateSuccessSheet() {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.read(languageProvider.notifier);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
        decoration: BoxDecoration(
          color: isDark ? scheme.surfaceContainerHigh : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 28),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 600),
              curve: Curves.elasticOut,
              builder: (_, val, child) =>
                  Transform.scale(scale: val, child: child),
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Colors.green.shade400, Colors.green.shade700],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.green.withValues(alpha: 0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 40,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t.t('login.passwordUpdated'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              t.t('login.passwordUpdatedDesc'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.login_rounded, size: 18),
                label: Text(
                  t.t('login.signInNow'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade600,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════
  // HEADER BACK HANDLER
  // ══════════════════════════════════════════════════════════════
  void _handleHeaderBack() {
    if (_showForgotUsername) {
      setState(() => _showForgotUsername = false);
    } else if (_showForgotPassword) {
      setState(() {
        _showForgotPassword = false;
        _forcePasswordUpdate = false;
      });
    } else if (_selectedMethod != null) {
      setState(() {
        _selectedMethod = null;
        _error = '';
      });
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  // ══════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.watch(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_autoLoginInProgress) return _buildAutoLoginScreen(t, scheme, isDark);

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('login.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('login.secureAccess'),
              icon: Icons.lock_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: _handleHeaderBack,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                child: Column(
                  children: [
                    _buildLogo(t, scheme, isDark),
                    const SizedBox(height: 12),
                    _selectedMethod == null
                        ? _buildMethodSelection(t, scheme, isDark)
                        : _showForgotUsername
                        ? ForgotUsernameForm(
                            customerType: _customerType,
                            onBack: () =>
                                setState(() => _showForgotUsername = false),
                            onUsernameSelected: (username) {
                              _usernameCtr.text = username;
                              setState(() => _showForgotUsername = false);
                              _showSnack(
                                t
                                    .t('login.usernameSelected')
                                    .replaceAll('{username}', username),
                              );
                            },
                          )
                        : _showForgotPassword
                        ? ForgotPasswordForm(
                            customerType: _customerType,
                            prefillUsername: _usernameCtr.text.trim(),
                            forcePasswordUpdate: _forcePasswordUpdate,
                            onBack: () {
                              setState(() {
                                _showForgotPassword = false;
                                _forcePasswordUpdate = false;
                              });
                            },
                            onPasswordUpdated: () {
                              _passwordCtr.clear();
                              setState(() {
                                _showForgotPassword = false;
                                _forcePasswordUpdate = false;
                                _error = '';
                              });

                              _showUpdateSuccessSheet();
                            },
                          )
                        : _buildSelectedMethod(t, scheme, isDark),
                    const SizedBox(height: 16),
                    _buildFooter(t, scheme),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── AUTO LOGIN SCREEN ────────────────────────────────────
  Widget _buildAutoLoginScreen(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [kGradStart, kGradMiddle, kGradEnd],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .2),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.verified_user_rounded,
                  size: 40,
                  color: Color(0xFF16A34A),
                ),
              ),
              const SizedBox(height: 28),
              const SizedBox(
                width: 36,
                height: 36,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                t.t('login.completingUaePass'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                t.t('login.pleaseWait'),
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: .7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── LOGO ─────────────────────────────────────────────────
  Widget _buildLogo(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest
            : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(2.5),
            child: Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Image.asset(
                    'assets/icons/fujmun.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.t('notifications.municipality'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  t.t('login.chooseMethod'),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: kGold.withValues(alpha: isDark ? .12 : .08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: kGold.withValues(alpha: .3), width: .5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.shield_rounded, size: 12, color: kGold),
                const SizedBox(width: 4),
                Text(
                  t.t('login.secureAccess'),
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: kGold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── METHOD SELECTION ─────────────────────────────────────
  Widget _buildMethodSelection(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final methods = [
      MethodData(
        Icons.verified_user_sharp,
        t.t('login.uaePass'),
        t.t('login.uaePassDesc'),
        const Color(0xFF16A34A),
        LoginMethod.uaePass,
      ),
      MethodData(
        Icons.supervised_user_circle_sharp,
        t.t('login.customerLogin'),
        t.t('login.customerDesc'),
        const Color(0xFF2563EB),
        LoginMethod.customer,
      ),
      MethodData(
        Icons.fingerprint,
        t.t('login.biometric'),
        t.t('login.biometricDesc'),
        kGradMiddle,
        LoginMethod.biometric,
      ),
      MethodData(
        Icons.business,
        t.t('login.company'),
        t.t('login.companyDesc'),
        const Color(0xFFEA580C),
        LoginMethod.company,
      ),
    ];

    return loginCardWrap(
      scheme,
      isDark,
      children: [
        ...List.generate(methods.length, (i) {
          final m = methods[i];
          return Padding(
            padding: EdgeInsets.only(top: i > 0 ? 8 : 0),
            child: FadeInItem(
              delay: i * 80,
              child: _methodCard(
                icon: m.icon,
                title: m.title,
                subtitle: m.subtitle,
                iconColor: m.color,
                scheme: scheme,
                isDark: isDark,
                index: i,
                onTap: () => setState(() => _selectedMethod = m.method),
              ),
            ),
          );
        }),
        const SizedBox(height: 10),
        FadeInItem(
          delay: 320,
          child: GestureDetector(
            onTap: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove('userData');
              if (!mounted) return;
              final bool seen = await UserPreferences.isWalkthroughSeen();
              if (!mounted) return;
              if (!seen) {
                context.go(
                  '/more/walkthrough',
                  extra: ref.read(languageProvider).isRTL,
                );
              } else {
                context.go('/');
              }
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(
                    alpha: isDark ? .4 : .6,
                  ),
                ),
                color: isDark
                    ? scheme.surfaceContainerHigh
                    : scheme.surfaceContainerLowest,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.person_outline_rounded,
                    color: scheme.onSurfaceVariant,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    t.t('login.continueGuest'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: scheme.onSurfaceVariant.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.keyboard_arrow_left_rounded
                          : Icons.keyboard_arrow_right_rounded,
                      size: 14,
                      color: scheme.onSurfaceVariant,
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

  Widget _methodCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
    required ColorScheme scheme,
    required bool isDark,
    required int index,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        splashColor: kGradMiddle.withValues(alpha: .06),
        highlightColor: kGradMiddle.withValues(alpha: .03),
        child: Ink(
          decoration: BoxDecoration(
            color: isDark
                ? scheme.surfaceContainerHighest.withValues(alpha: .3)
                : scheme.surfaceContainerLowest,
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 60,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [kGradStart, kGradEnd],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          height: 2,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                kGold.withValues(alpha: .4),
                                kGold,
                                kGold.withValues(alpha: .4),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -6,
                        right: -6,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: .06),
                          ),
                        ),
                      ),
                      Center(child: Icon(icon, color: Colors.white, size: 22)),
                      Positioned(
                        bottom: 3,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: kGold.withValues(alpha: .25),
                              borderRadius: BorderRadius.circular(3),
                              border: Border.all(
                                color: kGold.withValues(alpha: .45),
                                width: .5,
                              ),
                            ),
                            child: Text(
                              (index + 1).toString().padLeft(2, '0'),
                              style: const TextStyle(
                                color: kGold,
                                fontSize: 6.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: .5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: scheme.onSurfaceVariant,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  height: 28,
                  width: 28,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kGradStart, kGradMiddle],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.keyboard_arrow_left_rounded
                        : Icons.keyboard_arrow_right_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── SELECTED METHOD ──────────────────────────────────────
  Widget _buildSelectedMethod(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    switch (_selectedMethod) {
      case LoginMethod.uaePass:
        return _buildUAEPassContent(t, scheme, isDark);
      case LoginMethod.customer:
        return _buildCredentialsForm(t, scheme, isDark, isCompany: false);
      case LoginMethod.company:
        return _buildCredentialsForm(t, scheme, isDark, isCompany: true);
      case LoginMethod.biometric:
        return _buildBiometricContent(t, scheme, isDark);
      default:
        return const SizedBox.shrink();
    }
  }

  // ─── UAE PASS CONTENT ─────────────────────────────────────
  Widget _buildUAEPassContent(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return loginCardWrap(
      scheme,
      isDark,
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [kGradStart, kGradEnd]),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: kGradMiddle.withValues(alpha: .3),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              Icons.verified_user_rounded,
              size: 36,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          t.t('login.uaePassTitle'),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: scheme.onSurface,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          t.t('login.uaePassSubtitle'),
          style: TextStyle(
            fontSize: 13,
            color: scheme.onSurfaceVariant,
            height: 1.5,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: kGold.withValues(alpha: isDark ? .12 : .08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kGold.withValues(alpha: .3), width: .5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.verified_outlined, size: 13, color: kGold),
              const SizedBox(width: 6),
              Text(
                t.t('login.uaeGovApproved'),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: kGold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (_error.isNotEmpty) ...[
          loginErrorBox(_error, scheme, isDark),
          const SizedBox(height: 14),
        ],
        if (_loading)
          loginLoadingBtn(t.t('login.authenticating'), scheme)
        else
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _handleUAEPassLogin,
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: double.infinity,
                child: Image.asset(
                  'assets/icons/UAEPass_LoginButton_EN.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        loginInfoBox(
          t.t('login.information'),
          t.t('login.uaePassInfo'),
          kGradStart,
          isDark,
        ),
      ],
    );
  }

  // ─── CREDENTIALS FORM (Customer / Company) ────────────────
  Widget _buildCredentialsForm(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark, {
    required bool isCompany,
  }) {
    final icon = isCompany ? Icons.business_rounded : Icons.person_rounded;
    final loginTypeLabel = isCompany
        ? t.t('login.companyLogin')
        : t.t('login.customerLoginTitle');

    return loginCardWrap(
      scheme,
      isDark,
      children: [
        // ── Header Icon ──
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [kGradStart, kGradMiddle, kGradEnd],
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: kGradMiddle.withValues(alpha: .3),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                top: -8,
                right: -8,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: .08),
                  ),
                ),
              ),
              Center(child: Icon(icon, size: 28, color: Colors.white)),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── Login Type Badge ──
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: kGold.withValues(alpha: isDark ? .12 : .08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kGold.withValues(alpha: .3), width: .5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isCompany ? Icons.verified_rounded : Icons.shield_rounded,
                size: 12,
                color: kGold,
              ),
              const SizedBox(width: 5),
              Text(
                loginTypeLabel,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: kGold,
                  letterSpacing: .3,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // ── Title ──
        Text(
          t.t('login.signIn'),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: scheme.onSurface,
            letterSpacing: -.3,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          isCompany ? t.t('login.companyDesc') : t.t('login.customerDesc'),
          style: TextStyle(
            fontSize: 12,
            color: scheme.onSurfaceVariant,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 18),

        // ── Error Box ──
        if (_error.isNotEmpty) ...[
          loginErrorBox(_error, scheme, isDark),
          const SizedBox(height: 14),
        ],

        // ── Username Field ──
        loginThemedField(
          label: t.t('login.username'),
          hint: t.t('login.enterUsername'),
          controller: _usernameCtr,
          icon: Icons.person_outline_rounded,
          scheme: scheme,
          isDark: isDark,
          accentColor: kGradStart,
        ),
        const SizedBox(height: 12),

        // ── Password Field ──
        _buildPasswordField(t, scheme, isDark),
        const SizedBox(height: 20),

        // ── Sign In Button ──
        loginGradientBtn(
          label: _loading ? t.t('login.signingIn') : t.t('login.signIn'),
          isLoading: _loading,
          onTap: _loading
              ? null
              : (isCompany ? _handleCompanyLogin : _handleCustomerLogin),
        ),
        const SizedBox(height: 14),

        // ── Forgot Password & Forgot Username Links ──
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          decoration: BoxDecoration(
            color: kGradStart.withValues(alpha: isDark ? .06 : .03),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: kGradStart.withValues(alpha: .08)),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    _customerType = isCompany ? 'Company' : 'Customer';

                    setState(() {
                      _forcePasswordUpdate = false;
                      _showForgotPassword = true;
                    });
                  },

                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isDark
                          ? scheme.surfaceContainerHighest.withValues(alpha: .3)
                          : Colors.white.withValues(alpha: .7),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: kGradStart.withValues(alpha: .1),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: kGradStart.withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(
                            Icons.lock_reset_rounded,
                            size: 13,
                            color: kGradStart,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            t.t('login.forgotPassword'),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: kGradStart,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    _customerType = isCompany ? 'Company' : 'Customer';
                    setState(() => _showForgotUsername = true);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isDark
                          ? scheme.surfaceContainerHighest.withValues(alpha: .3)
                          : Colors.white.withValues(alpha: .7),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: kGradEnd.withValues(alpha: .1)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: kGradEnd.withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(
                            Icons.person_search_rounded,
                            size: 13,
                            color: kGradEnd,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            t.t('login.forgotUsername'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: kGradEnd,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // ── Security badge ──
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_rounded,
              size: 10,
              color: scheme.onSurfaceVariant.withValues(alpha: .4),
            ),
            const SizedBox(width: 4),
            Text(
              t.t('login.encryptedConnection'),
              style: TextStyle(
                fontSize: 9.5,
                color: scheme.onSurfaceVariant.withValues(alpha: .4),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Password field (uses local _showPassword state) ──
  Widget _buildPasswordField(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.t('login.password'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _passwordCtr,
          obscureText: !_showPassword,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
          decoration: InputDecoration(
            hintText: t.t('login.enterPassword'),
            hintStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: scheme.onSurfaceVariant.withValues(alpha: .4),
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
                Icons.lock_outline_rounded,
                size: 16,
                color: kGradStart,
              ),
            ),
            filled: true,
            fillColor: scheme.surfaceContainerHighest.withValues(
              alpha: isDark ? .3 : .5,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: scheme.outlineVariant.withValues(
                  alpha: isDark ? .4 : .6,
                ),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: scheme.outlineVariant.withValues(
                  alpha: isDark ? .4 : .6,
                ),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: kGradMiddle, width: 1.5),
            ),
            suffixIcon: IconButton(
              icon: Icon(
                _showPassword
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                color: scheme.onSurfaceVariant.withValues(alpha: .5),
                size: 20,
              ),
              onPressed: () => setState(() => _showPassword = !_showPassword),
            ),
          ),
        ),
      ],
    );
  }

  // ─── BIOMETRIC CONTENT ────────────────────────────────────
  Widget _buildBiometricContent(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return loginCardWrap(
      scheme,
      isDark,
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [kGradStart, kGradEnd],
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: kGradMiddle.withValues(alpha: .3),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                bottom: -10,
                right: -10,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: .06),
                  ),
                ),
              ),
              const Center(
                child: Icon(
                  Icons.fingerprint_rounded,
                  size: 44,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          t.t('login.biometricAuth'),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          t.t('login.biometricSubtitle'),
          style: TextStyle(
            fontSize: 13,
            color: scheme.onSurfaceVariant,
            height: 1.4,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        if (_error.isNotEmpty) ...[
          loginErrorBox(_error, scheme, isDark),
          const SizedBox(height: 14),
        ],
        loginGradientBtn(
          label: _loading
              ? t.t('login.authenticating')
              : t.t('login.startAuth'),
          isLoading: _loading,
          onTap: _loading ? null : _handleBiometricLogin,
        ),
        const SizedBox(height: 14),
        loginInfoBox(
          t.t('login.secureEncrypted'),
          t.t('login.biometricInfo'),
          kGradStart,
          isDark,
        ),
      ],
    );
  }

  // ─── FOOTER ───────────────────────────────────────────────
  Widget _buildFooter(LanguageNotifier t, ColorScheme scheme) {
    return Column(
      children: [
        Text(
          t.t('guest.poweredBy'),
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 3),
        Text(
          t.t('guest.copyright'),
          style: TextStyle(
            fontSize: 11,
            color: scheme.onSurfaceVariant.withValues(alpha: .5),
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
