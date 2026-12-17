class EmployeeBin {
  final String binId;
  final String binTagId;

  EmployeeBin({required this.binId, required this.binTagId});

  factory EmployeeBin.fromJson(Map<String, dynamic> json) {
    return EmployeeBin(
      binId: json['binId']?.toString() ?? '',

      binTagId: json['BinTagID']?.toString() ?? '',
    );
  }
}
