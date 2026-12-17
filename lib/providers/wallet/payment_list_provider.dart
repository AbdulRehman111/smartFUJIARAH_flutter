// lib/providers/payment_list_provider.dart

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/network/apis_services.dart';

class PaymentItem {
  final String serName;
  final String refNo;
  final String mainRefNo;
  final String? fileName;
  final String? pathOnServer;

  PaymentItem({
    required this.serName,
    required this.refNo,
    required this.mainRefNo,
    this.fileName,
    this.pathOnServer,
  });

  bool get hasReceipt =>
      fileName != null &&
      fileName!.isNotEmpty &&
      pathOnServer != null &&
      pathOnServer!.isNotEmpty;

  factory PaymentItem.fromJson(Map<String, dynamic> json) {
    return PaymentItem(
      serName: json['SerName'] ?? '',
      refNo: json['RefNo'] ?? '',
      mainRefNo: json['MainRefNo'] ?? '',
      fileName: json['fileName'],
      pathOnServer: json['pathOnserver'],
    );
  }
}

class PaymentListState {
  final bool isLoading;
  final bool hasError;
  final String? errorMessage;
  final List<PaymentItem> completedPayments;
  final List<PaymentItem> pendingPayments;
  final Set<String> downloadingRefs;
  final Uint8List? downloadedBytes;

  const PaymentListState({
    this.isLoading = false,
    this.hasError = false,
    this.errorMessage,
    this.completedPayments = const [],
    this.pendingPayments = const [],
    this.downloadingRefs = const {},
    this.downloadedBytes,
  });

  bool get isEmpty => completedPayments.isEmpty && pendingPayments.isEmpty;

  PaymentListState copyWith({
    bool? isLoading,
    bool? hasError,
    String? errorMessage,
    List<PaymentItem>? completedPayments,
    List<PaymentItem>? pendingPayments,
    Set<String>? downloadingRefs,
    Uint8List? downloadedBytes,
    bool clearDownload = false,
  }) {
    return PaymentListState(
      isLoading: isLoading ?? this.isLoading,
      hasError: hasError ?? this.hasError,
      errorMessage: errorMessage ?? this.errorMessage,
      completedPayments: completedPayments ?? this.completedPayments,
      pendingPayments: pendingPayments ?? this.pendingPayments,
      downloadingRefs: downloadingRefs ?? this.downloadingRefs,
      downloadedBytes: clearDownload
          ? null
          : (downloadedBytes ?? this.downloadedBytes),
    );
  }
}

class PaymentListNotifier extends StateNotifier<PaymentListState> {
  PaymentListNotifier() : super(const PaymentListState());

  Future<void> fetchPayments({
    required String userId,
    required String customerType,
    String language = 'en',
  }) async {
    state = state.copyWith(
      isLoading: true,
      hasError: false,
      errorMessage: null,
    );

    try {
      final data = await Apis.getPaymentList(
        userId: userId,
        customerType: customerType,
        languageCode: language,
      );

      final completed = (data['completedPayments'] as List? ?? [])
          .map((e) => PaymentItem.fromJson(e))
          .toList();

      final pending = (data['pendingPayments'] as List? ?? [])
          .map((e) => PaymentItem.fromJson(e))
          .toList();

      state = state.copyWith(
        isLoading: false,
        completedPayments: completed,
        pendingPayments: pending,
      );
    } catch (e) {
      debugPrint("PaymentList Error: $e");
      state = state.copyWith(
        isLoading: false,
        hasError: true,
        errorMessage: e.toString(),
      );
    }
  }

  /// Downloads receipt bytes using the same API as CrmFiles
  Future<bool> downloadReceipt(PaymentItem item) async {
    if (!item.hasReceipt) return false;

    state = state.copyWith(
      downloadingRefs: {...state.downloadingRefs, item.refNo},
    );

    try {
      final bytes = await Apis.downloadCrmFile(item.pathOnServer!);

      _removeDownloading(item.refNo);

      if (bytes == null) {
        state = state.copyWith(clearDownload: true);
        return false;
      }

      state = state.copyWith(downloadedBytes: bytes);
      return true;
    } catch (e) {
      debugPrint("Download Receipt Error: $e");
      _removeDownloading(item.refNo);
      state = state.copyWith(clearDownload: true);
      return false;
    }
  }

  void _removeDownloading(String refNo) {
    final updated = {...state.downloadingRefs};
    updated.remove(refNo);
    state = state.copyWith(downloadingRefs: updated);
  }

  void clearDownload() {
    state = state.copyWith(clearDownload: true);
  }
}

final paymentListProvider =
    StateNotifierProvider<PaymentListNotifier, PaymentListState>(
      (ref) => PaymentListNotifier(),
    );
