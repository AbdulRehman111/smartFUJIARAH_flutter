class ProfileDetails {
  final String idn;
  final String arabicName;
  final String englishName;
  final String mobileNo;
  final String homePhone;
  final String faxNo;
  final String email;
  final String title;
  final String language;
  final String dateOfBirth;
  final String idnExpiry;
  final bool disclaimerCheck;
  final String approved;
  final String passportNo;
  final String passportExpiryDate;
  final String familyBook;
  final String familyMembers;
  final String familyNo;
  final String edbaraNo;
  final String cityNo;
  final String gender;
  final String employer;
  final int nationalityCountryId;
  final int emirateStateId;
  final int emirateCityId;
  final int locationId;
  final String occupation;

  ProfileDetails({
    required this.idn,
    required this.arabicName,
    required this.englishName,
    required this.mobileNo,
    required this.homePhone,
    required this.faxNo,
    required this.email,
    required this.title,
    required this.language,
    required this.dateOfBirth,
    required this.idnExpiry,
    required this.disclaimerCheck,
    required this.approved,
    required this.passportNo,
    required this.passportExpiryDate,
    required this.familyBook,
    required this.familyMembers,
    required this.familyNo,
    required this.edbaraNo,
    required this.cityNo,
    required this.gender,
    required this.employer,
    required this.nationalityCountryId,
    required this.emirateStateId,
    required this.emirateCityId,
    required this.locationId,
    required this.occupation,
  });

  factory ProfileDetails.fromJson(Map<String, dynamic> json) {
    String str(dynamic v) =>
        (v == null) ? '' : v.toString().replaceAll('\t', '').trim();

    int parseInt(dynamic v) {
      if (v is int) return v;
      if (v is String) return int.tryParse(v) ?? 0;
      return 0;
    }

    return ProfileDetails(
      idn: str(json['IDN']),
      arabicName: str(json['ArabicName']),
      englishName: str(json['EnglishName']),
      mobileNo: str(json['MobileNo']),
      homePhone: str(json['HomePhone']),
      faxNo: str(json['FaxNo']),
      email: str(json['Email']),
      title: str(json['Title']),
      language: str(json['Language']),
      dateOfBirth: str(json['DateOfBirth']),
      idnExpiry: str(json['IDNExpiry']),
      disclaimerCheck: json['DisclaimerCheck'] == true,
      approved: str(json['Approved']),
      passportNo: str(json['PassportNo']),
      passportExpiryDate: str(json['PassportExpiryDate']),
      familyBook: str(json['FamilyBook']),
      familyMembers: str(json['FamilyMembers']),
      familyNo: str(json['FamilyNo']),
      edbaraNo: str(json['EdbaraNo']),
      cityNo: str(json['CityNO']),
      gender: str(json['Gender']),
      employer: str(json['Employer']),
      nationalityCountryId: parseInt(json['NationalityCountryID']),
      emirateStateId: parseInt(json['EmirateStateID']),
      emirateCityId: parseInt(json['EmirateCityID']),
      locationId: parseInt(json['LocationID']),
      occupation: str(json['Occupation']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'IDN': idn,
      'ArabicName': arabicName,
      'EnglishName': englishName,
      'MobileNo': mobileNo,
      'HomePhone': homePhone,
      'FaxNo': faxNo,
      'Email': email,
      'Title': title,
      'Language': language,
      'DateOfBirth': dateOfBirth,
      'IDNExpiry': idnExpiry,
      'DisclaimerCheck': disclaimerCheck,
      'Approved': approved,
      'PassportNo': passportNo,
      'PassportExpiryDate': passportExpiryDate,
      'FamilyBook': familyBook,
      'FamilyMembers': familyMembers,
      'FamilyNo': familyNo,
      'EdbaraNo': edbaraNo,
      'CityNO': cityNo,
      'Gender': gender,
      'Employer': employer,
      'NationalityCountryID': nationalityCountryId,
      'EmirateStateID': emirateStateId,
      'EmirateCityID': emirateCityId,
      'LocationID': locationId,
      'Occupation': occupation,
    };
  }

  String get genderString => gender.toUpperCase() == 'M' ? 'Male' : 'Female';
  String get genderStringAr => gender.toUpperCase() == 'M' ? 'ذكر' : 'أنثى';
}
