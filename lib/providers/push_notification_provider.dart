import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartfujairah/providers/auth_provider.dart';
import 'package:smartfujairah/services/push_notifications.dart';

class PushNotificationState {
  final bool isInitialized;
  final bool isLoading;
  final String? token;
  final String? error;

  const PushNotificationState({
    this.isInitialized = false,
    this.isLoading = false,
    this.token,
    this.error,
  });

  PushNotificationState copyWith({
    bool? isInitialized,
    bool? isLoading,
    String? token,
    String? error,
    bool clearError = false,
  }) {
    return PushNotificationState(
      isInitialized: isInitialized ?? this.isInitialized,
      isLoading: isLoading ?? this.isLoading,
      token: token ?? this.token,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class PushNotificationNotifier extends StateNotifier<PushNotificationState> {
  final PushNotificationService? _pushService;

  bool _isInitializing = false;

  PushNotificationNotifier()
    : _pushService = kIsWeb ? null : PushNotificationService(),
      super(const PushNotificationState());

  bool get _isSupported {
    return !kIsWeb && _pushService != null;
  }

  Future<void> initialize() async {
    if (!_isSupported) {
      debugPrint('Push notifications are disabled on web');

      // Mark it initialized to prevent repeated attempts.
      state = const PushNotificationState(
        isInitialized: true,
        isLoading: false,
      );

      return;
    }

    if (state.isInitialized || _isInitializing) {
      debugPrint('Push notifications already initialized or initializing');
      return;
    }

    final prefs = await SharedPreferences.getInstance();

    final enabled = prefs.getBool('pushNotificationsEnabled') ?? true;

    if (!enabled) {
      debugPrint('Push notifications disabled in settings');
      reset();
      return;
    }

    _isInitializing = true;

    state = state.copyWith(isLoading: true, clearError: true);

    try {
      debugPrint('Initializing push notifications');

      await _pushService!.init();

      final token = await _pushService.getToken();

      state = PushNotificationState(
        isInitialized: true,
        isLoading: false,
        token: token,
      );

      // Avoid printing the actual FCM token.
      debugPrint(
        'Push notifications initialized. '
        'Token available: ${token != null && token.isNotEmpty}',
      );
    } catch (error, stack) {
      debugPrint('Push notification initialization failed: $error');
      debugPrintStack(stackTrace: stack);

      state = state.copyWith(
        isInitialized: false,
        isLoading: false,
        error: 'Failed to initialize push notifications',
      );
    } finally {
      _isInitializing = false;
    }
  }

  void reset() {
    state = const PushNotificationState();
    _isInitializing = false;

    debugPrint('Push notification state reset');
  }

  Future<void> disable() async {
    if (!_isSupported) {
      reset();
      return;
    }

    try {
      await _pushService!.disable();
    } catch (error, stack) {
      debugPrint('Failed to disable push notifications: $error');
      debugPrintStack(stackTrace: stack);
    } finally {
      reset();
    }
  }

  Future<String?> getToken() async {
    if (!_isSupported) return null;

    try {
      return await _pushService!.getToken();
    } catch (error, stack) {
      debugPrint('Failed to get FCM token: $error');
      debugPrintStack(stackTrace: stack);
      return null;
    }
  }

  Future<void> refreshToken() async {
    if (!_isSupported) return;

    try {
      final token = await _pushService!.refreshToken();

      if (token == null || token.isEmpty) return;

      state = state.copyWith(token: token);

      debugPrint('FCM token refreshed successfully');
    } catch (error, stack) {
      debugPrint('Failed to refresh FCM token: $error');
      debugPrintStack(stackTrace: stack);
    }
  }
}

final pushNotificationProvider =
    StateNotifierProvider<PushNotificationNotifier, PushNotificationState>((
      ref,
    ) {
      debugPrint('PushNotificationProvider created');

      final notifier = PushNotificationNotifier();

      // Do not attach Firebase-related initialization on web.
      if (kIsWeb) {
        debugPrint('Push notification auth listener skipped on web');

        return notifier;
      }

      ref.listen<AuthState>(authProvider, (previous, next) {
        final wasLoggedIn = previous?.user != null;
        final isLoggedIn = next.user != null;

        if (!wasLoggedIn && isLoggedIn) {
          Future.microtask(() async {
            final prefs = await SharedPreferences.getInstance();

            final enabled = prefs.getBool('pushNotificationsEnabled') ?? true;

            if (!enabled) {
              debugPrint('Push notifications disabled; initialization skipped');
              return;
            }

            await notifier.initialize();
          });
        }

        if (wasLoggedIn && !isLoggedIn) {
          notifier.reset();
        }
      });

      return notifier;
    });
