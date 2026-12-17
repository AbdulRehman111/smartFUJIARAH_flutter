import 'package:file_picker/file_picker.dart';

class ReportToUsRequest {
  final String name;
  final String email;
  final String phoneNumber;
  final String complaintText;
  final String complaintSubject;
  final String notes;
  final String witnessName;
  final int witnessCount;
  final String complaineeType;
  final String complaintAgainst;
  final String reportingType;
  final String customerType;
  final int customerId;
  final int userId;
  final List<PlatformFile> files;

  const ReportToUsRequest({
    required this.name,
    required this.email,
    required this.phoneNumber,
    required this.complaintText,
    required this.complaintSubject,
    required this.notes,
    required this.witnessName,
    required this.witnessCount,
    this.complaineeType = "Individual",
    required this.complaintAgainst,
    this.reportingType = "Direct Complaint",
    required this.customerType,
    required this.customerId,
    required this.userId,
    required this.files,
  });

  Map<String, dynamic> toJson(List<Map<String, String>> fileList) {
    final formattedComplaintText =
        '''
$complaintText
تاريخ :- ${DateTime.now()}
الاسم :- $name
هويه الإمارات :- $customerId
البريد الإلكتروني :- $email
اسم الشاهد :- $witnessName
نوع الإبلاغ :- $reportingType
مقترحات لتفادي الشكوى مستقبلا :- $notes
رقم الهاتف :- $phoneNumber
Type:- Governance
''';

    return {
      "name": name,
      "email": email,
      "phoneNumber": phoneNumber,
      "complaintText": formattedComplaintText,
      "complaintSubject": complaintSubject,
      "notes": notes,
      "WitnessName": witnessName,
      "witnessNumber": witnessCount.toString(),
      "ComplaineeType": complaineeType,
      "ComplaintAgainst": complaintAgainst,
      "ReportingType": reportingType,
      "fileList": fileList,
      "attachements": [],
      "customerType": customerType,
      "customerId": customerId,
      "userId": userId,
      "serviceid": 549,
      "complaintId": 0,
      "refNo": "",
      "categoryName": "",
      "xlocation": "",
      "ylocation": "",
    };
  }
}

class ReportToUsResponse {
  final bool success;
  final String refNo;
  final String? error;

  const ReportToUsResponse({
    required this.success,
    this.refNo = '',
    this.error,
  });

  factory ReportToUsResponse.fromJson(Map<String, dynamic> json) {
    return ReportToUsResponse(
      success: json['Success'] == true,
      refNo: json['Message']?.toString() ?? '',
    );
  }

  factory ReportToUsResponse.failure(String error) {
    return ReportToUsResponse(success: false, error: error);
  }
}

class ReportSubmissionState {
  final bool isSubmitting;
  final String? error;
  final String? successRefNo;

  const ReportSubmissionState({
    this.isSubmitting = false,
    this.error,
    this.successRefNo,
  });

  ReportSubmissionState copyWith({
    bool? isSubmitting,
    String? error,
    String? successRefNo,
  }) {
    return ReportSubmissionState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: error,
      successRefNo: successRefNo ?? this.successRefNo,
    );
  }
}
