import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/network/apis_services.dart';

import 'package:smartfujairah/core/utils/common.dart';

class AuthenticationRepository {
  static Future<bool> createCustomerFromUaePass(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();

    final response = await Apis.insertCustomer(
      idn: prefs.getString("UAEPASSidn") ?? '',
      uuid: prefs.getString("uuid") ?? '',
      nameEn: prefs.getString("UAEPASSfullnameEN") ?? '',
      nameAr: prefs.getString("UAEPASSfullnameAR") ?? '',
      email: prefs.getString("UAEPASSemail") ?? '',
      mobile: prefs.getString("UAEPASSmobile") ?? '',
      dob: prefs.getString("UAEPASSdob") ?? '',
      nationalityEN: prefs.getString("UAEPASSnationalityEN") ?? '',
      eidExpiry: prefs.getString("UAEPASSeidExpiry") ?? '',
      gender: prefs.getString("gender") ?? '',
      passExpiry: prefs.getString("UAEPASSpassportExpiry") ?? '',
      passNo: prefs.getString("UAEPASSpassportNumber") ?? '',
    );

    if (response == null || (response['Id'] ?? -1) <= -1) {
      return false;
    }

    await saveLoginData(prefs, response);
    return true;
  }

  static Future<User> saveLoginData(
    SharedPreferences prefs,
    Map<String, dynamic> data,
  ) async {
    final encryptedId = await Apis.encryptCustomerId(
      toSafeString(toSafeString(data['Id'])),
    );

    final user = User(
      id: toSafeString(data['Id']),
      username: toSafeString(data['LoginName']),
      password: '2121',
      fullNameEn: toSafeString(data['FullNameEn']),
      fullNameAr: toSafeString(data['FullNameAr']),
      mobile: toSafeString(data['Mobile']),
      picture: toSafeString(data['Picture']),
      isCustomer: true,
      customerType: 'Customer',
      loginType: '1', // UAE PASS
      nationalityId: toSafeString(data['NationalityId']),
      familyBookNo: toSafeString(data['FamilyBookNo']),
      cityNo: toSafeString(data['CityNo']),
      familyNo: toSafeString(data['FamilyNo']),
      familyNameEn: toSafeString(data['LastNameEn']),
      familyNameAr: toSafeString(data['LastNameAr']),
      idn: toSafeString(data['Idn']),
      uuid: toSafeString(data['UUID']),
      email: toSafeString(data['Email']),
      customerTypeInt: '1',
      encryptedUserID: encryptedId ?? '',
      bioAccess: '',
    );

    return user;
  }
}
