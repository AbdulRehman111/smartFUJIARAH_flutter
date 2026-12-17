import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:html/parser.dart';
import 'package:intl/intl.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:open_filex/open_filex.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import 'package:url_launcher/url_launcher.dart';

String toSafeString(dynamic value) => value?.toString() ?? '';

/// Greetings
String getWishes() {
  final hour = DateTime.now().hour;
  if (hour >= 0 && hour < 12) return 'Good Morning';
  if (hour >= 12 && hour < 16) return 'Good Afternoon';
  return 'Good Evening';
}

/// Launchers
Future<void> commonLaunchUrl(
  String address, {
  LaunchMode launchMode = LaunchMode.inAppWebView,
}) async {
  final launched = await launchUrl(Uri.parse(address), mode: launchMode)
      .catchError((_) {
        toast('Invalid URL: $address');
        return false;
      });
  if (!launched) toast('Invalid URL: $address');
}

void launchCall(String? url) {
  if (url.validate().isEmpty) return;
  final telUrl = isIOS ? 'tel://$url' : 'tel:$url';
  commonLaunchUrl(telUrl, launchMode: LaunchMode.externalApplication);
}

void launchMap(String? url) {
  if (url.validate().isEmpty) return;
  commonLaunchUrl(
    AppConfig.googleMapPrefix + url!,
    launchMode: LaunchMode.externalApplication,
  );
}

void launchMail(String url) {
  if (url.validate().isEmpty) return;
  commonLaunchUrl('$MAIL_TO$url', launchMode: LaunchMode.externalApplication);
}

bool isValidPhone(String phone) {
  if (phone.length > 10 || phone.length < 10) return false;
  if (!phone.startsWith("05")) return false;
  return true;
}

String formatDateTime(String date) {
  try {
    final parsedDate = DateTime.parse(date);
    return DateFormat('dd MMM yyyy • hh:mm a').format(parsedDate);
  } catch (e) {
    return date;
  }
}

String formatDate(String date) {
  final parsed = DateTime.parse(date);
  return "${parsed.day}-${parsed.month}-${parsed.year}";
}

/// HTML Parsing
String parseHtmlString(String? htmlString) {
  return parse(parse(htmlString).body!.text).documentElement!.text;
}

String normalizeEncrypted(String value) {
  // Remove ONLY wrapping quotes if present
  if (value.startsWith('"') && value.endsWith('"')) {
    return value.substring(1, value.length - 1);
  }
  return value;
}

String getShareText(bool isRTL, double lat, double lng) {
  final url = "https://www.google.com/maps/search/?api=1&query=$lat,$lng";

  return isRTL
      ? "تحقق من موقع هذه القطعة: $url"
      : "Check this plot location: $url";
}

Future<void> openFile(String url) async {
  try {
    // 1. Request permission (Android only needed for older versions)
    if (Platform.isAndroid) {
      await Permission.storage.request();
    }

    final dio = Dio();

    // 2. Get download directory
    final dir = await getApplicationDocumentsDirectory();

    final fileName = url.split('/').last;
    final filePath = "${dir.path}/$fileName";

    // 3. Download file
    await dio.download(
      url,
      filePath,
      onReceiveProgress: (received, total) {
        if (total != -1) {
          debugPrint(
            "Downloading: ${(received / total * 100).toStringAsFixed(0)}%",
          );
        }
      },
    );

    // 4. Open file locally
    await OpenFilex.open(filePath);
  } catch (e) {
    debugPrint("File open error: $e");
  }
}

bool isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

String getDirectionsUrl({
  required double latitude,
  required double longitude,
  String baseUrl = "https://www.google.com/maps/dir/",
}) {
  return "$baseUrl?api=1&destination=$latitude,$longitude";
}

String getCurrentRouteName(BuildContext context) {
  try {
    final router = GoRouter.of(context);
    final routeMatch = router.routerDelegate.currentConfiguration;

    if (routeMatch.matches.isNotEmpty) {
      // Walk from last to first match looking for a non-root path
      for (int i = routeMatch.matches.length - 1; i >= 0; i--) {
        final path = routeMatch.matches[i].matchedLocation;
        if (path.isNotEmpty && path != '/') {
          final parts = path.split('/').where((p) => p.isNotEmpty).toList();
          if (parts.isNotEmpty) {
            return parts.last
                .replaceAll('-', ' ')
                .replaceAll('_', ' ')
                .split(' ')
                .map(
                  (w) => w.isEmpty ? '' : w[0].toUpperCase() + w.substring(1),
                )
                .join(' ');
          }
        }
      }
    }

    // Fallback: parse the full URI
    final uri = router.routerDelegate.currentConfiguration.uri.toString();
    if (uri.isNotEmpty && uri != '/') {
      final parts = uri.split('/').where((p) => p.isNotEmpty).toList();
      if (parts.isNotEmpty) {
        return parts.last
            .replaceAll('-', ' ')
            .replaceAll('_', ' ')
            .split(' ')
            .map((w) => w.isEmpty ? '' : w[0].toUpperCase() + w.substring(1))
            .join(' ');
      }
    }
  } catch (e) {
    debugPrint('⚠️ getCurrentRouteName error: $e');
  }

  // Last resort: RouteTracker
  final name = RouteTracker.currentScreenName;
  if (name.contains('PageRoute') || name.contains('<') || name.contains('_')) {
    final m = RegExp(r'(\w+)PageRoute').firstMatch(name);
    if (m != null) return m.group(1) ?? 'Current Screen';
    return 'Current Screen';
  }
  return name.isEmpty ? 'Unknown' : name;
}

String getDirectionsUrlWithTravelMode({
  required double destLat,
  required double destLng,
  double? originLat,
  double? originLng,
  String travelMode = "driving", // driving, walking, bicycling, transit
}) {
  final buffer = StringBuffer(
    "https://www.google.com/maps/dir/?api=1&destination=$destLat,$destLng",
  );

  if (originLat != null && originLng != null) {
    buffer.write("&origin=$originLat,$originLng");
  }

  buffer.write("&travelmode=$travelMode");

  return buffer.toString();
}

Future<void> openDirection(double latitude, double longitude) async {
  final googleMapUrl =
      "https://www.google.com/maps/dir/?api=1"
      "&destination=$latitude,$longitude";

  final uri = Uri.parse(googleMapUrl);

  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } else {
    throw "Could not open Google Maps";
  }
}

Future<Uint8List?> compressImage(String path) async {
  final result = await FlutterImageCompress.compressWithFile(
    path,
    minWidth: 1024,
    minHeight: 1024,
    quality: 50,
    format: CompressFormat.jpeg,
  );

  if (result != null) {
    debugPrint(
      "📷 Compressed image: ${(result.length / 1024).toStringAsFixed(1)} KB",
    );
  }

  return result;
}

/// Input Decoration
InputDecoration inputDecoration(
  BuildContext context, {
  Widget? prefixIcon,
  String? labelText,
  double? borderRadius,
}) {
  return InputDecoration(
    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    labelText: labelText,
    labelStyle: secondaryTextStyle(),
    prefixIcon: prefixIcon,
    alignLabelWithHint: true,
    enabledBorder: OutlineInputBorder(
      borderRadius: radius(borderRadius ?? defaultRadius),
      borderSide: const BorderSide(color: Colors.transparent, width: 0.0),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: radius(borderRadius ?? defaultRadius),
      borderSide: BorderSide(color: primaryColor, width: 0.0),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: radius(borderRadius ?? defaultRadius),
      borderSide: const BorderSide(color: Colors.red, width: 1.0),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: radius(borderRadius ?? defaultRadius),
      borderSide: const BorderSide(color: Colors.red, width: 0.0),
    ),
    filled: true,
    fillColor: context.cardColor,
    errorMaxLines: 2,
    errorStyle: primaryTextStyle(color: Colors.red, size: 12),
  );
}
