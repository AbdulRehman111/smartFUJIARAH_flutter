import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/utils/common.dart';
import 'package:smartfujairah/models/leave_request_model.dart';
import 'package:smartfujairah/network/apis_services.dart';

class LeaveRequestState {
  final bool isLoading;
  final LeaveRequestResponse? data;
  final String? error;
  final bool hasInternet;

  const LeaveRequestState({
    this.isLoading = false,
    this.data,
    this.error,
    this.hasInternet = true,
  });

  LeaveRequestState copyWith({
    bool? isLoading,
    LeaveRequestResponse? data,
    String? error,
    bool? hasInternet,
  }) {
    return LeaveRequestState(
      isLoading: isLoading ?? this.isLoading,
      data: data ?? this.data,
      error: error,
      hasInternet: hasInternet ?? this.hasInternet,
    );
  }
}

class LeaveRequestNotifier extends StateNotifier<LeaveRequestState> {
  LeaveRequestNotifier() : super(const LeaveRequestState());

  String? _userId; // 👈 store it

  Future<void> init(String userId) async {
    _userId = userId;

    state = state.copyWith(isLoading: true, error: null);

    debugPrint('Leave requests loading');
    try {
      final response = await Apis.getMyLeaveRequests(
        encryptedUserId: normalizeEncrypted(userId),
      );

      state = state.copyWith(isLoading: false, data: response);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> refresh() async {
    if (_userId == null) return;
    await init(_userId!);
  }

  void clear() {
    _userId = null;
    state = const LeaveRequestState();
  }
}

/// Riverpod Provider
final leaveRequestProvider =
    StateNotifierProvider<LeaveRequestNotifier, LeaveRequestState>(
      (ref) => LeaveRequestNotifier(),
    );
