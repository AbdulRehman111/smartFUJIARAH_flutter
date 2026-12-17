import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';
import 'package:smartfujairah/models/manjami_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/providers/language_provider.dart';

class ManjamiState {
  final bool isLoading;
  final ManjamiBinResponse? data;
  final String? error;
  final bool hasInternet;
  final User? user;

  // 🚀 NEW: one-time events
  final String? successEvent;
  final String? errorEvent;

  const ManjamiState({
    this.isLoading = false,
    this.data,
    this.error,
    this.hasInternet = true,
    this.user,
    this.successEvent,
    this.errorEvent,
  });

  ManjamiState copyWith({
    bool? isLoading,
    ManjamiBinResponse? data,
    String? error,
    bool? hasInternet,
    User? user,
    String? successEvent,
    String? errorEvent,
  }) {
    return ManjamiState(
      isLoading: isLoading ?? this.isLoading,
      data: data ?? this.data,
      error: error,
      hasInternet: hasInternet ?? this.hasInternet,
      user: user ?? this.user,
      successEvent: successEvent,
      errorEvent: errorEvent,
    );
  }
}

class ManjamiNotifier extends StateNotifier<ManjamiState> {
  ManjamiNotifier() : super(const ManjamiState());

  /// ✅ INIT
  Future<void> init() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final user = await UserPreferences.getUser();

      if (user == null) {
        state = state.copyWith(isLoading: false, errorEvent: "User not found");
        return;
      }

      final response = await Apis.getManjamiBinDetails(
        customerType: user.customerType,
        encryptedUserId: user.encryptedUserID,
      );

      state = state.copyWith(isLoading: false, data: response, user: user);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorEvent: e.toString());
    }
  }

  /// 🚀 SUBMIT REQUEST (FIXED)
  Future<void> submitRequest({
    required WidgetRef ref,
    required dynamic campaignId,
    required String? binTagId,
    required String? userRole,
  }) async {
    final lang = ref.read(languageProvider);
    final isArabic = lang.isRTL;

    if (!state.hasInternet) {
      state = state.copyWith(
        errorEvent: isArabic
            ? 'لا يوجد اتصال بالإنترنت'
            : 'No internet connection',
      );
      return;
    }

    if (campaignId == null || binTagId == null || userRole == null) {
      state = state.copyWith(
        errorEvent: Translations.get(
          'manjami.missingParams',
          isArabic ? 'ar' : 'en',
        ),
      );
      return;
    }

    state = state.copyWith(
      isLoading: true,
      errorEvent: null,
      successEvent: null,
    );

    try {
      final deviceID = await getAppDeviceId();

      final response = await Apis.manjamiSubmitRequest(
        binTagId: binTagId,
        userRole: userRole,
        campaignCode: campaignId.toString(),
        deviceId: deviceID,
      );

      if (response == null) {
        state = state.copyWith(
          isLoading: false,
          errorEvent: Translations.get(
            'manjami.submissionFailed',
            isArabic ? 'ar' : 'en',
          ),
        );
        return;
      }

      final isSuccess = response['IsSucsess'] ?? false;
      final result = response['Result'] ?? '';

      if (isSuccess) {
        // Store just the ref number — the UI formats the full message
        state = state.copyWith(
          isLoading: false,
          successEvent: result.toString(),
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          errorEvent: isArabic
              ? (response['ErrorMessageAr'] ?? 'فشل الإرسال')
              : (response['ErrorMessage'] ?? 'Submission failed'),
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorEvent: Translations.get(
          'manjami.networkError',
          isArabic ? 'ar' : 'en',
        ),
      );
    }
  }

  /// ✅ REFRESH
  Future<void> refresh() async {
    if (state.user == null) return;

    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await Apis.getManjamiBinDetails(
        customerType: state.user!.customerType,
        encryptedUserId: state.user!.encryptedUserID,
      );

      state = state.copyWith(isLoading: false, data: response);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorEvent: e.toString());
    }
  }

  /// ✅ CLEAR ALL
  void clear() {
    state = const ManjamiState();
  }

  /// ✅ CLEAR EVENTS ONLY
  void clearEvents() {
    state = state.copyWith(successEvent: null, errorEvent: null);
  }

  /// ✅ INTERNET
  void setInternet(bool value) {
    state = state.copyWith(hasInternet: value);
  }
}

/// ✅ PROVIDER
final manjamiProvider = StateNotifierProvider<ManjamiNotifier, ManjamiState>(
  (ref) => ManjamiNotifier(),
);
