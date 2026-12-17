import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/models/notification_model.dart';
import 'package:smartfujairah/network/apis_services.dart';

/// Notification state
class NotificationState {
  final List<NotificationModel> notifications;
  final bool loading;
  final bool refreshing;
  final String? error;

  const NotificationState({
    this.notifications = const [],
    this.loading = true,
    this.refreshing = false,
    this.error,
  });

  NotificationState copyWith({
    List<NotificationModel>? notifications,
    bool? loading,
    bool? refreshing,
    String? error,
  }) {
    return NotificationState(
      notifications: notifications ?? this.notifications,
      loading: loading ?? this.loading,
      refreshing: refreshing ?? this.refreshing,
      error: error,
    );
  }
}

/// Notification notifier
class NotificationNotifier extends StateNotifier<NotificationState> {
  NotificationNotifier() : super(const NotificationState());

  Future<void> loadNotifications(
    String userId,
    String customerType,
    bool lang,
  ) async {
    if (!state.refreshing) {
      state = state.copyWith(loading: true, error: null);
    }

    try {
      final fetchedNotifications = await Apis.fetchNotifications(
        selectedLanguage: lang,
        customerId: userId,
        custType: customerType,
      );

      state = state.copyWith(
        notifications: fetchedNotifications,
        loading: false,
        refreshing: false,
      );
    } catch (e) {
      state = state.copyWith(
        loading: false,
        refreshing: false,
        error: e.toString(),
      );
      debugPrint("Error fetching notifications: $e");
    }
  }

  Future<void> markAsRead(int index, String userId, String customerType) async {
    final n = state.notifications[index];
    try {
      await Apis.readNotification(userId, customerType);

      final updatedNotifications = List<NotificationModel>.from(
        state.notifications,
      );
      updatedNotifications[index] = NotificationModel(
        message: n.message,
        refNo: n.refNo,
        messageDate: n.messageDate,
        isRead: true,
      );

      state = state.copyWith(notifications: updatedNotifications);
    } catch (e) {
      debugPrint("Error in readNotification: $e");
    }
  }

  void clear() {
    state = const NotificationState(
      notifications: [],
      loading: false,
      refreshing: false,
      error: null,
    );
  }

  Future<void> refresh(
    String userId,
    String customerType,
    bool isArabic,
  ) async {
    state = state.copyWith(refreshing: true);
    await loadNotifications(userId, customerType, isArabic);
  }
}

/// Notification provider
final notificationProvider =
    StateNotifierProvider<NotificationNotifier, NotificationState>((ref) {
      return NotificationNotifier();
    });
