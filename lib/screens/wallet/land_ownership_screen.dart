import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/secure_logger.dart';
import 'package:smartfujairah/network/api_client.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/network/urls.dart';
import 'package:smartfujairah/providers/myland/land_ownership_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/screens/common/document_preview_screen.dart';
import 'package:smartfujairah/widgets/common/empty_view.dart';
import 'package:smartfujairah/widgets/common/error_view.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:smartfujairah/widgets/wallet/land_ownership_widgets.dart';

class LandOwnershipScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;
  final String userId;
  final String customerType;

  const LandOwnershipScreen({
    super.key,
    this.onBack,
    required this.userId,
    required this.customerType,
  });

  @override
  ConsumerState<LandOwnershipScreen> createState() =>
      _LandOwnershipScreenState();
}

class _LandOwnershipScreenState extends ConsumerState<LandOwnershipScreen> {
  final Set<int> _downloadingItems = {};

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref
          .read(landOwnershipProvider.notifier)
          .init(
            userIdParam: widget.userId,
            customerTypeParam: widget.customerType,
          );
    });
  }

  Future<void> _downloadAndOpenFile(String originalFilePath, int index) async {
    setState(() => _downloadingItems.add(index));
    try {
      if (originalFilePath.trim().isEmpty) {
        throw const FormatException('Attachment file path is missing');
      }

      final encryptedPath = await Apis.encryptCustomerId(
        originalFilePath.trim(),
      );
      if (encryptedPath == null || encryptedPath.trim().isEmpty) {
        throw StateError('Attachment path encryption failed');
      }

      var cleanEncryptedPath = encryptedPath.trim();
      if (cleanEncryptedPath.startsWith('"') &&
          cleanEncryptedPath.endsWith('"')) {
        final decoded = jsonDecode(cleanEncryptedPath);
        if (decoded is! String) {
          throw const FormatException('Invalid encrypted attachment path');
        }
        cleanEncryptedPath = decoded.trim();
      }

      final endpoint = Uri.parse(Urls.getFiles)
          .replace(queryParameters: {'filePath': cleanEncryptedPath});
      final response = await ApiClient.downloadFile(
        url: endpoint.toString(),
        type: ApiType.main,
      );

      if (response.statusCode != 200 || response.data == null) {
        throw StateError('Attachment download failed');
      }

      final dynamic responseData = response.data;
      final Map<String, dynamic> result;
      if (responseData is Map) {
        result = Map<String, dynamic>.from(responseData);
      } else if (responseData is List<int>) {
        result = jsonDecode(
          utf8.decode(responseData, allowMalformed: true),
        ) as Map<String, dynamic>;
      } else if (responseData is String) {
        result = jsonDecode(responseData) as Map<String, dynamic>;
      } else {
        throw const FormatException('Invalid attachment response');
      }

      if (result['success'] != true) {
        throw StateError(
          result['message']?.toString() ?? 'Unable to retrieve attachment',
        );
      }

      final encodedFile = result['base64']?.toString().trim() ?? '';
      if (encodedFile.isEmpty) {
        throw StateError('Attachment content is empty');
      }

      final bytes = base64Decode(encodedFile.replaceAll(RegExp(r'\s+'), ''));
      if (bytes.isEmpty) {
        throw StateError('Decoded attachment is empty');
      }

      if (!mounted) return;

      await Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => DocumentPreviewScreen(
            bytes: bytes,
            fileName: result['fileName']?.toString() ?? 'document',
            mimeType:
                result['contentType']?.toString() ?? 'application/octet-stream',
          ),
        ),
      );
    } catch (e) {
      secureLog('LAND_FILE_DEBUG: File opening failed: ${e.runtimeType}');
      if (mounted) {
        final t = ref.read(languageProvider.notifier);
        _showSnack(t.t('land.downloadFailed'), isError: true);
      }
    } finally {
      if (mounted) setState(() => _downloadingItems.remove(index));
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isError
            ? const Color(0xFFDC2626)
            : const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.watch(languageProvider.notifier);

    ref.listen(languageProvider, (_, _) {
      ref.read(landOwnershipProvider.notifier).reload();
    });

    final landState = ref.watch(landOwnershipProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.light,
      ),
      child: Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: scheme.surface,
          body: Column(
            children: [
              ExecutiveHeader(
                title: t.t('land.title'),
                subtitle: t.t('notifications.municipality'),
                category: t.t('land.landRecords'),
                icon: Icons.landscape_rounded,
                isArabic: isArabic,
                bottomWaveColor: scheme.surface,
                onBack: () {
                  if (widget.onBack != null) {
                    widget.onBack!();
                  } else if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  }
                },
              ),
              // Record count strip
              if (landState.whenOrNull(data: (d) => d.isNotEmpty) == true)
                _buildCountStrip(
                  landState.whenOrNull(data: (d) => d.length) ?? 0,
                  scheme,
                  isDark,
                  t,
                ),
              Expanded(
                child: landState.when(
                  loading: () => buildShimmer(isDark),
                  error: (e, _) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ErrorView(
                      isAr: isArabic,
                      message: e.toString(),
                      onRetry: () =>
                          ref.read(landOwnershipProvider.notifier).reload(),
                      titleEn: t.t('land.loadFailed'),
                      titleAr: t.t('land.loadFailed'),
                    ),
                  ),
                  data: (data) {
                    if (data.isEmpty) {
                      return SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: EmptyView(
                          isAr: isArabic,
                          icon: Icons.landscape_rounded,
                          titleEn: t.t('land.emptyTitle'),
                          titleAr: t.t('land.emptyTitle'),
                          subtitleEn: t.t('land.emptySubtitle'),
                          subtitleAr: t.t('land.emptySubtitle'),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                      physics: const BouncingScrollPhysics(),
                      itemCount: data.length,
                      itemBuilder: (context, index) {
                        return _FadeInItem(
                          delay: index * 60,
                          child: buildCard(
                            data[index],
                            index,
                            data.length,
                            isArabic,
                            isDark,
                            ref.read(languageProvider.notifier),
                            _downloadingItems,
                            _downloadAndOpenFile,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCountStrip(
    int count,
    ColorScheme scheme,
    bool isDark,
    LanguageNotifier t,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kGradStart, kGradMiddle, kGradEnd],
                ),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.landscape_rounded,
                color: Colors.white,
                size: 15,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('land.myLandRecords'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                  Text(
                    '$count ${t.t('land.records')}',
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: kGradMiddle.withValues(alpha: isDark ? .15 : .10),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: kGradMiddle.withValues(alpha: .25)),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: kGradMiddle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Staggered Fade-In ───────────────────────────────────
class _FadeInItem extends StatefulWidget {
  final int delay;
  final Widget child;
  const _FadeInItem({required this.delay, required this.child});
  @override
  State<_FadeInItem> createState() => _FadeInItemState();
}

class _FadeInItemState extends State<_FadeInItem> {
  bool _visible = false;
  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      opacity: _visible ? 1.0 : 0.0,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        offset: _visible ? Offset.zero : const Offset(0, 0.04),
        child: widget.child,
      ),
    );
  }
}
