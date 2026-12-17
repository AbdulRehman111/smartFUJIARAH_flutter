class NotificationModel {
  final String message;
  final String refNo;
  final DateTime messageDate;
  final bool isRead;

  NotificationModel({
    required this.message,
    required this.refNo,
    required this.messageDate,
    required this.isRead,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate;
    try {
      parsedDate = json['MessageDate'] != null
          ? DateTime.parse(json['MessageDate'])
          : DateTime.now();
    } catch (_) {
      parsedDate = DateTime.now();
    }

    return NotificationModel(
      message: json['Message']?.toString() ?? 'No message',
      refNo: json['ReferenceNumber']?.toString() ?? 'No ReferenceNumber',
      messageDate: parsedDate,
      isRead: json['IsRead'] ?? false,
    );
  }
}
