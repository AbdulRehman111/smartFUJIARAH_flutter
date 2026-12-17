import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

import 'dart:io' show Platform;

Future<String> getDeviceID() async {
  final prefs = await SharedPreferences.getInstance();
  final deviceInfo = DeviceInfoPlugin();

  // --------------------------- WEB ---------------------------
  if (kIsWeb) {
    String? webId = prefs.getString("web_device_id");
    if (webId != null) return webId;

    // Create and save browser unique ID
    webId = "WEB-${Random().nextInt(999999999)}";
    await prefs.setString("web_device_id", webId);
    return webId;
  }

  // ------------------------ ANDROID --------------------------
  if (Platform.isAndroid) {
    AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
    return androidInfo.id ?? "ANDROID-UNKNOWN";
  }

  // --------------------------- iOS ---------------------------
  if (Platform.isIOS) {
    IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
    return iosInfo.identifierForVendor ?? "IOS-UNKNOWN";
  }

  // --------------------- OTHER PLATFORMS ---------------------
  return "UNKNOWN-DEVICE";
}

Future<String> getAppDeviceId() async {
  final prefs = await SharedPreferences.getInstance();

  String? id = prefs.getString('app_device_id');
  if (id != null) return id;

  id = const Uuid().v4(); // stable UUID
  await prefs.setString('app_device_id', id);

  return id;
}

class DeviceIdService {
  DeviceIdService._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _deviceIdKey = 'app_device_id';

  static Future<String>? _cachedDeviceId;

  static Future<String> getAppDeviceId() {
    return _cachedDeviceId ??= _loadOrCreateDeviceId();
  }

  static Future<String> _loadOrCreateDeviceId() async {
    // 1. Check secure storage first.
    String? id = await _storage.read(key: _deviceIdKey);

    if (id != null && id.isNotEmpty) {
      return id;
    }

    // 2. Migrate existing ID from SharedPreferences.
    final prefs = await SharedPreferences.getInstance();

    id = prefs.getString(_deviceIdKey);

    if (id != null && id.isNotEmpty) {
      await _storage.write(key: _deviceIdKey, value: id);

      await prefs.remove(_deviceIdKey);

      return id;
    }

    // 3. Generate a new UUID only if none exists.
    id = const Uuid().v4();

    await _storage.write(key: _deviceIdKey, value: id);

    return id;
  }
}
