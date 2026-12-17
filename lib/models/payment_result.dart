enum PaymentStatus { success, failed, cancelled, pending }

class PaymentResult {
  final PaymentStatus status;
  final String message;
  final String? transactionId;
  final String? responseCode;
  final Map<String, dynamic>? rawData;

  PaymentResult({
    required this.status,
    required this.message,
    this.transactionId,
    this.responseCode,
    this.rawData,
  });

  bool get isSuccess => status == PaymentStatus.success;
  bool get isFailed => status == PaymentStatus.failed;
  bool get isCancelled => status == PaymentStatus.cancelled;
  bool get isPending => status == PaymentStatus.pending;
  @override
  String toString() {
    return 'PaymentResult(status: $status, message: $message, transactionId: $transactionId, responseCode: $responseCode, rawData: $rawData)';
  }

  factory PaymentResult.fromMap(Map<String, dynamic> map) {
    final statusStr = (map['status'] as String?)?.toLowerCase() ?? 'failed';
    PaymentStatus status;

    switch (statusStr) {
      case 'success':
      case 'captured':
      case 'authorized':
      case 'purchased':
        status = PaymentStatus.success;
        break;
      case 'cancelled':
      case 'canceled':
        status = PaymentStatus.cancelled;
        break;
      case 'pending':
        status = PaymentStatus.pending;
        break;
      default:
        status = PaymentStatus.failed;
    }

    return PaymentResult(
      status: status,
      message: map['message'] as String? ?? '',
      transactionId: map['transactionId'] as String?,
      responseCode: map['responseCode'] as String?,
      rawData: map,
    );
  }

  factory PaymentResult.failed(String message) {
    return PaymentResult(status: PaymentStatus.failed, message: message);
  }

  factory PaymentResult.cancelled() {
    return PaymentResult(
      status: PaymentStatus.cancelled,
      message: 'Payment was cancelled by user',
    );
  }
}
