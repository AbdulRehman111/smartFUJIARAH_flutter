import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:shake/shake.dart';
import 'package:image/image.dart' as img;
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/helper/go_router_tracker.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/models/shake_report_model.dart';
import 'package:smartfujairah/models/device_info_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/services/analytics_service.dart';

class _UserInfo {
  final bool isLoggedIn;
  final String userId;
  final String username;
  final String fullName;
  final String contactNumber;
  final String email;

  const _UserInfo({
    required this.isLoggedIn,
    required this.userId,
    required this.username,
    required this.fullName,
    required this.contactNumber,
    required this.email,
  });
}

class GlobalShakeHandler {
  static late ShakeDetector _shakeDetector;
  static final GlobalKey _screenshotKey = GlobalKey();
  static DeviceInfoData? _cachedStaticDeviceInfo;
  static bool _isDialogOpen = false;

  static const Color _govAccent = Color(0xFFC19A3E);
  static const Color _govAccentLight = Color(0xFFF5ECD7);
  static const Color _govBg = Color(0xFFF7F9FC);
  static const Color _govCardBg = Color(0xFFFFFFFF);
  static const Color _govBorder = Color(0xFFD5DDE5);
  static const Color _govDivider = Color(0xFFE8EDF2);
  static const Color _govText = Color(0xFF1B2A3D);
  static const Color _govTextMuted = Color(0xFF5A6E82);
  static const Color _govSuccess = Color(0xFF1B7A4A);
  static const Color _govError = Color(0xFFB91C1C);

  static Widget wrapWithScreenshot(Widget child) =>
      RepaintBoundary(key: _screenshotKey, child: child);

  static bool _isArabic(BuildContext ctx) =>
      Localizations.localeOf(ctx).languageCode == 'ar';

  static String _lang(BuildContext ctx) {
    try {
      return ProviderScope.containerOf(
        ctx,
        listen: false,
      ).read(languageProvider).languageCode;
    } catch (_) {
      return Localizations.localeOf(ctx).languageCode;
    }
  }

  static String _t(BuildContext ctx, String key) =>
      Translations.get(key, _lang(ctx));

  static String _tr(String lang, String key) => Translations.get(key, lang);

  static bool _isValidEmail(String email) {
    final regex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return regex.hasMatch(email.trim());
  }

  static bool _isValidPhone(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    final regex = RegExp(r'^\+?[0-9]{7,15}$');
    return regex.hasMatch(cleaned);
  }

  static Future<DeviceInfoData> _getDeviceInfo(BuildContext context) async {
    final mediaQuery = MediaQuery.of(context);
    final screenRes =
        '${mediaQuery.size.width.toInt()}x${mediaQuery.size.height.toInt()} @${mediaQuery.devicePixelRatio.toStringAsFixed(1)}x';
    final locale = Localizations.localeOf(context).toString();

    if (_cachedStaticDeviceInfo != null) {
      return _cachedStaticDeviceInfo!.copyWith(
        screenResolution: screenRes,
        locale: locale,
      );
    }

    final deviceInfoPlugin = DeviceInfoPlugin();
    final packageInfo = await PackageInfo.fromPlatform();

    String platform = '';
    String osVersion = '';
    String deviceModel = '';
    String deviceBrand = '';
    String deviceId = '';
    bool isPhysicalDevice = true;

    if (Platform.isAndroid) {
      final info = await deviceInfoPlugin.androidInfo;
      platform = 'Android';
      osVersion =
          'Android ${info.version.release} (SDK ${info.version.sdkInt})';
      deviceModel = info.model;
      deviceBrand = info.brand;
      deviceId = info.id;
      isPhysicalDevice = info.isPhysicalDevice;
    } else if (Platform.isIOS) {
      final info = await deviceInfoPlugin.iosInfo;
      platform = 'iOS';
      osVersion = '${info.systemName} ${info.systemVersion}';
      deviceModel = info.utsname.machine;
      deviceBrand = 'Apple';
      deviceId = info.identifierForVendor ?? '';
      isPhysicalDevice = info.isPhysicalDevice;
    }

    _cachedStaticDeviceInfo = DeviceInfoData(
      platform: platform,
      osVersion: osVersion,
      deviceModel: deviceModel,
      deviceBrand: deviceBrand,
      deviceId: deviceId,
      appVersion: packageInfo.version,
      buildNumber: packageInfo.buildNumber,
      appPackage: packageInfo.packageName,
      screenResolution: screenRes,
      locale: locale,
      isPhysicalDevice: isPhysicalDevice,
    );

    return _cachedStaticDeviceInfo!;
  }

  static Uint8List? _compressScreenshot(Uint8List pngBytes) {
    try {
      final decoded = img.decodeImage(pngBytes);
      if (decoded == null) return pngBytes;
      final resized = img.copyResize(decoded, width: 600);
      final jpegBytes = img.encodeJpg(resized, quality: 60);
      debugPrint(
        '📸 Screenshot compressed: ${pngBytes.length ~/ 1024} KB → ${jpegBytes.length ~/ 1024} KB',
      );
      return Uint8List.fromList(jpegBytes);
    } catch (e) {
      debugPrint('⚠️ Screenshot compression failed: $e');
      return pngBytes;
    }
  }

  static String _generateReportNumber() {
    final now = DateTime.now();
    return 'SR-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
  }

  static Widget _officialHeader({
    required String title,
    required String titleAr,
    required String subtitle,
    required String reportNo,
    required bool isAr,
    required String lang,
    VoidCallback? onClose,
  }) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [kGradStart, kGradEnd],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: _govAccent, width: 1.5),
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                      child: ClipOval(
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Image.asset(
                            'assets/icons/fujmun.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.3,
                            ),
                          ),
                          if (titleAr.isNotEmpty && !isAr)
                            Text(
                              titleAr,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.6),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.65),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onClose != null)
                      GestureDetector(
                        onTap: onClose,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            color: Colors.white.withValues(alpha: 0.7),
                            size: 18,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.tag_rounded,
                        size: 12,
                        color: _govAccent.withValues(alpha: 0.9),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${_tr(lang, 'shake.reportNo')}: $reportNo',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.85),
                          fontFamily: 'monospace',
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _formSectionHeader(String title, {IconData? icon}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: kGradStart.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(6),
        border: const Border(left: BorderSide(color: _govAccent, width: 3)),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: kGradStart),
            const SizedBox(width: 8),
          ],
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: kGradStart,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  static Widget _formField(
    String label,
    String value, {
    bool highlight = false,
    bool isLast = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: _govDivider, width: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 95,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                color: _govTextMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const Text(
            ' :  ',
            style: TextStyle(color: _govDivider, fontSize: 11),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w600,
                color: highlight ? kGradStart : _govText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _formCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _govCardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _govBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  static Widget _mandatoryInputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required String lang,
    required String? errorText,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    bool isOptional = false,
  }) {
    final isAr = lang == 'ar';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: kGradStart),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _govText,
              ),
            ),
            const SizedBox(width: 4),
            if (!isOptional)
              const Text(
                '*',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _govError,
                ),
              ),
            if (isOptional)
              Text(
                _tr(lang, 'shake.optional'),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: _govTextMuted.withValues(alpha: 0.7),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: _govCardBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: errorText != null ? _govError : _govBorder,
              width: errorText != null ? 1.5 : 1,
            ),
          ),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                fontSize: 12,
                color: _govTextMuted.withValues(alpha: 0.5),
              ),
              filled: true,
              fillColor: _govCardBg,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: _govAccent, width: 1.5),
              ),
            ),
            style: const TextStyle(fontSize: 13, color: _govText),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
            child: Row(
              children: [
                const Icon(Icons.error_outline, size: 12, color: _govError),
                const SizedBox(width: 4),
                Text(
                  errorText,
                  style: const TextStyle(fontSize: 10.5, color: _govError),
                ),
              ],
            ),
          ),
      ],
    );
  }

  static Widget _evidenceSection(Uint8List bytes, String lang) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _formSectionHeader(
          _tr(lang, 'shake.attachmentScreenshot'),
          icon: Icons.attach_file_rounded,
        ),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: _govCardBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _govBorder),
          ),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: const BoxDecoration(
                  color: _govAccentLight,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(9),
                    topRight: Radius.circular(9),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.photo_camera_outlined,
                      size: 13,
                      color: kGradStart,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${_tr(lang, 'shake.size')}: ${(bytes.length / 1024).toStringAsFixed(0)} KB',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: kGradStart,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _govSuccess.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'CAPTURED',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: _govSuccess,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxHeight: 180,
                      minHeight: 60,
                    ),
                    child: Image.memory(
                      bytes,
                      fit: BoxFit.contain,
                      width: double.infinity,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static Widget _descriptionField(
    TextEditingController controller,
    String lang, {
    bool isRequired = false,
    String? errorText,
  }) {
    final isAr = lang == 'ar';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _formSectionHeader(
          _tr(lang, 'shake.issueDescription'),
          icon: Icons.description_outlined,
        ),
        if (isRequired)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 12, color: _govAccent),
                const SizedBox(width: 4),
                Text(
                  _tr(lang, 'shake.fieldRequired'),
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: _govAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: _govCardBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: errorText != null ? _govError : _govBorder,
              width: errorText != null ? 1.5 : 1,
            ),
          ),
          child: TextField(
            controller: controller,
            maxLines: 3,
            maxLength: 500,
            textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
            decoration: InputDecoration(
              hintText: _tr(lang, 'shake.describeHint'),
              hintStyle: TextStyle(
                fontSize: 12,
                color: _govTextMuted.withValues(alpha: 0.5),
              ),
              filled: true,
              fillColor: _govCardBg,
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: _govAccent, width: 1.5),
              ),
              counterStyle: const TextStyle(fontSize: 9, color: _govTextMuted),
            ),
            style: const TextStyle(fontSize: 13, color: _govText),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
            child: Row(
              children: [
                const Icon(Icons.error_outline, size: 12, color: _govError),
                const SizedBox(width: 4),
                Text(
                  errorText,
                  style: const TextStyle(fontSize: 10.5, color: _govError),
                ),
              ],
            ),
          ),
      ],
    );
  }

  static Widget _officialFooter({
    required String cancelText,
    required String confirmText,
    required IconData confirmIcon,
    required VoidCallback onCancel,
    required VoidCallback onConfirm,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
        color: _govBg,
        border: Border(top: BorderSide(color: _govDivider)),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: onCancel,
              style: OutlinedButton.styleFrom(
                foregroundColor: _govTextMuted,
                side: const BorderSide(color: _govBorder),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                cancelText,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: onConfirm,
              icon: Icon(confirmIcon, size: 16),
              label: Text(
                confirmText,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: kGradStart,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _statusStamp(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: color,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  static Future<Uint8List?> _captureScreenshot(BuildContext context) async {
    try {
      RenderRepaintBoundary? boundary;

      final sc = _screenshotKey.currentContext;
      if (sc != null) {
        final ro = sc.findRenderObject();
        if (ro is RenderRepaintBoundary) boundary = ro;
      }

      if (boundary == null) {
        try {
          final overlay = Overlay.of(context, rootOverlay: true);
          void find(RenderObject? obj) {
            if (obj == null || boundary != null) return;
            if (obj is RenderRepaintBoundary) {
              boundary = obj;
              return;
            }
            obj.visitChildren(find);
          }

          find(overlay.context.findRenderObject());
        } catch (_) {}
      }

      if (boundary != null) {
        final rawImage = await boundary!.toImage(pixelRatio: 1.5);
        final bd = await rawImage.toByteData(format: ImageByteFormat.png);
        final pngBytes = bd?.buffer.asUint8List();
        if (pngBytes != null) {
          return _compressScreenshot(pngBytes);
        }
      }
    } catch (e) {
      debugPrint('❌ Screenshot: $e');
    }
    return null;
  }

  static Future<void> _showConfirmAndSubmit({
    required BuildContext context,
    required BuildContext dialogCtx,
    required ShakeReportData report,
    required bool isAr,
    required String reportNo,
  }) async {
    GoRouterTracker.ignoreNextGoRouterPop = true;
    Navigator.of(dialogCtx).pop();
    await Future.delayed(const Duration(milliseconds: 150));
    if (!context.mounted) return;
    _logReport(report);

    final commentController = TextEditingController(text: report.comment);

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (confirmCtx) {
        final lang = _lang(confirmCtx);
        final isAr2 = lang == 'ar';
        return Directionality(
          textDirection: isAr2 ? TextDirection.rtl : TextDirection.ltr,
          child: Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            elevation: 12,
            backgroundColor: _govBg,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 32,
            ),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _officialHeader(
                    title: _t(confirmCtx, 'shake.confirmSubmission'),
                    titleAr: isAr2 ? '' : _tr('ar', 'shake.confirmSubmission'),
                    subtitle: _t(confirmCtx, 'shake.reviewBeforeSend'),
                    reportNo: reportNo,
                    isAr: isAr2,
                    lang: lang,
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _formSectionHeader(
                            _t(confirmCtx, 'shake.reportSummary'),
                            icon: Icons.summarize_outlined,
                          ),
                          _formCard(
                            children: [
                              _formField(
                                _t(confirmCtx, 'shake.reporter'),
                                report.fullName,
                                highlight: true,
                              ),
                              if (report.email.isNotEmpty)
                                _formField(
                                  _t(confirmCtx, 'shake.email'),
                                  report.email,
                                ),
                              if (report.contactNumber.isNotEmpty)
                                _formField(
                                  _t(confirmCtx, 'shake.contactNo'),
                                  report.contactNumber,
                                ),
                              _formField(
                                _t(confirmCtx, 'shake.screen'),
                                report.screen,
                              ),
                              _formField(
                                _t(confirmCtx, 'shake.dateTime'),
                                report.timestamp,
                                isLast: true,
                              ),
                            ],
                          ),
                          if (report.screenshot != null) ...[
                            const SizedBox(height: 14),
                            _descriptionField(commentController, lang),
                            const SizedBox(height: 6),
                            _evidenceSection(report.screenshot!, lang),
                          ],
                        ],
                      ),
                    ),
                  ),
                  _officialFooter(
                    cancelText: _t(confirmCtx, 'shake.cancel'),
                    confirmText: _t(confirmCtx, 'shake.confirmAndSubmit'),
                    confirmIcon: Icons.send_rounded,
                    onCancel: () => Navigator.of(confirmCtx).pop(false),
                    onConfirm: () {
                      report.comment = commentController.text.trim();
                      Navigator.of(confirmCtx).pop(true);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (loadingCtx) {
        final isAr2 = _isArabic(loadingCtx);
        return Directionality(
          textDirection: isAr2 ? TextDirection.rtl : TextDirection.ltr,
          child: Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            backgroundColor: Colors.white,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: kGradStart.withValues(alpha: 0.06),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: CircularProgressIndicator(
                        color: kGradStart,
                        strokeWidth: 2.5,
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _t(loadingCtx, 'shake.submitting'),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _govText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _t(loadingCtx, 'shake.pleaseWait'),
                    style: const TextStyle(fontSize: 12, color: _govTextMuted),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    reportNo,
                    style: TextStyle(
                      fontSize: 10,
                      color: _govTextMuted.withValues(alpha: 0.6),
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    final result = await Apis.submitShakeReport(report);
    final success = result['success'] == true;
    final apiMessage = result['message'] as String? ?? '';
    AnalyticsService.logEvent(
      'shake_report_submit',
      params: {
        'success': success.toString(),
        'screen_name': report.screen,
        'user_id': report.userId,
        if (result['reportId'] != null) 'report_id': result['reportId'],
      },
    );

    debugPrint(
      '📤 [ShakeReport] API result: ${success ? '✅ SUCCESS' : '❌ FAILED'}',
    );
    debugPrint('📤 [ShakeReport] Message: $apiMessage');
    if (result.containsKey('reportId')) {
      debugPrint('📤 [ShakeReport] Report ID: ${result['reportId']}');
    }

    if (context.mounted) Navigator.of(context).pop();
    if (!context.mounted) return;

    _isDialogOpen = false;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                success
                    ? Icons.check_circle_outline
                    : Icons.error_outline_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _t(
                      context,
                      success ? 'shake.submitSuccess' : 'shake.submitFailed',
                    ),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (success)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        reportNo,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: Colors.white.withValues(alpha: 0.8),
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  if (!success && apiMessage.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        apiMessage,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: success ? _govSuccess : _govError,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        elevation: 4,
        duration: Duration(seconds: success ? 4 : 5),
      ),
    );
  }

  static void init({GlobalKey<NavigatorState>? navigatorKey}) {
    debugPrint('[ShakeDebug] Initializing shake detector');

    try {
      _shakeDetector = ShakeDetector.autoStart(
        shakeThresholdGravity: 1.9,
        minimumShakeCount: 3,
        shakeSlopTimeMS: 300,
        shakeCountResetTime: 2000,
        onPhoneShake: (_) {
          debugPrint('[ShakeDebug] SHAKE CALLBACK FIRED');
          debugPrint(
            '[ShakeDebug] Navigator context available: '
            '${navigatorKey?.currentContext != null}',
          );

          _handleShake(navigatorKey);
        },
      );

      debugPrint('[ShakeDebug] Shake detector started');
    } catch (e, stack) {
      debugPrint('[ShakeDebug] Initialization failed: $e');
      debugPrintStack(stackTrace: stack);
    }
  }

  static Future<void> _handleShake(
    GlobalKey<NavigatorState>? navigatorKey,
  ) async {
    if (_isDialogOpen) return;

    final context = navigatorKey?.currentContext;
    if (context == null) return;

    _isDialogOpen = true;

    try {
      final reportNo = _generateReportNumber();
      final activeScreen = RouteTracker.currentScreenName.isNotEmpty
          ? RouteTracker.currentScreenName
          : 'Home Screen';

      debugPrint(
        "📌 SHAKE — screen: '$activeScreen' (${RouteTracker.currentRoutePath})",
      );

      AnalyticsService.logEvent(
        'shake_detected',
        params: {
          'screen_name': activeScreen,
          'route_path': RouteTracker.currentRoutePath,
        },
      );

      // Gather data in parallel
      final results = await Future.wait([
        _captureScreenshot(context),
        _getDeviceInfo(context).catchError((e, stack) {
          debugPrint('❌ DeviceInfo: $e');
          AnalyticsService.logError(e, stack);
          return null;
        }),
        UserPreferences.getUser(),
      ]);

      if (!context.mounted) {
        _isDialogOpen = false;
        return;
      }

      final screenshotBytes = results[0] as Uint8List?;
      final deviceInfo = results[1] as DeviceInfoData?;
      final user = results[2];

      final userInfo = _extractUserInfo(user);
      final formattedTime = DateFormat('yyyy-MM-dd HH:mm:ss')
          .format(DateTime.now());

      final report = ShakeReportData(
        userId: userInfo.userId,
        username: userInfo.username,
        fullName: userInfo.fullName,
        email: userInfo.email,
        contactNumber: userInfo.contactNumber,
        screen: activeScreen,
        timestamp: formattedTime,
        screenshot: screenshotBytes,
        deviceInfo: deviceInfo,
      );

      _showReportDialog(
        context: context,
        report: report,
        reportNo: reportNo,
        isLoggedIn: userInfo.isLoggedIn,
        screenshotBytes: screenshotBytes,
      );
    } catch (e) {
      debugPrint('❌ Shake handler error: $e');
      _isDialogOpen = false;
    }
  }

  static _UserInfo _extractUserInfo(dynamic user) {
    if (user == null) {
      return _UserInfo(
        isLoggedIn: false,
        userId: '0',
        username: 'guest',
        fullName: '',
        contactNumber: '',
        email: '',
      );
    }

    final u = user as dynamic;
    final rawId = u.id?.toString() ?? '';
    return _UserInfo(
      isLoggedIn: true,
      userId: (rawId.isNotEmpty && rawId != '0' && rawId != 'guest')
          ? rawId
          : '0',
      username: u.username ?? 'guest',
      fullName: u.fullNameEn ?? u.fullNameAr ?? '',
      contactNumber: u.mobile ?? u.phone ?? '',
      email: u.email ?? '',
    );
  }

  static void _showReportDialog({
    required BuildContext context,
    required ShakeReportData report,
    required String reportNo,
    required bool isLoggedIn,
    required Uint8List? screenshotBytes,
  }) {
    final commentController = TextEditingController();
    final guestNameController = TextEditingController();
    final guestEmailController = TextEditingController();
    final guestPhoneController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        final isAr = _isArabic(dialogCtx);
        final lang = _lang(dialogCtx);

        String? nameError;
        String? emailError;
        String? phoneError;
        String? commentError;

        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return Directionality(
              textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
              child: Dialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                elevation: 12,
                backgroundColor: _govBg,
                insetPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 24,
                ),
                child: Container(
                  width: MediaQuery.of(dialogCtx).size.width * 0.92,
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(dialogCtx).size.height * 0.85,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _officialHeader(
                        title: _t(dialogCtx, 'shake.serviceIssueReport'),
                        titleAr: isAr
                            ? ''
                            : _tr('ar', 'shake.serviceIssueReport'),
                        subtitle: _t(
                          dialogCtx,
                          'shake.municipalitySmartService',
                        ),
                        reportNo: reportNo,
                        isAr: isAr,
                        lang: lang,
                        onClose: () {
                          _isDialogOpen = false;
                          Navigator.of(dialogCtx).pop();
                        },
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildInfoBanner(lang),
                              const SizedBox(height: 16),
                              if (!isLoggedIn) ...[
                                _buildGuestFields(
                                  lang: lang,
                                  nameController: guestNameController,
                                  emailController: guestEmailController,
                                  phoneController: guestPhoneController,
                                  nameError: nameError,
                                  emailError: emailError,
                                  phoneError: phoneError,
                                ),
                                const SizedBox(height: 14),
                              ],
                              if (isLoggedIn) ...[
                                _buildReporterInfo(report, lang),
                                const SizedBox(height: 14),
                              ],
                              _buildServiceInfo(report, lang),
                              const SizedBox(height: 14),
                              _descriptionField(
                                commentController,
                                lang,
                                isRequired: !isLoggedIn,
                                errorText: commentError,
                              ),
                              if (screenshotBytes != null)
                                _evidenceSection(screenshotBytes, lang)
                              else
                                _buildNoAttachments(lang),
                            ],
                          ),
                        ),
                      ),
                      _officialFooter(
                        cancelText: _t(dialogCtx, 'shake.cancel'),
                        confirmText: _t(dialogCtx, 'shake.reviewAndSubmit'),
                        confirmIcon: Icons.arrow_forward_rounded,
                        onCancel: () {
                          _isDialogOpen = false;
                          GoRouterTracker.ignoreNextGoRouterPop = true;
                          Navigator.of(dialogCtx).pop();
                        },
                        onConfirm: () {
                          if (!isLoggedIn) {
                            final errors = _validateGuestFields(
                              name: guestNameController.text.trim(),
                              email: guestEmailController.text.trim(),
                              phone: guestPhoneController.text.trim(),
                              comment: commentController.text.trim(),
                              lang: lang,
                            );

                            setDialogState(() {
                              nameError = errors['name'];
                              emailError = errors['email'];
                              phoneError = errors['phone'];
                              commentError = errors['comment'];
                            });

                            if (errors.values.any((e) => e != null)) return;

                            report.fullName = guestNameController.text.trim();
                            report.email = guestEmailController.text.trim();
                            report.username = guestNameController.text.trim();
                            report.contactNumber = guestPhoneController.text
                                .trim();
                          }

                          report.comment = commentController.text.trim();
                          GoRouterTracker.ignoreNextGoRouterPop = true;
                          _showConfirmAndSubmit(
                            context: context,
                            dialogCtx: dialogCtx,
                            report: report,
                            isAr: isAr,
                            reportNo: reportNo,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).then((_) {
      _isDialogOpen = false;
    });
  }

  // ── Helper widgets ──

  static Widget _buildInfoBanner(String lang) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _govAccentLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _govAccent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: kGradStart.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _tr(lang, 'shake.willBeSentToTeam'),
              style: TextStyle(
                fontSize: 11,
                color: kGradStart.withValues(alpha: 0.8),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          _statusStamp(_tr(lang, 'shake.draft'), _govAccent),
        ],
      ),
    );
  }

  static Widget _buildGuestFields({
    required String lang,
    required TextEditingController nameController,
    required TextEditingController emailController,
    required TextEditingController phoneController,
    String? nameError,
    String? emailError,
    String? phoneError,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _formSectionHeader(
          _tr(lang, 'shake.reporterInfoRequired'),
          icon: Icons.person_outline_rounded,
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _govCardBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _govBorder),
          ),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: const Color(0xFFF97316).withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 14,
                      color: Color(0xFFF97316),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _tr(lang, 'shake.fillAllRequired'),
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: Color(0xFFC2410C),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _mandatoryInputField(
                controller: nameController,
                label: _tr(lang, 'shake.fullName'),
                hint: _tr(lang, 'shake.enterFullName'),
                icon: Icons.badge_outlined,
                lang: lang,
                errorText: nameError,
              ),
              const SizedBox(height: 12),
              _mandatoryInputField(
                controller: emailController,
                label: _tr(lang, 'shake.emailAddress'),
                hint: _tr(lang, 'shake.enterEmail'),
                icon: Icons.email_outlined,
                lang: lang,
                errorText: emailError,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              _mandatoryInputField(
                controller: phoneController,
                label: _tr(lang, 'shake.contactNumber'),
                hint: _tr(lang, 'shake.enterPhone'),
                icon: Icons.phone_outlined,
                lang: lang,
                errorText: phoneError,
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
        ),
      ],
    );
  }

  static Widget _buildReporterInfo(ShakeReportData report, String lang) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _formSectionHeader(
          _tr(lang, 'shake.reporterInformation'),
          icon: Icons.person_outline_rounded,
        ),
        _formCard(
          children: [
            _formField(
              _tr(lang, 'shake.fullName'),
              report.fullName,
              highlight: true,
            ),
            _formField(_tr(lang, 'shake.username'), report.username),
            if (report.contactNumber.isNotEmpty)
              _formField(_tr(lang, 'shake.contactNo'), report.contactNumber),
            _formField(_tr(lang, 'shake.userId'), report.userId, isLast: true),
          ],
        ),
      ],
    );
  }

  static Widget _buildServiceInfo(ShakeReportData report, String lang) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _formSectionHeader(
          _tr(lang, 'shake.serviceInformation'),
          icon: Icons.app_settings_alt_outlined,
        ),
        _formCard(
          children: [
            _formField(
              _tr(lang, 'shake.currentScreen'),
              report.screen,
              highlight: true,
            ),
            _formField(_tr(lang, 'shake.dateTime'), report.timestamp),
            _formField(
              _tr(lang, 'shake.status'),
              _tr(lang, 'shake.pendingSubmission'),
              isLast: true,
            ),
          ],
        ),
      ],
    );
  }

  static Widget _buildNoAttachments(String lang) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _formSectionHeader(
          _tr(lang, 'shake.attachments'),
          icon: Icons.attach_file_rounded,
        ),
        _formCard(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.image_not_supported_outlined,
                    size: 18,
                    color: _govTextMuted.withValues(alpha: 0.4),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _tr(lang, 'shake.noAttachments'),
                    style: TextStyle(
                      fontSize: 12,
                      color: _govTextMuted.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  static Map<String, String?> _validateGuestFields({
    required String name,
    required String email,
    required String phone,
    required String comment,
    required String lang,
  }) {
    return {
      'name': name.isEmpty
          ? _tr(lang, 'shake.fullNameRequired')
          : name.length < 2
          ? _tr(lang, 'shake.fullNameMin')
          : null,
      'email': email.isEmpty
          ? _tr(lang, 'shake.emailRequired')
          : !_isValidEmail(email)
          ? _tr(lang, 'shake.emailInvalid')
          : null,
      'phone': phone.isEmpty
          ? _tr(lang, 'shake.contactRequired')
          : !_isValidPhone(phone)
          ? _tr(lang, 'shake.phoneInvalid')
          : null,
      'comment': comment.isEmpty
          ? _tr(lang, 'shake.issueRequired')
          : comment.length < 10
          ? _tr(lang, 'shake.issueMin')
          : null,
    };
  }

  static void dispose() {
    _shakeDetector.stopListening();
    _isDialogOpen = false;
  }

  static void _logReport(ShakeReportData report) {
    debugPrint('');
    debugPrint('╔══════════════════════════════════════════════════╗');
    debugPrint('║           📋  SHAKE REPORT DATA                  ║');
    debugPrint('╠══════════════════════════════════════════════════╣');
    debugPrint(
      '║  👤 USER: ${report.fullName} (${report.username}) [${report.userId}]',
    );
    debugPrint(
      '║  📧 EMAIL: ${report.email.isEmpty ? '(none)' : report.email}',
    );
    debugPrint(
      '║  📞 CONTACT: ${report.contactNumber.isEmpty ? '(none)' : report.contactNumber}',
    );
    if (report.deviceInfo != null) {
      debugPrint(
        '║  📱 DEVICE: ${report.deviceInfo!.deviceBrand} ${report.deviceInfo!.deviceModel}',
      );
      debugPrint('║  🖥️ OS: ${report.deviceInfo!.osVersion}');
      debugPrint(
        '║  📦 APP: v${report.deviceInfo!.appVersion} (${report.deviceInfo!.buildNumber})',
      );
      debugPrint('║  🌐 LOCALE: ${report.deviceInfo!.locale}');
      debugPrint('║  🆔 DEVICE_ID: ${report.deviceInfo!.deviceId}');
      debugPrint('║  📐 SCREEN: ${report.deviceInfo!.screenResolution}');
      debugPrint('║  📦 PACKAGE: ${report.deviceInfo!.appPackage}');
      debugPrint('║  🔧 PHYSICAL: ${report.deviceInfo!.isPhysicalDevice}');
    }
    debugPrint('║  📍 SCREEN: ${report.screen}');
    debugPrint('║  🕐 TIME: ${report.timestamp}');
    debugPrint(
      '║  💬 COMMENT: ${report.comment.isEmpty ? '(none)' : report.comment}',
    );
    debugPrint(
      '║  📸 SCREENSHOT: ${report.screenshot != null ? '${(report.screenshot!.length / 1024).toStringAsFixed(1)} KB' : 'N/A'}',
    );
    debugPrint('╚══════════════════════════════════════════════════╝');
    debugPrint('');
  }
}
