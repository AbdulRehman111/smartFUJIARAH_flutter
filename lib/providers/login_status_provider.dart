import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart' as app_prefs;
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/home_provider.dart';
import 'package:smartfujairah/providers/auth_provider.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/main.dart' show navigatorKey, currentUser;

/// State class for login status checking
class LoginStatusState {
  final bool isLoading;
  final bool isMultiDeviceLogin;
  final bool hasSurvey;
  final String? error;

  const LoginStatusState({
    this.isLoading = false,
    this.isMultiDeviceLogin = false,
    this.hasSurvey = false,
    this.error,
  });

  LoginStatusState copyWith({
    bool? isLoading,
    bool? isMultiDeviceLogin,
    bool? hasSurvey,
    String? error,
    bool clearError = false,
  }) {
    return LoginStatusState(
      isLoading: isLoading ?? this.isLoading,
      isMultiDeviceLogin: isMultiDeviceLogin ?? this.isMultiDeviceLogin,
      hasSurvey: hasSurvey ?? this.hasSurvey,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Provider for checking login status
class LoginStatusNotifier extends StateNotifier<LoginStatusState> {
  final Ref ref;

  LoginStatusNotifier(this.ref) : super(const LoginStatusState());

  /// Check login status for a given user
  Future<void> checkLoginStatus(
    String encryptedUserID,
    BuildContext context, {
    bool allowSurvey = false,
    required WidgetRef ref,
  }) async {
    if (encryptedUserID.isEmpty) return;

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final languageNotifier = ref.read(languageProvider.notifier);

      debugPrint('Checking login status');

      final response = await Apis.getLoginStatusApi(
        customerID: _normalizeEncrypted(encryptedUserID),
      );

      debugPrint('Login status response received');

      if (!context.mounted) {
        state = state.copyWith(isLoading: false);
        return;
      }

      // Check for multi-device login FIRST (higher priority)
      final hasMultiDeviceConflict = await _checkMultiDeviceLogin(
        response,
        encryptedUserID,
        context,
        languageNotifier,
      );

      // Only check for survey if NO multi-device login conflict
      if (!hasMultiDeviceConflict && allowSurvey) {
        await _checkSurvey(response, context, ref);
      } else {
        debugPrint(
          '⏭️ Survey skipped: '
          '${hasMultiDeviceConflict ? "multi-device conflict" : "not home route"}',
        );
      }

      state = state.copyWith(isLoading: false);

      debugPrint('✅ Login status check completed');
    } catch (e) {
      debugPrint('❌ Error checking login status: $e');
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to check login status: $e',
      );
    }
  }

  /// Check and show survey if available
  Future<void> _checkSurvey(
    Map<String, dynamic>? response,
    BuildContext context,
    WidgetRef ref,
  ) async {
    try {
      debugPrint('🔍 Starting survey check...');

      final surveyList = response?['surveyAvailable'] as List? ?? [];
      debugPrint('📋 Survey list: $surveyList');
      debugPrint('📋 Survey list isNotEmpty: ${surveyList.isNotEmpty}');

      if (surveyList.isEmpty) {
        debugPrint('⚠️ Survey list is empty');
        state = state.copyWith(hasSurvey: false);
        return;
      }

      final firstSurvey = surveyList.first;
      final isSurveyActive =
          firstSurvey['isSurveyActive']?.toString().toLowerCase() == 'true';
      debugPrint('📊 Survey active: $isSurveyActive');

      if (!isSurveyActive) {
        debugPrint('⚠️ Survey is not active');
        state = state.copyWith(hasSurvey: false);
        return;
      }

      state = state.copyWith(hasSurvey: true);
      debugPrint('✅ Survey is active, checking if should show...');

      final prefs = await SharedPreferences.getInstance();
      final lastSkipTime = prefs.getInt('survey_skip_time');

      bool shouldShowSurvey = true;

      if (lastSkipTime != null) {
        final lastTime = DateTime.fromMillisecondsSinceEpoch(lastSkipTime);
        final difference = DateTime.now().difference(lastTime);

        debugPrint('⏰ Last skip time: $lastTime');
        debugPrint('⏰ Time difference: ${difference.inMinutes} minutes');

        if (difference.inMinutes < 10) {
          shouldShowSurvey = false;
          debugPrint(
            '⏭️ Survey skipped recently (within 10 minutes), not showing',
          );
        }
      } else {
        debugPrint('⏰ No previous skip time recorded');
      }

      if (shouldShowSurvey) {
        final surveyUrl = firstSurvey['surveyURL'] as String?;
        debugPrint('🌐 Survey URL: $surveyUrl');

        if (surveyUrl == null || surveyUrl.isEmpty) {
          debugPrint('⚠️ Survey URL is null or empty');
          return;
        }

        debugPrint('🎯 Attempting to show survey dialog...');

        // Wait a bit to ensure screen is fully loaded
        await Future.delayed(const Duration(milliseconds: 800));

        // Use a try-catch around the dialog display
        try {
          if (context.mounted) {
            debugPrint('✅ Context is mounted, showing survey dialog');
            DialogUtils.showSurveyPrompt(context, surveyUrl, ref);
            debugPrint('✅ Survey dialog shown successfully');
          } else {
            debugPrint('❌ Context is not mounted, cannot show dialog');
          }
        } catch (dialogError) {
          debugPrint('❌ Error showing survey dialog: $dialogError');
        }
      } else {
        debugPrint('⏭️ Survey should not be shown');
      }
    } catch (e) {
      debugPrint('❌ Error in _checkSurvey: $e');
      debugPrint('❌ Stack trace: ${StackTrace.current}');
    }
  }

  /// Check for multi-device login
  /// Returns true if there was a multi-device login conflict
  Future<bool> _checkMultiDeviceLogin(
    Map<String, dynamic>? response,
    String encryptedUserID,
    BuildContext context,
    dynamic languageNotifier,
  ) async {
    try {
      final currentDeviceId = await getAppDeviceId();
      final bool isLoggedInResp =
          response?['loginStatus'].toString().toLowerCase() == 'true';
      final String deviceId = response?['deviceId'] ?? '';

      debugPrint(
        '🔐 Login status: $isLoggedInResp, device ID: $deviceId, current: $currentDeviceId',
      );

      if (isLoggedInResp && deviceId != currentDeviceId) {
        debugPrint('⚠️ Multi-device login detected');
        state = state.copyWith(isMultiDeviceLogin: true);

        final message = languageNotifier.t('_alreadyLoggedInFromAnotherDevice');
        final isArabic = languageNotifier.languageCode == 'ar';

        if (!context.mounted) return true;

        // Show custom dialog
        final result = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          barrierColor: Colors.black.withValues(alpha: 0.7),
          builder: (dialogContext) => Directionality(
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            child: Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              insetPadding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 380),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: headerPrimary.withValues(alpha: 0.2),
                      blurRadius: 40,
                      offset: const Offset(0, 20),
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header with logo and icon - Full width
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(24, 36, 24, 32),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [kBrand, kBrandMid, kBrandDark],
                        ),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(24),
                          topRight: Radius.circular(24),
                        ),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          // Decorative animated rings
                          Positioned(
                            right: -20,
                            top: -20,
                            child: TweenAnimationBuilder<double>(
                              duration: const Duration(milliseconds: 1500),
                              curve: Curves.easeInOut,
                              tween: Tween(begin: 0.8, end: 1.2),
                              builder: (context, scale, _) {
                                return Transform.scale(
                                  scale: scale,
                                  child: Container(
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.15,
                                        ),
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          Positioned(
                            left: -15,
                            bottom: -15,
                            child: Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    Colors.white.withValues(alpha: 0.1),
                                    Colors.white.withValues(alpha: 0.02),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Main content
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // App logo with glow effect
                              TweenAnimationBuilder<double>(
                                duration: const Duration(milliseconds: 800),
                                curve: Curves.easeOutCubic,
                                tween: Tween(begin: 0.0, end: 1.0),
                                builder: (context, progress, child) {
                                  return Transform.scale(
                                    scale: 0.7 + (0.3 * progress),
                                    child: Opacity(
                                      opacity: progress,
                                      child: child,
                                    ),
                                  );
                                },
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Outer glow
                                    Container(
                                      width: 100,
                                      height: 100,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.white.withValues(
                                              alpha: 0.4,
                                            ),
                                            blurRadius: 25,
                                            spreadRadius: 5,
                                          ),
                                        ],
                                      ),
                                    ),
                                    // Logo container
                                    Container(
                                      width: 88,
                                      height: 88,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.15,
                                            ),
                                            blurRadius: 12,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: ClipOval(
                                        child: Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: Image.asset(
                                            'assets/icons/fujmun.png',
                                            fit: BoxFit.contain,
                                            errorBuilder:
                                                (context, error, stackTrace) {
                                                  return const Icon(
                                                    Icons.shield_moon_rounded,
                                                    color: kBrand,
                                                    size: 40,
                                                  );
                                                },
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 12),

                              // Security badge
                              TweenAnimationBuilder<double>(
                                duration: const Duration(milliseconds: 900),
                                curve: Curves.elasticOut,
                                tween: Tween(begin: 0.0, end: 1.0),
                                builder: (context, scale, _) {
                                  return Transform.scale(
                                    scale: scale,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.2,
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: 0.3,
                                          ),
                                          width: 1.5,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.white.withValues(
                                              alpha: 0.2,
                                            ),
                                            blurRadius: 10,
                                            spreadRadius: 1,
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.shield_rounded,
                                            color: Colors.white,
                                            size: 16,
                                          ),
                                          const SizedBox(width: 6),
                                          const Text(
                                            'Security Alert',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Title
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        AppConfig.appName,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Divider
                    Container(
                      height: 3,
                      width: 50,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(colors: [kBrand, kBrandMid]),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Message with gradient effect
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: TweenAnimationBuilder<double>(
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.easeOut,
                        tween: Tween(begin: 0.0, end: 1.0),
                        builder: (context, opacity, child) {
                          return FadeTransition(
                            opacity: AlwaysStoppedAnimation(opacity),
                            child: Transform.translate(
                              offset: Offset(0, 15 * (1 - opacity)),
                              child: child,
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                headerPrimary.withValues(alpha: 0.05),
                                headerPrimary.withValues(alpha: 0.08),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: headerPrimary.withValues(alpha: 0.15),
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            message,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF374151),
                              height: 1.7,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Buttons
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      child: Row(
                        children: [
                          // Home button
                          Expanded(
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () =>
                                    Navigator.pop(dialogContext, false),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: headerPrimary.withValues(
                                        alpha: 0.3,
                                      ),
                                      width: 2,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.home_rounded,
                                        color: kBrand,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        languageNotifier.t('common.cancel') ??
                                            'Home',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: kBrand,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Login button
                          Expanded(
                            child: Material(
                              color: Colors.transparent,
                              elevation: 4,
                              shadowColor: kBrand.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                onTap: () => Navigator.pop(dialogContext, true),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [kBrand, kBrandMid],
                                    ),
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(12),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.login_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        languageNotifier.t('common.ok') ??
                                            'Login',
                                        style: const TextStyle(
                                          fontSize: 14,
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
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        if (!context.mounted) return true;

        debugPrint('🔐 Dialog result: $result');

        // Perform logout regardless of button pressed
        try {
          final user = await app_prefs.UserPreferences.getUser();

          if (user != null) {
            debugPrint('🔐 Updating login status for: ${user.username}');
            await Apis.updateLoginStatusApi(
              customerID: user.encryptedUserID,
              deviceID: await getAppDeviceId(),
              loginStatus: false,
            );
          }

          debugPrint('🔐 Clearing user preferences...');
          await app_prefs.UserPreferences.logout();

          // Clear currentUser ValueNotifier
          currentUser.value = null;
          debugPrint('🔐 currentUser ValueNotifier cleared');

          // Clear the existing home data without disposing its notifier while
          // HomeScreen may still be finishing its startup fetch.
          debugPrint('🔐 Clearing auth and home state...');
          ref.read(homeUIProvider.notifier).setCategories(const []);
          ref.invalidate(authProvider);

          // Small delay for state to propagate
          await Future.delayed(const Duration(milliseconds: 100));

          // Use global navigatorKey for guaranteed navigation
          final navContext = navigatorKey.currentContext;
          if (navContext == null) {
            debugPrint('❌ Navigator context not available');
            return true;
          }

          if (result == true) {
            // Login button pressed - redirect to /login
            debugPrint('✅ User pressed Login - redirecting to /login...');
            RouteTracker.currentScreenName = "LoginScreen";
            navContext.go('/login');
          } else {
            // Home button pressed - redirect to /
            debugPrint('✅ User pressed Home - redirecting to /...');
            navContext.go('/');
          }
        } catch (e, stackTrace) {
          debugPrint('❌ Error during logout: $e');
          debugPrint('❌ StackTrace: $stackTrace');

          // Fallback navigation using global navigator
          final navContext = navigatorKey.currentContext;
          if (navContext != null) {
            if (result == true) {
              navContext.go('/login');
            } else {
              navContext.go('/');
            }
          }
        }
        return true;
      } else {
        state = state.copyWith(isMultiDeviceLogin: false);
        return false;
      }
    } catch (e) {
      debugPrint('❌ Error checking multi-device login: $e');
      return false;
    }
  }

  void reset() {
    state = const LoginStatusState();
  }

  String _normalizeEncrypted(String encrypted) {
    return encrypted;
  }
}

final loginStatusProvider =
    StateNotifierProvider<LoginStatusNotifier, LoginStatusState>(
      (ref) => LoginStatusNotifier(ref),
    );
