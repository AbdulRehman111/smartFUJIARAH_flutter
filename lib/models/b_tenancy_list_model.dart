class BTenancyList {
  final String? eServiceNo; // 'EServiceNo'
  final String? contractNo; // 'ContractNo'
  final String? startDate; // 'StartDate' — dd/MM/yyyy
  final String? endDate; // 'EndDate'   — dd/MM/yyyy
  final String? filePath; // 'FilePath'  — PDF download URL

  const BTenancyList({
    this.eServiceNo,
    this.contractNo,
    this.startDate,
    this.endDate,
    this.filePath,
  });

  factory BTenancyList.fromJson(Map<String, dynamic> json) {
    return BTenancyList(
      eServiceNo: json['EServiceNo']?.toString(),
      contractNo: json['ContractNo']?.toString(),
      startDate: json['StartDate']?.toString(),
      endDate: json['EndDate']?.toString(),
      filePath: json['FilePath']?.toString(),
    );
  }

  // Parse dd/MM/yyyy — contract is active if EndDate is in the future
  bool get isActive {
    if (endDate == null) return true;
    try {
      final p = endDate!.split('/');
      if (p.length != 3) return true;
      final date = DateTime(int.parse(p[2]), int.parse(p[1]), int.parse(p[0]));
      return date.isAfter(DateTime.now());
    } catch (_) {
      return true;
    }
  }
}
