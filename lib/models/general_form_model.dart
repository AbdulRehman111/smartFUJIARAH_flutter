class GeneralFormResponse {
  final List<FormField> formFields;
  final List<RequiredFile> requiredFiles;

  GeneralFormResponse({required this.formFields, required this.requiredFiles});

  factory GeneralFormResponse.fromJson(Map<String, dynamic> json) {
    return GeneralFormResponse(
      formFields:
          (json['FormFields'] as List<dynamic>?)
              ?.map((e) => FormField.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      requiredFiles:
          (json['RequiredFiles'] as List<dynamic>?)
              ?.map((e) => RequiredFile.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class FormField {
  final int fieldId;
  final String fieldNameEn;
  final String fieldNameAr;
  final String dataType;
  final List<ListValue>? listValues;

  FormField({
    required this.fieldId,
    required this.fieldNameEn,
    required this.fieldNameAr,
    required this.dataType,
    this.listValues,
  });

  factory FormField.fromJson(Map<String, dynamic> json) {
    return FormField(
      fieldId: json['FieldID'] ?? 0,
      fieldNameEn: json['FieldNameEn'] ?? '',
      fieldNameAr: json['FieldNameAr'] ?? '',
      dataType: (json['DataType'] ?? 'Varchar').toString(),
      listValues: json['ListValues'] != null
          ? (json['ListValues'] as List<dynamic>)
                .map((e) => ListValue.fromJson(e as Map<String, dynamic>))
                .toList()
          : null,
    );
  }

  String label(bool isArabic) => isArabic ? fieldNameAr : fieldNameEn;

  bool get isDropdown => listValues != null && listValues!.isNotEmpty;
  bool get isNumber =>
      dataType.toLowerCase() == 'int' ||
      dataType.toLowerCase() == 'decimal' ||
      dataType.toLowerCase() == 'float';
  bool get isDate =>
      dataType.toLowerCase() == 'date' || dataType.toLowerCase() == 'datetime';
  bool get isBoolean =>
      dataType.toLowerCase() == 'bit' || dataType.toLowerCase() == 'boolean';
  bool get isText =>
      dataType.toLowerCase() == 'varchar' ||
      dataType.toLowerCase() == 'nvarchar' ||
      dataType.toLowerCase() == 'text';
}

class ListValue {
  final String value;
  final String textEn;
  final String textAr;

  ListValue({required this.value, required this.textEn, required this.textAr});

  factory ListValue.fromJson(Map<String, dynamic> json) {
    return ListValue(
      value: (json['ValueID'] ?? json['Value'] ?? json['ID'] ?? '').toString(),
      textEn: json['ValueEn'] ?? json['TextEn'] ?? json['NameEn'] ?? '',
      textAr: json['ValueAr'] ?? json['TextAr'] ?? json['NameAr'] ?? '',
    );
  }

  String label(bool isArabic) => isArabic ? textAr : textEn;
}

class RequiredFile {
  final int fieldId;
  final String fileNameEn;
  final String fileNameAr;

  RequiredFile({
    required this.fieldId,
    required this.fileNameEn,
    required this.fileNameAr,
  });

  factory RequiredFile.fromJson(Map<String, dynamic> json) {
    return RequiredFile(
      fieldId: json['FieldID'] ?? 0,
      fileNameEn: json['FileNameEn'] ?? '',
      fileNameAr: json['FileNameAr'] ?? '',
    );
  }

  String label(bool isArabic) => isArabic ? fileNameAr : fileNameEn;
}
