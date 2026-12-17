import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:smartfujairah/core/constants/constant.dart';
import 'package:url_launcher/url_launcher.dart';

class AppUpdateInfo {
  final String currentVersion;
  final String latestVersion;
  final Uri storeUrl;

  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.storeUrl,
  });
}

class AppUpdateService {
  static const String _iosAppId = '1373129135';
  static const String _iosBundleId = 'gov.ae.fujmun.smartfujairah';
  static const Duration _timeout = Duration(seconds: 8);

  static Uri get _playStoreUrl => Uri.parse(
    'https://play.google.com/store/apps/details?id=$appPackageName',
  );

  static Uri get _appStoreUrl =>
      Uri.parse('https://apps.apple.com/ae/app/smartfujairah/id$_iosAppId');

  Future<AppUpdateInfo?> checkForUpdate() async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return null;

    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;
      final storeInfo = Platform.isIOS
          ? await _fetchIosStoreInfo()
          : await _fetchAndroidStoreInfo();

      if (storeInfo == null) return null;

      final latestVersion = storeInfo.$1;
      final storeUrl = storeInfo.$2;

      if (_isVersionGreater(latestVersion, currentVersion)) {
        return AppUpdateInfo(
          currentVersion: currentVersion,
          latestVersion: latestVersion,
          storeUrl: storeUrl,
        );
      }
    } catch (e) {
      debugPrint('App update check failed: $e');
    }

    return null;
  }

  Future<(String, Uri)?> _fetchIosStoreInfo() async {
    final uri = Uri.https('itunes.apple.com', '/lookup', {
      'bundleId': _iosBundleId,
      'country': 'ae',
    });

    final response = await http.get(uri).timeout(_timeout);
    if (response.statusCode != 200) return null;

    final body = jsonDecode(response.body);
    final results = body['results'];
    if (results is! List || results.isEmpty) return null;

    final item = results.first;
    if (item is! Map<String, dynamic>) return null;

    final version = item['version']?.toString().trim();
    final trackViewUrl = item['trackViewUrl']?.toString().trim();
    if (version == null || version.isEmpty) return null;

    return (version, Uri.tryParse(trackViewUrl ?? '') ?? _appStoreUrl);
  }

  Future<(String, Uri)?> _fetchAndroidStoreInfo() async {
    final uri = Uri.https('play.google.com', '/store/apps/details', {
      'id': appPackageName,
      'hl': 'en',
      'gl': 'AE',
    });

    final response = await http
        .get(
          uri,
          headers: const {
            'User-Agent': 'Mozilla/5.0 (Linux; Android 10) AppleWebKit/537.36 Chrome/120.0 Mobile Safari/537.36',
          },
        )
        .timeout(_timeout);

    if (response.statusCode != 200) return null;

    final version = _extractPlayStoreVersion(response.body);
    if (version == null || version.isEmpty) return null;

    return (version, _playStoreUrl);
  }

  String? _extractPlayStoreVersion(String html) {
    final softwareVersionMatch = RegExp(r'"softwareVersion"\s*:\s*"([^"]+)"')
        .firstMatch(html);
    final softwareVersion = softwareVersionMatch?.group(1);
    if (_looksLikeVersion(softwareVersion)) return softwareVersion;

    final appDetailsMatch = RegExp(r'\[\[\["([0-9]+(?:\.[0-9]+){1,3})"\]\]')
        .firstMatch(html);
    final appDetailsVersion = appDetailsMatch?.group(1);
    if (_looksLikeVersion(appDetailsVersion)) return appDetailsVersion;

    final ariaLabelMatch = RegExp(
      r'Current Version.*?([0-9]+(?:\.[0-9]+){1,3})',
      dotAll: true,
    ).firstMatch(html);
    final currentVersion = ariaLabelMatch?.group(1);
    if (_looksLikeVersion(currentVersion)) return currentVersion;

    return null;
  }

  bool _looksLikeVersion(String? value) {
    if (value == null) return false;
    return RegExp(r'^\d+(?:\.\d+){1,3}$').hasMatch(value.trim());
  }

  bool _isVersionGreater(String latest, String current) {
    final latestParts = _versionParts(latest);
    final currentParts = _versionParts(current);
    final maxLength = latestParts.length > currentParts.length
        ? latestParts.length
        : currentParts.length;

    for (var i = 0; i < maxLength; i++) {
      final latestPart = i < latestParts.length ? latestParts[i] : 0;
      final currentPart = i < currentParts.length ? currentParts[i] : 0;

      if (latestPart > currentPart) return true;
      if (latestPart < currentPart) return false;
    }

    return false;
  }

  List<int> _versionParts(String version) {
    final clean = version.split('+').first.split('-').first;
    return clean
        .split('.')
        .map((part) => int.tryParse(part.replaceAll(RegExp(r'\D'), '')) ?? 0)
        .toList();
  }

  Future<void> openStore(Uri storeUrl) async {
    final nativeStoreUrl = Platform.isAndroid
        ? Uri.parse('market://details?id=$appPackageName')
        : Uri.parse('itms-apps://itunes.apple.com/app/id$_iosAppId');

    if (await launchUrl(nativeStoreUrl, mode: LaunchMode.externalApplication)) {
      return;
    }

    final opened = await launchUrl(
      storeUrl,
      mode: LaunchMode.externalApplication,
    );
    if (!opened) {
      throw Exception('Could not launch $storeUrl');
    }
  }
}
