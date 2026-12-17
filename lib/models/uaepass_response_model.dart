class UAEPassUser {
  final String idn;
  final String email;
  final String dob;
  final String fullnameAR;
  final String fullnameEN;
  final String gender;
  final String idCardExpiryDate;
  final String mobile;
  final String nationalityAR;
  final String nationalityEN;
  final String passportNumber;
  final String passportExpiryDate;
  final String residencyExpiryDate;
  final String residencyNumber;
  final String residencyType;
  final String uuid;
  final String userType;
  final String homeAddressEmirateCode;
  final String homeAddressCityCode;
  final String homeAddressPOBox;
  final String idnNotVerified;
  final String spuuid;

  UAEPassUser({
    required this.idn,
    required this.email,
    required this.dob,
    required this.fullnameAR,
    required this.fullnameEN,
    required this.gender,
    required this.idCardExpiryDate,
    required this.mobile,
    required this.nationalityAR,
    required this.nationalityEN,
    required this.passportNumber,
    required this.passportExpiryDate,
    required this.residencyExpiryDate,
    required this.residencyNumber,
    required this.residencyType,
    required this.uuid,
    required this.userType,
    required this.homeAddressEmirateCode,
    required this.homeAddressCityCode,
    required this.homeAddressPOBox,
    required this.idnNotVerified,
    required this.spuuid,
  });

  factory UAEPassUser.fromJson(Map<String, dynamic> json) {
    // Handle IDN: null, 'undefined', or JS undefined string
    String idnValue = json['idn']?.toString() ?? '';
    if (idnValue.toLowerCase() == 'undefined' ||
        idnValue.toLowerCase() == 'null' ||
        idnValue.trim().isEmpty) {
      idnValue = '';
    }
    return UAEPassUser(
      idn: idnValue,
      email: json['email'] ?? '',
      dob: json['dob'] ?? '',
      fullnameAR: json['fullnameAR'] ?? '',
      fullnameEN: json['fullnameEN'] ?? '',
      gender: json['gender'] ?? '',
      idCardExpiryDate: json['idCardExpiryDate'] ?? '',
      mobile: json['mobile'] ?? '',
      nationalityAR: json['nationalityAR'] ?? '',
      nationalityEN: json['nationalityEN'] ?? '',
      passportNumber: json['passportNumber'] ?? '',
      passportExpiryDate: json['passportExpiryDate'] ?? '',
      residencyExpiryDate: json['residencyExpiryDate'] ?? '',
      residencyNumber: json['residencyNumber'] ?? '',
      residencyType: json['residencyType'] ?? '',
      uuid: json['uuid'] ?? '',
      userType: json['userType'] ?? '',
      homeAddressEmirateCode: json['homeAddressEmirateCode'] ?? '',
      homeAddressCityCode: json['homeAddressCityCode'] ?? '',
      homeAddressPOBox: json['homeAddressPOBox'] ?? '',
      idnNotVerified: json['idnNotVerified'] ?? '',
      spuuid: json['spuuid'] ?? '',
    );
  }

  Map<String, String> toMap() {
    return {
      "UAEPASSidn": idn,
      "UAEPASSemail": email,
      "UAEPASSdob": dob,
      "UAEPASSfullnameAR": fullnameAR,
      "UAEPASSfullnameEN": fullnameEN,
      "gender": gender,
      "UAEPASSeidExpiry": idCardExpiryDate,
      "UAEPASSmobile": mobile,
      "UAEPASSnationalityAR": nationalityAR,
      "UAEPASSnationalityEN": nationalityEN,
      "UAEPASSpassportNumber": passportNumber,
      "UAEPASSpassportExpiry": passportExpiryDate,
      "UAEPASSresidencyExpiryDate": residencyExpiryDate,
      "residencyNumber": residencyNumber,
      "residencyType": residencyType,
      "uuid": uuid,
      "userType": userType,
      "UAEPASShomeAddressEmirateCode": homeAddressEmirateCode,
      "UAEPASShomeAddressCityCode": homeAddressCityCode,
      "homeAddressPOBox": homeAddressPOBox,
      "UAEPASSidnNotVerified": idnNotVerified,
      "UAEPASSspuuid": spuuid,
    };
  }
}
