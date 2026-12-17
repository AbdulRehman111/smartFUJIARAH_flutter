class CrmFileModel {
  final int? id;
  final String type;
  final String? fileName;
  final String? path;
  final String subject;

  const CrmFileModel({
    this.id,
    required this.type,
    this.fileName,
    this.path,
    required this.subject,
  });

  bool get hasFile => id != null && fileName != null && path != null;

  factory CrmFileModel.fromJson(Map<String, dynamic> json) {
    return CrmFileModel(
      id: json['ID'] as int?,
      type: (json['Type'] ?? '') as String,
      fileName: json['FileName'] as String?,
      path: json['Path'] as String?,
      subject: (json['Subject'] ?? '') as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'ID': id,
    'Type': type,
    'FileName': fileName,
    'Path': path,
    'Subject': subject,
  };
}
