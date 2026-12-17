import 'dart:convert';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:smartfujairah/models/contact_us_model.dart';

class ContactUsService {
  static Future<List<ContactUsLocation>> fetchLocations() async {
    try {
      final remoteConfig = FirebaseRemoteConfig.instance;

      await remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: const Duration(hours: 1),
        ),
      );

      await remoteConfig.fetchAndActivate();

      final jsonString = remoteConfig.getString('contact_us_remote_config');

      debugPrint(
        '📍 [ContactUs] Remote Config raw length: ${jsonString.length}',
      );

      if (jsonString.isEmpty) {
        debugPrint('⚠️ [ContactUs] Remote Config is empty');
        return [];
      }

      final Map<String, dynamic> parsed = jsonDecode(jsonString);
      final List locations = parsed['locations'] ?? [];

      debugPrint('✅ [ContactUs] ${locations.length} locations loaded');

      return locations
          .map((e) => ContactUsLocation.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e, stackTrace) {
      debugPrint('❌ [ContactUs] Error: $e');
      debugPrint('   Stack: $stackTrace');
      return [];
    }
  }
}
