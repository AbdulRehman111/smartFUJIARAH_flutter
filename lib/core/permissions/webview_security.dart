import 'dart:convert';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';

abstract final class WebViewSecurity {
  static const String _remoteConfigKey = 'webview_allowed_hosts';

  static const Set<String> _fallbackHosts = {
    'portal.fujmun.gov.ae',
    'dev.fujmun.gov.ae',
    'api.fujmun.gov.ae',
    'id.uaepass.ae',
    'stg-id.uaepass.ae',
    'ejaar.fujmun.gov.ae',
    "msurvey.government.ae",
    "content.fujmun.gov.ae",
    "www.google.com",
    "rukhsati.fujmun.gov.ae",
  };

  static Set<String> _allowedHosts = {..._fallbackHosts};

  static Set<String> get allowedHosts => Set.unmodifiable(_allowedHosts);

  static Future<void> loadAllowedHosts() async {
    try {
      final remoteConfig = FirebaseRemoteConfig.instance;

      await remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: kDebugMode
              ? Duration.zero
              : const Duration(minutes: 30),
        ),
      );

      await remoteConfig.fetchAndActivate();

      final jsonString = remoteConfig.getString(_remoteConfigKey);

      debugPrint('[WEBVIEW SECURITY] Raw config: $jsonString');

      final decoded = jsonDecode(jsonString);

      if (decoded is! List) {
        throw const FormatException('Allowed hosts must be a JSON array.');
      }

      final hosts = <String>{};

      for (final item in decoded) {
        if (item is! String) continue;

        final host = item.trim().toLowerCase();

        // Accept hostnames only, never URLs, paths or ports.
        if (host.isEmpty ||
            host.contains('/') ||
            host.contains(':') ||
            host.contains('@') ||
            host.contains('*') ||
            host.contains(' ')) {
          continue;
        }

        final uri = Uri.tryParse('https://$host');

        if (uri != null &&
            uri.host == host &&
            uri.hasAuthority &&
            uri.userInfo.isEmpty) {
          hosts.add(host);
        }
      }

      if (hosts.isEmpty) {
        debugPrint(
          '[WEBVIEW SECURITY] No valid hosts. '
          'Keeping previous configuration.',
        );
        return;
      }

      _allowedHosts = hosts;
      debugPrint('[WEBVIEW SECURITY] Active hosts: $_allowedHosts');
      debugPrint('[WEBVIEW SECURITY] Loaded ${hosts.length} allowed hosts.');
    } catch (e, stackTrace) {
      debugPrint('[WEBVIEW SECURITY] Error: $e');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  static bool isAllowedWebUrl(String? url) {
    if (url == null || url.trim().isEmpty) return false;

    final uri = Uri.tryParse(url.trim());

    if (uri == null) return false;

    if (uri.scheme == 'about' && uri.path == 'blank') {
      return true;
    }

    if (uri.scheme.toLowerCase() != 'https') return false;

    if (uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        (uri.hasPort && uri.port != 443)) {
      return false;
    }

    return _allowedHosts.contains(uri.host.toLowerCase());
  }

  static NavigationDecision secureNavigationDecision(String url) {
    final allowed = isAllowedWebUrl(url);

    if (!allowed && kDebugMode) {
      final uri = Uri.tryParse(url);

      debugPrint(
        '[WEBVIEW SECURITY] Blocked: '
        '${uri?.scheme}://${uri?.host}${uri?.path}',
      );
    }

    return allowed ? NavigationDecision.navigate : NavigationDecision.prevent;
  }
}
