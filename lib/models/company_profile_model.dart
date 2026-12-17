class CompanyProfileDetails {
  final int companyId;
  final String companyNameEn;
  final String companyNameAr;
  final String owner;
  final String contactNo;
  final String mobileNo;
  final String email;
  final String faxNo;
  final String tradeLicenseNo;
  final String establishmentType;
  final String riskType;
  final String supervisor1;
  final String supervisor2;
  final int noOfEmployees;
  final String vatNo;
  final String establishedDate;
  final String issueDate;
  final String expiryDate;
  final bool isFujLicense;
  final bool isLicenseDataFromMegastone;
  final int emirateId;
  final int cityId;
  final int locationId;

  CompanyProfileDetails({
    required this.companyId,
    required this.companyNameEn,
    required this.companyNameAr,
    required this.owner,
    required this.contactNo,
    required this.mobileNo,
    required this.email,
    required this.faxNo,
    required this.tradeLicenseNo,
    required this.establishmentType,
    required this.riskType,
    required this.supervisor1,
    required this.supervisor2,
    required this.noOfEmployees,
    required this.vatNo,
    required this.establishedDate,
    required this.issueDate,
    required this.expiryDate,
    required this.isFujLicense,
    required this.isLicenseDataFromMegastone,
    required this.emirateId,
    required this.cityId,
    required this.locationId,
  });

  factory CompanyProfileDetails.fromJson(Map<String, dynamic> json) {
    return CompanyProfileDetails(
      companyId: json['CompanyId'] ?? 0,
      companyNameEn: json['CompanyName_En'] ?? '',
      companyNameAr: json['CompanyName_Ar'] ?? '',
      owner: json['Owner'] ?? '',
      contactNo: json['ContactNo'] ?? '',
      mobileNo: json['MobileNo'] ?? '',
      email: json['Email'] ?? '',
      faxNo: json['FaxNo'] ?? '',
      tradeLicenseNo: json['TradeLicenseNo'] ?? '',
      establishmentType: json['EstablishmentType'] ?? '',
      riskType: json['RiskType'] ?? '',
      supervisor1: json['Supervisor1'] ?? '',
      supervisor2: json['Supervisor2'] ?? '',
      noOfEmployees: json['NoOfEmployees'] ?? 0,
      vatNo: json['VatNo'] ?? '',
      establishedDate: json['EstablishedDate'] ?? '',
      issueDate: json['IssueDate'] ?? '',
      expiryDate: json['ExpiryDate'] ?? '',
      isFujLicense: json['IsFujLicense'] ?? false,
      isLicenseDataFromMegastone: json['IsLicenseDataFromMegastone'] ?? false,
      emirateId: json['EmirateId'] ?? 0,
      cityId: json['CityId'] ?? 0,
      locationId: json['LocationId'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'CompanyId': companyId,
      'CompanyName_En': companyNameEn,
      'CompanyName_Ar': companyNameAr,
      'Owner': owner,
      'ContactNo': contactNo,
      'MobileNo': mobileNo,
      'Email': email,
      'FaxNo': faxNo,
      'TradeLicenseNo': tradeLicenseNo,
      'EstablishmentType': establishmentType,
      'RiskType': riskType,
      'Supervisor1': supervisor1,
      'Supervisor2': supervisor2,
      'NoOfEmployees': noOfEmployees,
      'VatNo': vatNo,
      'EstablishedDate': establishedDate,
      'IssueDate': issueDate,
      'ExpiryDate': expiryDate,
      'IsFujLicense': isFujLicense,
      'IsLicenseDataFromMegastone': isLicenseDataFromMegastone,
      'EmirateId': emirateId,
      'CityId': cityId,
      'LocationId': locationId,
    };
  }
}
