import 'dart:convert';

import 'package:smartfujairah/core/config/app_config.dart';

import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/core/store/application_config.dart';

class User {
  final String id;
  final String username;
  final String password;
  final String fullNameEn;
  final String fullNameAr;
  final String mobile;
  final String picture;
  final bool isCustomer;
  final String customerType;
  final String loginType;
  final String nationalityId;
  final String familyBookNo;
  final String cityNo;
  final String familyNo;
  final String familyNameEn;
  final String familyNameAr;
  final String idn;
  final String uuid;
  final String email;
  final String customerTypeInt;
  final String encryptedUserID;
  final String bioAccess;
  final String? lastPasswordUpdateDate;

  User({
    required this.id,
    required this.username,
    required this.password,
    required this.fullNameEn,
    required this.fullNameAr,
    required this.mobile,
    required this.picture,
    required this.isCustomer,
    required this.customerType,
    required this.loginType,
    required this.nationalityId,
    required this.familyBookNo,
    required this.cityNo,
    required this.familyNo,
    required this.familyNameEn,
    required this.familyNameAr,
    required this.idn,
    required this.uuid,
    required this.email,
    required this.customerTypeInt,
    required this.encryptedUserID,
    required this.bioAccess,
    this.lastPasswordUpdateDate,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'password': '',
    'fullNameEn': fullNameEn,
    'fullNameAr': fullNameAr,
    'mobile': mobile,
    'picture': picture,
    'isCustomer': isCustomer,
    'customerType': customerType,
    'loginType': loginType,
    'nationalityId': nationalityId,
    'familyBookNo': familyBookNo,
    'cityNo': cityNo,
    'familyNo': familyNo,
    'familyNameEn': familyNameEn,
    'familyNameAr': familyNameAr,
    'idn': idn,
    'uuid': uuid,
    'email': email,
    'customerTypeInt': customerTypeInt,
    'encryptedUserID': encryptedUserID,
    'bioAccess': bioAccess,
    'lastPasswordUpdateDate': lastPasswordUpdateDate,
  };

  static Future<User> fromJson(Map<String, dynamic> json) async {
    String encryptedId = '';

    final rawEncryptedId = json['encryptedUserID'];

    if (rawEncryptedId is String) {
      encryptedId = rawEncryptedId;

      // Handle a JSON-encoded string, e.g. "\"vKzh0wM+rXk=\""
      if (encryptedId.startsWith('"') && encryptedId.endsWith('"')) {
        try {
          final decoded = jsonDecode(encryptedId);

          if (decoded is String) {
            encryptedId = decoded;
          }
        } catch (_) {
          // Preserve original value if it is not valid JSON.
        }
      }
    } else if (rawEncryptedId != null) {
      encryptedId = rawEncryptedId.toString();
    }
    if (encryptedId.isEmpty && json['id'] != null) {
      encryptedId = await Apis.encryptCustomerId(json['id']!.toString()) ?? '';
    }

    final storedBioAccess = json['bioAccess']?.toString() ?? '';
    final String bioAccess = storedBioAccess.isNotEmpty
        ? storedBioAccess
        : ApplicationConfig.getBioEncryptString(
            json['id']?.toString() ?? '',
            AppConfig.encKey,
          );

    return User(
      id: json['id']?.toString() ?? '',
      username: json['username'] ?? '',
      password: json['password'] ?? '',
      fullNameEn: json['fullNameEn'] ?? '',
      fullNameAr: json['fullNameAr'] ?? '',
      mobile: json['mobile'] ?? '',
      picture: json['picture'] ?? '',
      isCustomer:
          json['isCustomer'] == true ||
          json['isCustomer'] == 'true' ||
          json['isCustomer'] == 1,
      customerType: json['customerType'] ?? '',
      loginType: json['loginType']?.toString() ?? '0',
      nationalityId: json['nationalityId'] ?? '',
      familyBookNo: json['familyBookNo'] ?? '',
      cityNo: json['cityNo'] ?? '',
      familyNo: json['familyNo'] ?? '',
      familyNameEn: json['familyNameEn'] ?? '',
      familyNameAr: json['familyNameAr'] ?? '',
      idn: json['idn'] ?? '',
      uuid: json['uuid'] ?? '',
      email: json['email'] ?? '',
      customerTypeInt: json['customerTypeInt'] ?? '',
      encryptedUserID: encryptedId,
      bioAccess: bioAccess,
      lastPasswordUpdateDate:
          json['lastPasswordUpdateDate']?.toString() ??
          json['LastPasswordUpdateDate']?.toString(),
    );
  }

  @override
  String toString() => 'User(loginType: $loginType)';
}
