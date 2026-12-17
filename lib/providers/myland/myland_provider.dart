import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/services/uae_pass_service.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';
import 'package:smartfujairah/main.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/auth_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:go_router/go_router.dart';

/// State class for MyLand screen
class MyLandState {
  final User? user;
  final bool isLoadingUser;
  final bool isCheckingLoginStatus;
  final String? error;

  const MyLandState({
    this.user,
    this.isLoadingUser = true,
    this.isCheckingLoginStatus = false,
    this.error,
  });

  MyLandState copyWith({
    User? user,
    bool? isLoadingUser,
    bool? isCheckingLoginStatus,
    String? error,
    bool clearUser = false,
    bool clearError = false,
  }) {
    return MyLandState(
      user: clearUser ? null : (user ?? this.user),
      isLoadingUser: isLoadingUser ?? this.isLoadingUser,
      isCheckingLoginStatus:
          isCheckingLoginStatus ?? this.isCheckingLoginStatus,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Notifier for MyLand screen state management
class MyLandNotifier extends StateNotifier<MyLandState> {
  final Ref ref;

  MyLandNotifier(this.ref) : super(const MyLandState());

  /// Load user info from shared preferences
  Future<void> loadUserInfo() async {
    try {
      final u = await UserPreferences.getUser();

      state = state.copyWith(user: u, isLoadingUser: false);
    } catch (e) {
      debugPrint("❌ Error loading user: $e");
      state = state.copyWith(
        isLoadingUser: false,
        error: "Failed to load user: $e",
      );
    }
  }

  /// Check login status across devices
  Future<void> checkLoginStatus(String encryptedUserID) async {
    state = state.copyWith(isCheckingLoginStatus: true, clearError: true);

    try {
      final languageNotifier = ref.read(languageProvider.notifier);
      final response = await Apis.getLoginStatusApi(
        customerID: _normalizeEncrypted(encryptedUserID),
      );

      final currentDeviceId = await getAppDeviceId();

      // Show survey prompt if available
      // final surveyList = response?['surveyAvailable'] as List? ?? [];

      // if (surveyList.isNotEmpty &&
      //     surveyList.first['isSurveyActive'].toString().toLowerCase() ==
      //         'true') {
      //   await _handleSurvey(surveyList.first['surveyURL']);
      // }

      // Check for multi-device login
      final bool isLoggedInResp =
          response?['loginStatus'].toString().toLowerCase() == 'true';
      final String deviceId = response?['deviceId'] ?? '';

      if (isLoggedInResp && deviceId != currentDeviceId) {
        state = state.copyWith(
          isCheckingLoginStatus: false,
          error: languageNotifier.t('_alreadyLoggedInFromAnotherDevice'),
        );
        return;
      }

      state = state.copyWith(isCheckingLoginStatus: false);
    } catch (e) {
      debugPrint("❌ Error checking login status: $e");
      state = state.copyWith(
        isCheckingLoginStatus: false,
        error: "Failed to check login status: $e",
      );
    }
  }

  /// Handle survey display
  // Future<void> _handleSurvey(String? surveyUrl) async {
  //   if (surveyUrl == null || surveyUrl.isEmpty) return;

  //   try {
  //     final prefs = await SharedPreferences.getInstance();
  //     final lastSkipTime = prefs.getInt('survey_skip_time');

  //     bool shouldShowSurvey = true;

  //     if (lastSkipTime != null) {
  //       final lastTime = DateTime.fromMillisecondsSinceEpoch(lastSkipTime);
  //       final difference = DateTime.now().difference(lastTime);

  //       if (difference.inMinutes < 10) {
  //         shouldShowSurvey = false;
  //       }
  //     }

  //     // Note: Survey dialog display should be handled by the UI layer
  //     // Store the survey URL in state for the UI to display
  //     if (shouldShowSurvey) {
  //       // You can add survey URL to state if needed
  //       debugPrint("Survey available: $surveyUrl");
  //     }
  //   } catch (e) {
  //     debugPrint("Error handling survey: $e");
  //   }
  // }

  /// Logout user
  Future<void> logout(BuildContext context) async {
    if (state.user == null) return;

    try {
      bool success = await Apis.updateLoginStatusApi(
        customerID: _normalizeEncrypted(state.user!.encryptedUserID),
        deviceID: await getAppDeviceId(),
        loginStatus: false,
      );

      if (success) {
        if (state.user?.uuid != null && state.user!.uuid.isNotEmpty) {
          await UAEPassService.logoutUAEPass(context);
        }
        await UserPreferences.logout();

        // Update auth provider
        ref.read(authProvider.notifier).logout();
        currentUser.value = null;

        state = const MyLandState(isLoadingUser: false);

        // Check if context is still mounted before navigating
        if (context.mounted) {
          context.go('/login');
        }
      }
    } catch (e) {
      debugPrint("Logout failed: $e");
      state = state.copyWith(error: "Logout failed: $e");
    }
  }

  /// Navigate to land reservation
  void navigateToReservation(BuildContext context) {
    if (state.user != null) {
      context.push('/myland/reservation');
    } else {
      context.go('/login');
    }
  }

  /// Navigate to land management
  void navigateToManagement(BuildContext context) {
    if (state.user != null) {
      context.push('/myland/management').then((_) => RouteTracker.popScreen());
    } else {
      context.go('/login');
    }
  }

  /// Navigate to land simulator
  void navigateToSimulator(BuildContext context) {
    if (state.user != null) {
      context.push('/myland/simulator').then((_) => RouteTracker.popScreen());
    } else {
      context.go('/login');
    }
  }

  /// Refresh user data
  Future<void> refresh() async {
    if (state.user != null) {
      await checkLoginStatus(state.user!.encryptedUserID);
    }
  }

  /// Normalize encrypted user ID
  String _normalizeEncrypted(String encrypted) {
    // Trim whitespace and remove newlines if any
    return encrypted.trim().replaceAll('\n', '').replaceAll('\r', '');
  }
}

/// Provider for MyLand state
final myLandProvider = StateNotifierProvider<MyLandNotifier, MyLandState>((
  ref,
) {
  return MyLandNotifier(ref);
});
