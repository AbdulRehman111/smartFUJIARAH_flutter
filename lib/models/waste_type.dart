class WasteTypeModel {
  final int id;
  final String nameEn;
  final String nameAr;

  WasteTypeModel({
    required this.id,
    required this.nameEn,
    required this.nameAr,
  });

  factory WasteTypeModel.fromJson(Map<String, dynamic> json) {
    return WasteTypeModel(
      id: json['Id'],
      nameEn: json['NameEn'] ?? '',
      nameAr: json['NameAr'] ?? '',
    );
  }
}
