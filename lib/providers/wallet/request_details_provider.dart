import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/network/apis_services.dart';

class RequestDetailsState {
  final bool loading;
  final Map<String, dynamic>? requestDetails;
  final List<dynamic> comments;
  final bool paymentPending;
  final String paymentRefNo;
  final String? error;

  RequestDetailsState({
    this.loading = false,
    this.requestDetails,
    this.comments = const [],
    this.paymentPending = false,
    this.paymentRefNo = '',
    this.error,
  });

  RequestDetailsState copyWith({
    bool? loading,
    Map<String, dynamic>? requestDetails,
    List<dynamic>? comments,
    bool? paymentPending,
    String? paymentRefNo,
    String? error,
  }) {
    return RequestDetailsState(
      loading: loading ?? this.loading,
      requestDetails: requestDetails ?? this.requestDetails,
      comments: comments ?? this.comments,
      paymentPending: paymentPending ?? this.paymentPending,
      paymentRefNo: paymentRefNo ?? this.paymentRefNo,
      error: error,
    );
  }
}

class RequestDetailsNotifier extends StateNotifier<RequestDetailsState> {
  final String reqId;

  RequestDetailsNotifier(this.reqId) : super(RequestDetailsState()) {
    fetchRequestDetails();
  }
  bool _extractPaymentPending(Map<String, dynamic> data) {
    // Check the dedicated flag first
    if (data['ShowPayment'] == true) return true;

    // Then check PaymentDetails array
    final rawPayments = data['PaymentDetails'];
    if (rawPayments is! List || rawPayments.isEmpty) return false;

    return rawPayments.any((item) {
      if (item is! Map) return false;
      final value = item['PaymentPending'];
      return value == true ||
          value == 1 ||
          value?.toString().toLowerCase() == 'true';
    });
  }

  String? _extractPaymentRefNo(Map<String, dynamic> data) {
    final rawPayments = data['PaymentDetails'];
    if (rawPayments is! List || rawPayments.isEmpty) return null;

    for (final item in rawPayments) {
      if (item is! Map) continue;
      final ref = (item['PaymentRefNo'] ?? item['PaymentRef'])
          ?.toString()
          .trim();
      if (ref != null && ref.isNotEmpty) return ref;
    }

    return null;
  }

  Future<void> fetchRequestDetails() async {
    state = state.copyWith(loading: true, error: null);

    try {
      final response = await Apis.GetRequestCommentsService(reqid: reqId);

      final data = response['data'] is String
          ? json.decode(response['data'])
          : response['data'];

      // --- Parse PaymentDetails array ---
      final rawPayments = data['PaymentDetails'];
      final hasPayments = rawPayments is List && rawPayments.isNotEmpty;

      final paymentPending =
          data['ShowPayment'] == true ||
          (hasPayments &&
              rawPayments.any((item) {
                if (item is! Map) return false;
                final value = item['PaymentPending'];
                return value == true ||
                    value == 1 ||
                    value?.toString().toLowerCase() == 'true';
              }));

      final paymentRefNo = hasPayments
          ? rawPayments
                    .whereType<Map>()
                    .map(
                      (item) => (item['PaymentRefNo'] ?? item['PaymentRef'])
                          ?.toString()
                          .trim(),
                    )
                    .firstWhere(
                      (ref) => ref != null && ref.isNotEmpty,
                      orElse: () => null,
                    ) ??
                data['RefNo']?.toString() ??
                ''
          : data['RefNo']?.toString() ?? '';

      state = state.copyWith(
        loading: false,
        requestDetails: {
          "RefNo": data['RefNo'],
          "Status": data['RequestStatus'],
          "Duration": data['Duration'],
          "ServiceName": data['ServiceNameEn'],
          "ServiceNameAr": data['ServiceNameAr'],
          "SubmissionDate": data['SubmissionDate'],
        },
        comments: data['Comments'] ?? [],
        paymentPending: paymentPending,
        paymentRefNo: paymentRefNo,
      );
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  void refresh() {
    fetchRequestDetails();
  }
}

final requestDetailsProvider =
    StateNotifierProvider.family<
      RequestDetailsNotifier,
      RequestDetailsState,
      String
    >((ref, reqId) {
      return RequestDetailsNotifier(reqId);
    });
