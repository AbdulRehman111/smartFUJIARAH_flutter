class InspectorManjamiState {
  final List<InspectorManjamiItem> items;
  final bool isLoading;

  InspectorManjamiState({this.items = const [], this.isLoading = false});

  InspectorManjamiState copyWith({
    List<InspectorManjamiItem>? items,
    bool? isLoading,
  }) {
    return InspectorManjamiState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class InspectorManjamiItem {
  final String reqID;
  final String refNo;
  final String requestTime;
  final String requestDate;
  final String empName;
  final String empMobile;
  final String binTagID;
  final String comments;
  final String? collectedQuantity;
  final String? collectedOn;

  final double locationX;
  final double locationY;

  InspectorManjamiItem({
    required this.reqID,
    required this.refNo,
    required this.requestTime,
    required this.requestDate,
    required this.empName,
    required this.empMobile,
    required this.binTagID,
    required this.comments,
    this.collectedQuantity,
    this.collectedOn,
    required this.locationX,
    required this.locationY,
  });

  factory InspectorManjamiItem.fromJson(Map<String, dynamic> json) {
    return InspectorManjamiItem(
      reqID: json['ReqID']?.toString() ?? json['RequestID']?.toString() ?? '',

      refNo: json['RefNo']?.toString() ?? '',

      requestTime: json['RequestTime']?.toString() ?? '',

      requestDate: json['RequestTime']?.toString() ?? '',

      empName: json['EmpName']?.toString() ?? '',

      empMobile: json['EmpMobile']?.toString() ?? '',

      binTagID: json['BinTagID']?.toString() ?? '',

      comments: json['Comments']?.toString() ?? '',

      collectedQuantity: json['CollectedQuantity']?.toString(),

      collectedOn: json['CollectedOn']?.toString(),

      locationX: double.tryParse(json['LocationX']?.toString() ?? '') ?? 0.0,

      locationY: double.tryParse(json['LocationY']?.toString() ?? '') ?? 0.0,
    );
  }
}
