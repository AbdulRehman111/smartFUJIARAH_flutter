// lib/providers/change_password_provider.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/network/apis_services.dart';

// State
class ChangePasswordState {
  final bool isSubmitting;
  final bool isSuccess;
  final String? errorMessage;

  const ChangePasswordState({
    this.isSubmitting = false,
    this.isSuccess = false,
    this.errorMessage,
  });

  ChangePasswordState copyWith({
    bool? isSubmitting,
    bool? isSuccess,
    String? errorMessage,
  }) {
    return ChangePasswordState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSuccess: isSuccess ?? this.isSuccess,
      errorMessage: errorMessage,
    );
  }
}

// Notifier
class ChangePasswordNotifier extends StateNotifier<ChangePasswordState> {
  ChangePasswordNotifier() : super(const ChangePasswordState());

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
    required String language,
  }) async {
    state = state.copyWith(
      isSubmitting: true,
      isSuccess: false,
      errorMessage: null,
    );

    try {
      final user = await UserPreferences.getUser();
      if (user == null) {
        debugPrint('❌ changePassword: user is null');
        state = state.copyWith(
          isSubmitting: false,
          errorMessage: language == 'ar'
              ? 'يرجى تسجيل الدخول أولاً'
              : 'Please login first',
        );
        return;
      }

      final isCustomer = user.isCustomer == 1 || user.isCustomer == true;

      debugPrint('🔑 changePassword request:');
      debugPrint(
        '   accId: ${user.encryptedUserID ?? user.id.toString() ?? ""}',
      );
      debugPrint('   language: $language');
      debugPrint('   isCustomer: $isCustomer');

      final result = await Apis.changePassword(
        accId: user.id.toString(),
        oldPassword: oldPassword,
        newPassword: newPassword,
        language: language,
        isCustomer: isCustomer,
      );

      debugPrint('🔑 changePassword response: $result');
      debugPrint('   success: ${result['success']}');
      debugPrint('   message: ${result['message']}');

      if (result['success'] == 'true') {
        debugPrint('✅ changePassword: success');
        state = state.copyWith(isSubmitting: false, isSuccess: true);
      } else {
        debugPrint('⚠️ changePassword: failed - ${result['message']}');
        state = state.copyWith(
          isSubmitting: false,
          errorMessage: result['message'],
        );
      }
    } catch (e, stackTrace) {
      debugPrint('❌ changePassword provider error: $e');
      debugPrint('   stackTrace: $stackTrace');
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: language == 'ar'
            ? 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.'
            : 'An unexpected error occurred. Please try again.',
      );
    }
  }

  void reset() {
    state = const ChangePasswordState();
  }
}

// Provider
final changePasswordProvider =
    StateNotifierProvider.autoDispose<
      ChangePasswordNotifier,
      ChangePasswordState
    >((ref) => ChangePasswordNotifier());
