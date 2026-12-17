class MyRequestModel {
  final String customerId;
  final String referenceNo;
  final String status;
  final String text;
  final String serviceName;
  final String date;
  final bool hasPaymentDetails;
  final bool paymentPending;

  const MyRequestModel({
    required this.customerId,
    required this.referenceNo,
    required this.status,
    required this.text,
    required this.serviceName,
    required this.date,
    this.hasPaymentDetails = false,
    this.paymentPending = false,
  });

  factory MyRequestModel.fromJson(Map<String, dynamic> json) {
    final rawPayments = json['PaymentDetails'];

    final hasPaymentDetails = rawPayments is List && rawPayments.isNotEmpty;

    final paymentPending =
        hasPaymentDetails &&
        rawPayments.any((item) {
          if (item is! Map) return false;

          final value = item['PaymentPending'];

          return value == true ||
              value == 1 ||
              value?.toString().toLowerCase() == 'true';
        });

    return MyRequestModel(
      customerId: json['CustomerId']?.toString() ?? '',
      referenceNo: json['ReferenceNo']?.toString() ?? '',
      status: json['Status']?.toString() ?? '',
      text: json['Text']?.toString() ?? '',
      serviceName: json['ServiceName']?.toString() ?? '',
      date: json['Date']?.toString() ?? '',
      hasPaymentDetails: hasPaymentDetails,
      paymentPending: paymentPending,
    );
  }
}
