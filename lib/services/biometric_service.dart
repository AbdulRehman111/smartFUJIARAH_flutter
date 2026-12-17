import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:local_auth/local_auth.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/network/urls.dart';
import 'package:smartfujairah/network/api_client.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';

import 'package:smartfujairah/core/utils/common.dart';

import 'package:smartfujairah/core/utils/get_device_id.dart';
import 'package:xml/xml.dart' as xml;

class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();

  /// Returns true if biometric authentication succeeds
  /// Returns false if not supported / failed
  Future<bool> authenticate() async {
    try {
      // 🔹 Check device support
      final bool isSupported = await _auth.isDeviceSupported();
      final bool canCheck = await _auth.canCheckBiometrics;

      if (!isSupported || !canCheck) {
        return false;
      }

      // 🔹 Get available biometrics
      final availableBiometrics = await _auth.getAvailableBiometrics();
      if (availableBiometrics.isEmpty) {
        return false;
      }

      // 🔹 Authenticate
      final bool authenticated = await _auth.authenticate(
        localizedReason: 'Authenticate to access Fujairah Municipality',
        biometricOnly: true,
        // stickyAuth: true,
        // useErrorDialogs: true,
      );

      return authenticated;
    } catch (e) {
      debugPrint('❌ Biometric error: $e');
      return false;
    }
  }

  static Future<bool> authenticateUAE(String uuid, String idn) async {
    try {
      if (uuid.isEmpty || idn.isEmpty) {
        debugPrint("❌ UUID or IDN missing from UAE PASS response");
        return false;
      }

      // 1️⃣ Call CheckFedID API (Dio-based)
      final response = await ApiClient.request(
        url: Urls.checkFedID,
        method: "GET",
        query: {"uuid": uuid, "idn": idn},
      );

      if (response.statusCode != 200) {
        debugPrint("❌ CheckFedID failed: ${response.statusCode}");
        return false;
      }

      // 2️⃣ Handle XML / string response safely
      final raw = response.data.toString();

      final String jsonString;

      if (raw.trimLeft().startsWith("<")) {
        final document = xml.XmlDocument.parse(raw);
        final stringNode = document.findAllElements('string').first;
        jsonString = stringNode.text.trim();
      } else {
        jsonString = raw.trim();
      }

      final decoded = jsonDecode(jsonString);

      Map<String, dynamic>? fedData;

      if (decoded is Map<String, dynamic>) {
        fedData = decoded;
      } else if (decoded is List && decoded.isNotEmpty) {
        fedData = decoded.firstWhere(
          (e) => e is Map<String, dynamic>,
          orElse: () => null,
        );
      }

      if (fedData == null || (fedData['Id'] == null || fedData['Id'] <= 0)) {
        debugPrint("❌ Invalid CheckFedID response: $fedData");
        return false;
      }

      // 3️⃣ User ID + encryption
      final String customerId = fedData['Id'].toString();

      final encryptedId = await Apis.encryptCustomerId(customerId);

      // 4️⃣ Device ID
      final String deviceID = await getAppDeviceId();

      // 5️⃣ Update login status
      final bool loginUpdated = await Apis.updateLoginStatusApi(
        customerID: encryptedId.toString(),
        deviceID: deviceID,
        loginStatus: true,
      );

      if (!loginUpdated) {
        debugPrint("❌ Failed to update login status");
        return false;
      }

      // 6️⃣ Create user model
      final user = User(
        id: customerId,
        username: toSafeString(fedData['LoginName']),
        password: '2121',
        fullNameEn: toSafeString(fedData['FullNameEn']),
        fullNameAr: toSafeString(fedData['FullNameAr']),
        mobile: toSafeString(fedData['Mobile']),
        picture: toSafeString(fedData['Picture'] ?? ''),
        isCustomer: true,
        customerType: 'Customer',
        loginType: '2',
        nationalityId: toSafeString(fedData['NationalityId'] ?? ''),
        familyBookNo: toSafeString(fedData['FamilyBookNo'] ?? ''),
        cityNo: toSafeString(fedData['CityNo'] ?? ''),
        familyNo: toSafeString(fedData['FamilyNo'] ?? ''),
        familyNameEn: toSafeString(fedData['LastNameEn'] ?? ''),
        familyNameAr: toSafeString(fedData['LastNameAr'] ?? ''),
        idn: idn,
        uuid: uuid,
        email: toSafeString(fedData['Email']),
        customerTypeInt: '1',
        encryptedUserID: encryptedId.toString(),
        bioAccess: '',
      );

      await UserPreferences.saveUser(user);

      return true; // ✅ SUCCESS
    } catch (e, stack) {
      debugPrint("❌ User info fetch error: $e");
      debugPrint(stack.toString());
      return false;
    }
  }
}
