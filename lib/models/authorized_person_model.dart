// Person Search Result Model (matching API response)
class PersonSearchResult {
  final int id;
  final String idn;
  final String nameEn;
  final String nameAr;
  final String loginName;
  final String mobileNum;

  PersonSearchResult({
    required this.id,
    required this.idn,
    required this.nameEn,
    required this.nameAr,
    required this.loginName,
    required this.mobileNum,
  });

  factory PersonSearchResult.fromJson(Map<String, dynamic> json) {
    // Helper function to safely parse int from dynamic (String or int)
    int parseId(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value;
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    return PersonSearchResult(
      id: parseId(json['ID']),
      idn: json['IDN']?.toString().trim() ?? '',
      nameEn: json['Name_En']?.toString().trim() ?? '',
      nameAr: json['Name_Ar']?.toString().trim() ?? '',
      loginName: json['LoginName']?.toString().trim() ?? '',
      mobileNum: json['MobileNum']?.toString().trim() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ID': id,
      'IDN': idn,
      'Name_En': nameEn,
      'Name_Ar': nameAr,
      'LoginName': loginName,
      'MobileNum': mobileNum,
    };
  }
}

// Authorized Person Model
class AuthorizedPersonModel {
  final int sn;
  final String authorizedPersonType;
  final int authorizedPersonID;
  final String linkType;
  final String statusEn;
  final String statusAr;
  final String customerType;
  final int customerID;
  final String refNo;
  final String submitDate;
  final String authPersonNameEn;
  final String authPersonNameAr;
  final String? customerNameEn;
  final int id;
  final int statusid;

  AuthorizedPersonModel({
    required this.sn,
    required this.authorizedPersonType,
    required this.authorizedPersonID,
    required this.linkType,
    required this.statusEn,
    required this.statusAr,
    required this.customerType,
    required this.customerID,
    required this.refNo,
    required this.submitDate,
    required this.authPersonNameEn,
    required this.authPersonNameAr,
    this.customerNameEn,
    required this.id,
    required this.statusid,
  });

  factory AuthorizedPersonModel.fromJson(
    Map<String, dynamic> json,
    int serialNumber,
  ) {
    return AuthorizedPersonModel(
      sn: serialNumber,
      authorizedPersonType: json['AuthorizedPersonType']?.toString() ?? '',
      authorizedPersonID: json['AuthorizedPersonID'] ?? 0,
      linkType: json['LinkType']?.toString() ?? '',
      statusEn: json['StatusEn']?.toString() ?? '',
      statusAr: json['StatusAr']?.toString() ?? '',
      customerType: json['CustomerType']?.toString() ?? '',
      customerID: json['CustomerID'] ?? 0,
      refNo: json['RefNo']?.toString() ?? '',
      submitDate: json['SubmitDate']?.toString() ?? '',
      authPersonNameEn: json['AuthPersonNameEn']?.toString() ?? '',
      authPersonNameAr: json['AuthPersonNameAr']?.toString() ?? '',
      customerNameEn: json['CustomerNameEn']?.toString(),
      id: json['ID'] ?? 0,
      statusid: json['Statusid'] ?? 0,
    );
  }
}
