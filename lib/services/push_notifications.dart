import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';

class PushNotificationService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  /// Initialize push notifications.
  Future<void> init() async {
    try {
      // Request notification permission.
      NotificationSettings settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        // Get FCM token.
        final String? fcmToken = await _messaging.getToken();

        // Get device ID.
        final String deviceId = await getAppDeviceId();

        // Subscribe to notification topic.
        try {
          await FirebaseMessaging.instance.subscribeToTopic(subscriptionName);
        } catch (e) {
          debugPrint('Error subscribing to topic: $e');
        }

        // Register FCM token with backend using PoW.
        if (fcmToken != null && fcmToken.isNotEmpty) {
          await registerPushTokenToServer(
            fcmToken: fcmToken,
            deviceID: deviceId,
          );
        }

        // Handle foreground notifications.
        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
          _showLocalNotification(message);
        });

        // Handle notification opened from background.
        FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
          // Keep your existing notification navigation logic here.
        });
      }
    } catch (e, stack) {
      debugPrint('Push notification initialization error: $e');
      debugPrint(stack.toString());
    }
  }

  /// Register FCM token with backend using Proof of Work.
  ///
  /// Optional parameters allow this method to be called:
  /// 1. From init() with an already retrieved FCM token and device ID.
  /// 2. After login without passing either parameter.
  Future<void> registerPushTokenToServer({
    String? fcmToken,
    String? deviceID,
  }) async {
    try {
      // Get logged-in user.
      final user = await UserPreferences.getUser();

      if (user == null) {
        debugPrint('No logged-in user. Skipping push registration.');
        return;
      }

      // Get device ID if not already supplied.
      final String currentDeviceID = deviceID ?? await getAppDeviceId();

      // Get FCM token if not already supplied.
      final String? accessToken = fcmToken ?? await _messaging.getToken();

      if (accessToken == null || accessToken.isEmpty) {
        debugPrint('FCM token is unavailable.');
        return;
      }

      // Register using the PoW-enabled API.
      // The API method fetches a fresh challenge,
      // solves it and submits the registration request.
      final response = await Apis.pushNotificationRegistrationPOW(
        deviceID: currentDeviceID,
        accessToken: accessToken,
        custType: user.customerType,
        customerID: user.encryptedUserID,
        mobileNumber: user.mobile,
      );

      final isSuccess =
          response?['IsSucsess'] == true ||
          response?['IsSucsess']?.toString().toLowerCase() == 'true';

      if (isSuccess) {
        debugPrint('Push notification registration completed successfully.');
      } else {
        debugPrint(
          'Push registration failed: '
          '${response?['SuccessMessage'] ?? 'Unknown error'}',
        );
      }
    } catch (e, stack) {
      debugPrint('registerPushTokenToServer error: $e');
      debugPrint(stack.toString());
    }
  }

  /// Display foreground notification.
  void _showLocalNotification(RemoteMessage message) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'fujmun_channel',
          'FujMun Notifications',
          channelDescription: 'Channel for FujMun app notifications',
          importance: Importance.max,
          priority: Priority.high,
        );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
    );

    await _localNotifications.show(
      id: message.hashCode,
      title: message.notification?.title,
      body: message.notification?.body,
      notificationDetails: details,
      payload: message.data.toString(),
    );
  }

  /// Get current FCM token.
  Future<String?> getToken() async {
    try {
      return await _messaging.getToken();
    } catch (e) {
      debugPrint('Error getting FCM token: $e');
      return null;
    }
  }

  /// Refresh FCM token.
  Future<String?> refreshToken() async {
    try {
      return await _messaging.getToken();
    } catch (e) {
      debugPrint('Error refreshing FCM token: $e');
      return null;
    }
  }

  /// Disable push notifications.
  Future<void> disable() async {
    try {
      await FirebaseMessaging.instance.unsubscribeFromTopic(subscriptionName);
    } catch (e) {
      debugPrint('Error unsubscribing from topic: $e');
    }

    try {
      await _messaging.deleteToken();
    } catch (e) {
      debugPrint('Error deleting FCM token: $e');
    }
  }
}
