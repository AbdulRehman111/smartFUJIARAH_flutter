import 'package:xml/xml.dart';

class ComplaintTypeModel {
  final int id;
  final String nameEn;
  final String nameAr;

  const ComplaintTypeModel({
    required this.id,
    required this.nameEn,
    required this.nameAr,
  });

  /// Parse from XML element:
  /// <WalletController.ComplaintType>
  ///   <Id>1</Id>
  ///   <TypeNameAr>تزوير</TypeNameAr>
  ///   <TypeNameEn>Forgery</TypeNameEn>
  /// </WalletController.ComplaintType>
  factory ComplaintTypeModel.fromXml(XmlElement element) {
    return ComplaintTypeModel(
      id: int.tryParse(element.getElement('Id')?.innerText ?? '0') ?? 0,
      nameEn: element.getElement('TypeNameEn')?.innerText ?? '',
      nameAr: element.getElement('TypeNameAr')?.innerText ?? '',
    );
  }

  /// Parse full XML response into list
  static List<ComplaintTypeModel> parseXmlResponse(String xmlString) {
    final document = XmlDocument.parse(xmlString);
    final root = document.rootElement;

    return root
        .findElements('WalletController.ComplaintType')
        .map((element) => ComplaintTypeModel.fromXml(element))
        .toList();
  }

  factory ComplaintTypeModel.fromJson(Map<String, dynamic> json) {
    return ComplaintTypeModel(
      id: json['Id'] ?? json['id'] ?? 0,
      nameEn: json['TypeNameEn'] ?? json['nameEn'] ?? json['name_en'] ?? '',
      nameAr: json['TypeNameAr'] ?? json['nameAr'] ?? json['name_ar'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nameEn': nameEn,
    'nameAr': nameAr,
  };
}
