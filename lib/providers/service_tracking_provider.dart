import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';

class TrackingState {
  final bool loading;
  final Map<String, dynamic>? result;
  final String languageCode;
  final String error;

  TrackingState({
    this.loading = false,
    this.result,
    this.languageCode = "en",
    this.error = "",
  });

  TrackingState copyWith({
    bool? loading,
    Map<String, dynamic>? result,
    String? languageCode,
    String? error,
  }) {
    return TrackingState(
      loading: loading ?? this.loading,
      result: result ?? this.result,
      languageCode: languageCode ?? this.languageCode,
      error: error ?? this.error,
    );
  }
}

class TrackingNotifier extends StateNotifier<TrackingState> {
  TrackingNotifier() : super(TrackingState());

  final TextEditingController controller = TextEditingController();
  User? user;
  LanguageNotifier? _t;

  Future<void> init(LanguageNotifier languageNotifier) async {
    _t = languageNotifier;
    user = await UserPreferences.getUser();
    state = state.copyWith(languageCode: languageNotifier.state.languageCode);
  }

  void setLanguage(String lang) {
    state = state.copyWith(languageCode: lang);
  }

  void clear() {
    controller.clear();
    state = state.copyWith(result: null, error: "");
  }

  void clearError() {
    state = state.copyWith(error: "");
  }

  void reset() {
    state = TrackingState();
    controller.clear();
  }

  String parseDate(String? raw) {
    if (raw == null || !raw.contains("Date")) return "-";
    final millis = int.tryParse(raw.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    final dt = DateTime.fromMillisecondsSinceEpoch(millis);
    return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
  }

  Future<void> getTracking({
    required String requestId,
    required String customerType,
    required String userId,
  }) async {
    if (requestId.trim().isEmpty) {
      state = state.copyWith(
        error:
            _t?.t('tracking.enterReference') ??
            (state.languageCode == "ar"
                ? "الرجاء إدخال الرقم المرجعي"
                : "Please enter the reference number"),
      );
      return;
    }

    state = state.copyWith(loading: true, error: "");

    try {
      final response = await Apis.requestStatusDetails(
        requestId: requestId.trim(),
        customerType: customerType,
        userId: userId,
      );

      if (response == null) {
        state = state.copyWith(
          loading: false,
          error: _t?.t('tracking.noResponse') ?? "No response from server",
        );
        return;
      }

      if (response["Results"] == "Success") {
        final reqRaw = response["ReserveCodeRequest"];
        final logRaw = response["RequestLog"];

        final req = reqRaw is String ? jsonDecode(reqRaw) : reqRaw;
        final logs = logRaw is String ? jsonDecode(logRaw) : logRaw;

        state = state.copyWith(
          loading: false,
          result: {
            "request": (req is List && req.isNotEmpty) ? req.first : req,
            "logs": (logs is List) ? logs : [],
          },
        );
      } else {
        state = state.copyWith(
          loading: false,
          error: state.languageCode == "ar"
              ? response["StatusMessageAr"] ??
                    _t?.t('tracking.unknownError') ??
                    "خطأ"
              : response["StatusMessage"] ??
                    _t?.t('tracking.unknownError') ??
                    "Error",
        );
      }
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error:
            _t?.t('tracking.connectionError') ??
            "Connection error. Please try again",
      );
    }
  }
}

final trackingProvider = StateNotifierProvider<TrackingNotifier, TrackingState>(
  (ref) => TrackingNotifier(),
);
