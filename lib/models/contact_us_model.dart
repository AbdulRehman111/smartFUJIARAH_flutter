class ContactUsLocation {
  final int id;
  final String titleEn;
  final String titleAr;
  final String phone;
  final String fax;
  final String poBox;
  final String email;
  final String addressEn;
  final String addressAr;
  final String workingHoursEn;
  final String workingHoursAr;
  final String mapUrl;
  final String latitude;
  final String longitude;

  const ContactUsLocation({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.phone,
    required this.fax,
    required this.poBox,
    required this.email,
    required this.addressEn,
    required this.addressAr,
    required this.workingHoursEn,
    required this.workingHoursAr,
    required this.mapUrl,
    required this.latitude,
    required this.longitude,
  });

  factory ContactUsLocation.fromJson(Map<String, dynamic> json) {
    return ContactUsLocation(
      id: json['id'] ?? 0,
      titleEn: json['title_en'] ?? '',
      titleAr: json['title_ar'] ?? '',
      phone: json['phone'] ?? '',
      fax: json['fax'] ?? '',
      poBox: json['poBox'] ?? '',
      email: json['email'] ?? '',
      addressEn: json['address_en'] ?? '',
      addressAr: json['address_ar'] ?? '',
      workingHoursEn: json['workingHours_en'] ?? '',
      workingHoursAr: json['workingHours_ar'] ?? '',
      mapUrl: json['mapUrl'] ?? '',
      latitude: json['latitude'] ?? '',
      longitude: json['longitude'] ?? '',
    );
  }

  String title(bool isArabic) => isArabic ? titleAr : titleEn;
  String address(bool isArabic) => isArabic ? addressAr : addressEn;
  String workingHours(bool isArabic) =>
      isArabic ? workingHoursAr : workingHoursEn;

  bool get hasPhone => phone.isNotEmpty;
  bool get hasFax => fax.isNotEmpty;
  bool get hasEmail => email.isNotEmpty;
  bool get hasAddress => (addressEn.isNotEmpty || addressAr.isNotEmpty);
  bool get hasWorkingHours =>
      (workingHoursEn.isNotEmpty || workingHoursAr.isNotEmpty);
  bool get hasMapUrl => mapUrl.isNotEmpty;
}

class ContactUsRequest {
  final String name;
  final String phoneNo;
  final String email;
  final String message;
  final String enquiryType;

  const ContactUsRequest({
    required this.name,
    required this.phoneNo,
    required this.email,
    required this.message,
    required this.enquiryType,
  });

  Map<String, dynamic> toJson() {
    return {
      "Name": name,
      "PhoneNo": phoneNo,
      "Email": email,
      "Message": message,
      "EnquiryType": enquiryType,
    };
  }
}

class ContactUsResponse {
  final bool success;
  final String message;
  final int code;

  const ContactUsResponse({
    required this.success,
    this.message = '',
    this.code = 0,
  });

  factory ContactUsResponse.fromJson(Map<String, dynamic> json) {
    return ContactUsResponse(
      success: json['Success'] == true,
      message: json['Message'] ?? '',
      code: json['code'] ?? 0,
    );
  }

  factory ContactUsResponse.failure(String error) {
    return ContactUsResponse(success: false, message: error);
  }
}
