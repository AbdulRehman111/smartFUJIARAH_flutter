import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/services/uae_pass_service.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/core/utils/common.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';
import 'package:smartfujairah/main.dart' show currentUser;
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/auth_provider.dart';
import 'package:smartfujairah/services/analytics_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/widgets/common/bottom_sheet_response.dart';

/// Public method to check login status (survey and multi-device login)
/// Push notifications are now auto-initialized via pushNotificationProvider
/// when user logs in (no manual call needed)
Future<void> checkLoginAndInitPush(
  BuildContext context,
  dynamic ref,
  String encryptedUserID,
) async {
  try {
    await getLoginStatus(context, ref, encryptedUserID);
    // Push notifications are automatically initialized by the provider
    // when auth state changes (user logs in)
    debugPrint('🔔 Push notifications will be auto-initialized via provider');
  } catch (e) {
    debugPrint("❌ Error checking login status: $e");
  }
}

/// Public logout method, GoRouter compatible
Future<void> logout(BuildContext context, User? user, [WidgetRef? ref]) async {
  debugPrint('🔴 Logout called for user: ${user?.username ?? "null"}');
  debugPrint('🔴 WidgetRef provided: ${ref != null}');

  try {
    if (user == null) {
      debugPrint('🔴 Logout aborted - user is null');
      return;
    }

    final isArabic = ref?.read(languageProvider).isRTL ?? false;
    final hasUAEPass = user.uuid.isNotEmpty;

    // Show loading — use a simple overlay dialog instead of bottom sheet
    // so it doesn't clash with UAE Pass's own modal
    if (context.mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black54,
        builder: (_) => PopScope(
          canPop: false,
          child: Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 60),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .15),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 36,
                    height: 36,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      valueColor: AlwaysStoppedAnimation(kGradMiddle),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    ref
                            ?.read(languageProvider.notifier)
                            .t('common.signingOut') ??
                        'Signing out...',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    debugPrint('🔴 Calling updateLoginStatusApi...');
    bool success = await Apis.updateLoginStatusApi(
      customerID: normalizeEncrypted(user.encryptedUserID),
      deviceID: await getAppDeviceId(),
      loginStatus: false,
    );

    debugPrint('🔴 updateLoginStatusApi success: $success');

    if (!success) {
      // Dismiss loader
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      debugPrint('🔴 Logout API call failed');
      if (context.mounted) {
        showFailedBottomSheet(
          context,
          message:
              ref?.read(languageProvider.notifier).t('logout.failed') ??
              'Logout failed, please try again',
          isAr: isArabic,
        );
      }
      return;
    }

    // ── Clear session data ──
    debugPrint('🔴 Clearing user preferences...');
    await UserPreferences.logout();

    if (ref != null) {
      debugPrint('🔴 Clearing authProvider...');
      ref.read(authProvider.notifier).logout();
    }

    AnalyticsService.logEvent('logout_success');
    debugPrint('🔴 Setting currentUser to null...');
    currentUser.value = null;

    // Dismiss loader BEFORE navigating
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }

    // Small delay to let the dialog dismiss cleanly
    await Future.delayed(const Duration(milliseconds: 150));

    // Navigate to login
    if (context.mounted) {
      debugPrint('🔴 Navigating to /login...');
      context.go('/login');
    }

    // UAE Pass logout AFTER navigation — it opens its own browser/dialog
    if (hasUAEPass && context.mounted) {
      // Wait for navigation to settle before UAE Pass opens browser
      await Future.delayed(const Duration(milliseconds: 300));
      debugPrint('🔴 Logging out UAE Pass (opening browser)...');
      await UAEPassService.logoutUAEPass(context);
    }
  } catch (e) {
    debugPrint("🔴 Logout failed: $e");
    if (context.mounted) {
      // Try to dismiss any open dialog
      try {
        Navigator.of(context, rootNavigator: true).pop();
      } catch (_) {}

      await Future.delayed(const Duration(milliseconds: 100));

      if (context.mounted) {
        final isArabic = ref?.read(languageProvider).isRTL ?? false;
        showFailedBottomSheet(
          context,
          message:
              ref?.read(languageProvider.notifier).t('logout.error') ??
              'An error occurred during logout',
          isAr: isArabic,
        );
      }
    }
  }
}

/// Public method to get login status and handle multi-device login and survey
Future<void> getLoginStatus(
  BuildContext context,
  dynamic ref,
  String custID,
) async {
  final languageNotifier = ref.read(languageProvider.notifier);

  final response = await Apis.getLoginStatusApi(
    customerID: normalizeEncrypted(custID),
  );

  debugPrint('🔵 getLoginStatus response: $response');

  final String currentDeviceId = await getAppDeviceId();
  if (!context.mounted) return;

  // Check login status across devices FIRST (higher priority)
  final bool isLoggedInResp =
      response?['loginStatus'].toString().toLowerCase() == 'true';
  final String deviceId = response?['deviceId'] ?? '';

  debugPrint(
    '🔵 Login status: $isLoggedInResp, device ID: $deviceId, current: $currentDeviceId',
  );

  if (isLoggedInResp && deviceId != currentDeviceId) {
    debugPrint('⚠️ Multi-device login detected - showing conflict dialog');
    final message = languageNotifier.t('_alreadyLoggedInFromAnotherDevice');

    final result = await DialogUtils.showCustomConfirmDialog(
      context: context,
      ref: ref,
      message: message,
      title: languageNotifier.t('_loginConflict') ?? 'Login Conflict',
      icon: Icons.security,
      iconColor: kBrand,
      confirmText: languageNotifier.t('_goToLogin') ?? 'Go to Login',
      cancelText: languageNotifier.t('_logout') ?? 'Logout',
      isDangerous: true,
    );

    if (result == true) {
      RouteTracker.currentScreenName = "LoginScreen";
      if (context.mounted) {
        context.go('/login'); // Navigate using GoRouter
      }
    } else {
      User? user = await UserPreferences.getUser();
      await logout(context, user, ref);
    }
    // Don't show survey if there was a multi-device login conflict
    return;
  }

  // Only show survey if NO multi-device login conflict
  debugPrint('✅ No multi-device login conflict, checking for survey');
  final surveyList = response?['surveyAvailable'] as List? ?? [];
  debugPrint('🟡 Survey list: $surveyList');
  debugPrint('🟡 Survey list isNotEmpty: ${surveyList.isNotEmpty}');

  if (surveyList.isNotEmpty &&
      surveyList.first['isSurveyActive'].toString().toLowerCase() == 'true') {
    debugPrint('🟢 Survey is active, checking if should show...');
    final prefs = await SharedPreferences.getInstance();
    final lastSkipTime = prefs.getInt('survey_skip_time');

    bool shouldShowSurvey = true;

    if (lastSkipTime != null) {
      final lastTime = DateTime.fromMillisecondsSinceEpoch(lastSkipTime);
      final difference = DateTime.now().difference(lastTime);

      debugPrint(
        '🟡 Last skip time: $lastTime, difference: ${difference.inMinutes} minutes',
      );

      if (difference.inMinutes < 10) {
        shouldShowSurvey = false;
        debugPrint('🔴 Survey skipped recently, not showing');
      }
    }

    if (shouldShowSurvey && context.mounted) {
      final surveyUrl = surveyList.first['surveyURL'];
      debugPrint('🟢 Showing survey prompt with URL: $surveyUrl');

      // Wait a bit to ensure screen is fully loaded before showing dialog
      await Future.delayed(const Duration(milliseconds: 500));

      if (context.mounted) {
        DialogUtils.showSurveyPrompt(context, surveyUrl, ref);
      }
    }
  } else {
    debugPrint('🔴 Survey not active or empty');
  }
}
