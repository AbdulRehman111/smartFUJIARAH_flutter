class UserPlot {
  final String plotId;
  final String plotNo;
  final String blockCode;
  final String plotTypeName;
  final String status;
  final String remarks;
  final String statusDate;
  final String reserveCode;
  final String coordinates;
  final String size;
  final String scheme;
  final String schemeId;

  UserPlot({
    required this.plotId,
    required this.plotNo,
    required this.blockCode,
    required this.plotTypeName,
    required this.status,
    required this.remarks,
    required this.statusDate,
    required this.reserveCode,
    required this.coordinates,
    required this.size,
    required this.scheme,
    required this.schemeId,
  });

  factory UserPlot.fromJson(Map<String, dynamic> json, String language) {
    return UserPlot(
      plotId: json['schplot_id']?.toString() ?? '',
      plotNo: json['schplot_plotid']?.toString() ?? '',
      blockCode: json['schplot_blockcode']?.toString() ?? '',
      plotTypeName: language == 'AR'
          ? (json['plottype_name_ar'] ?? '')
          : (json['plottype_name'] ?? ''),
      status: json['schplot_status']?.toString() ?? '',
      remarks: language == 'AR'
          ? (json['schplot_status_desc_ar'] ?? '')
          : (json['schplot_status_desc'] ?? ''),
      statusDate: _convertJsonDate(json['schplot_status_timestamp']),
      reserveCode: json['schplot_fmreservecode']?.toString() ?? '',
      coordinates: json['schplot_coordinates']?.toString() ?? '',
      size: json['schplot_size']?.toString() ?? '',
      scheme: json['sch_name']?.toString() ?? '',
      schemeId: json['sch_id']?.toString() ?? '',
    );
  }

  static String _convertJsonDate(String? dateString) {
    if (dateString == null || !dateString.contains('Date')) return '';
    final match = RegExp(r'\d+').firstMatch(dateString);
    if (match == null) return '';
    final timestamp = int.parse(match.group(0)!);
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return "${date.day}/${date.month}/${date.year}";
  }

  @override
  String toString() {
    return 'UserPlot(plotId: $plotId, status: $status, remarks: $remarks)';
  }
}
