import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/models/complaint_type_report_to_us.dart';

import 'package:smartfujairah/models/report_to_us_model.dart';
import 'package:smartfujairah/network/apis_services.dart';

// ══════════════════════════════════════════
// Report Submission
// ══════════════════════════════════════════

class ReportSubmissionNotifier extends StateNotifier<ReportSubmissionState> {
  ReportSubmissionNotifier() : super(const ReportSubmissionState());

  void reset() => state = const ReportSubmissionState();

  Future<bool> submit(ReportToUsRequest request) async {
    state = state.copyWith(isSubmitting: true, error: null, successRefNo: null);

    final response = await Apis.submitReportToUs(request);

    debugPrint("API SUCCESS: ${response.success}");
    debugPrint("API REF NO: ${response.refNo}");

    if (response.success) {
      state = state.copyWith(isSubmitting: false, successRefNo: response.refNo);

      debugPrint("STATE REF NO: ${state.successRefNo}");

      return true;
    }

    state = state.copyWith(
      isSubmitting: false,
      error: response.error ?? 'unknown_error',
    );

    return false;
  }
}

final reportSubmissionProvider =
    StateNotifierProvider.autoDispose<
      ReportSubmissionNotifier,
      ReportSubmissionState
    >((ref) => ReportSubmissionNotifier());

// ══════════════════════════════════════════
// Complaint Types (loaded from API)
// ══════════════════════════════════════════

class ComplaintTypesState {
  final List<ComplaintTypeModel> types;
  final bool isLoading;
  final String? error;

  const ComplaintTypesState({
    this.types = const [],
    this.isLoading = false,
    this.error,
  });

  ComplaintTypesState copyWith({
    List<ComplaintTypeModel>? types,
    bool? isLoading,
    String? error,
  }) {
    return ComplaintTypesState(
      types: types ?? this.types,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class ComplaintTypesNotifier extends StateNotifier<ComplaintTypesState> {
  ComplaintTypesNotifier() : super(const ComplaintTypesState());

  Future<void> fetchComplaintTypes() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final types = await Apis.getComplaintTypes_reportToUs();
      state = state.copyWith(types: types, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'connection_error');
    }
  }
}

final complaintTypesProvider =
    StateNotifierProvider<ComplaintTypesNotifier, ComplaintTypesState>(
      (ref) => ComplaintTypesNotifier(),
    );
