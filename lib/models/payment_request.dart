class PaymentRequest {
  final String referenceNumber;
  final double amount;
  final String currency;
  final String? customerEmail;
  final String? description;

  PaymentRequest({
    required this.referenceNumber,
    required this.amount,
    this.currency = 'AED',
    this.customerEmail,
    this.description,
  });

  Map<String, dynamic> toMap() {
    return {
      'referenceNumber': referenceNumber,
      'amount': amount,
      'currency': currency,
      'customerEmail': customerEmail ?? '',
      // 'customerEmail': 'abdulrehmanhanif111@gmail.com',
      'description': description ?? '',
    };
  }

  int get amountInMinorUnits => (amount * 100).round();
}
