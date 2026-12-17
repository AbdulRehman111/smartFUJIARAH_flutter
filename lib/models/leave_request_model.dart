class LeaveRequestResponse {
  final bool isSuccess;
  final String status;
  final int result;
  final List<LeaveRequest> requests;

  LeaveRequestResponse({
    required this.isSuccess,
    required this.status,
    required this.result,
    required this.requests,
  });

  factory LeaveRequestResponse.fromJson(Map<String, dynamic> json) {
    final root = json['PostResponseGetLeaveRequest'] ?? json;

    final typeList = root['TypeList'];

    List<dynamic> rawList = [];

    // ✅ Handle ALL possible API formats safely
    if (typeList is List) {
      rawList = typeList;
    } else if (typeList is Map) {
      rawList = typeList['LeaveRequestClass'] ?? [];
    }

    final parsedList = rawList
        .whereType<Map<String, dynamic>>()
        .map((e) => LeaveRequest.fromJson(e))
        .toList();

    return LeaveRequestResponse(
      isSuccess:
          root['IsSucsess'] == true ||
          root['IsSucsess'].toString().toLowerCase() == 'true',

      status: root['status'] ?? '',
      result: int.tryParse(root['Result'].toString()) ?? 0,
      requests: parsedList,
    );
  }
}

class LeaveRequest {
  final String id;
  final String refNo;
  final String customerName;
  final String customerMobile;
  final String leaveType;
  final int leaveTypeId;
  final String startDate;
  final String endDate;
  final String startDateStr;
  final String endDateStr;
  final String status;
  final String filePath;
  final int noOfDays;
  final String submitTime;
  final int totalHoursConsumed;

  LeaveRequest({
    required this.id,
    required this.refNo,
    required this.customerName,
    required this.customerMobile,
    required this.leaveType,
    required this.leaveTypeId,
    required this.startDate,
    required this.endDate,
    required this.startDateStr,
    required this.endDateStr,
    required this.status,
    required this.filePath,
    required this.noOfDays,
    required this.submitTime,
    required this.totalHoursConsumed,
  });

  factory LeaveRequest.fromJson(Map<String, dynamic> json) {
    return LeaveRequest(
      id: _s(json['ID']),
      refNo: _s(json['RefNo']),
      customerName: _s(json['CustomerName']),
      customerMobile: _s(json['CustomerMobile']),
      leaveType: _s(json['LeaveTypeStr']),
      leaveTypeId: _i(json['LeaveTypeID']),
      startDate: _s(json['StartDate']),
      endDate: _s(json['EndDate']),
      startDateStr: _s(json['StartDateStr']),
      endDateStr: _s(json['EndDateStr']),
      status: _s(json['StatusEn']),
      filePath: _s(json['FilePath']),
      noOfDays: _i(json['NoOfDays']),
      submitTime: _s(json['SubmitTime']),
      totalHoursConsumed: _i(json['TotalHoursConsumed']),
    );
  }
  static String _s(dynamic v) => v?.toString() ?? '';
  static int _i(dynamic v) => int.tryParse(v?.toString() ?? '') ?? 0;
}
