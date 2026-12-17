class PlotHistoryModel {
  final int id;
  final int seqId;
  final String status;
  final String user;
  final String desc;
  final String descAr;
  final DateTime date;

  PlotHistoryModel({
    required this.id,
    required this.seqId,
    required this.status,
    required this.user,
    required this.desc,
    required this.descAr,
    required this.date,
  });

  factory PlotHistoryModel.fromJson(Map<String, dynamic> json) {
    return PlotHistoryModel(
      id: json["schplotsh_id"],
      seqId: json["schplotsh_seqid"],
      status: json["schplotsh_status"],
      user: json["schplotsh_username"],
      desc: json["schplotsh_desc"],
      descAr: json["schplotsh_desc_ar"],
      date: _parseDotNetDate(json["schplotsh_timestamp"]),
    );
  }

  static DateTime _parseDotNetDate(String raw) {
    final number = int.parse(raw.replaceAll(RegExp(r'[^0-9]'), ''));
    return DateTime.fromMillisecondsSinceEpoch(number);
  }
}
