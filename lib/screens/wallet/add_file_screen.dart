import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/models/crm_file_model.dart';
import 'package:smartfujairah/providers/wallet/crm_files_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/common/empty_view.dart';
import 'package:smartfujairah/widgets/common/error_view.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class CrmFilesScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;
  final String customerId;
  final String customerType;

  const CrmFilesScreen({
    super.key,
    this.onBack,
    required this.customerId,
    required this.customerType,
  });

  @override
  ConsumerState<CrmFilesScreen> createState() => _CrmFilesScreenState();
}

class _CrmFilesScreenState extends ConsumerState<CrmFilesScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref
          .read(crmFilesProvider.notifier)
          .init(
            customerId: widget.customerId,
            customerType: widget.customerType,
          );
    });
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

  // ── VIEW ATTACHMENT ─────────────────────────────────────
  Future<void> _viewAttachment(CrmFileModel file, bool isArabic) async {
    if (file.path == null || file.fileName == null) return;

    final notifier = ref.read(crmFilesProvider.notifier);
    final isImage = CrmFilesNotifier.isImageFile(file.fileName);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: kGradMiddle),
              const SizedBox(height: 16),
              Text(
                ref.read(languageProvider.notifier).t('common.loading'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    try {
      final success = await notifier.downloadFile(file);

      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      if (!mounted) return;

      if (!success) {
        _showSnack(
          ref.read(languageProvider.notifier).t('files.loadFailed'),
          isError: true,
        );
        return;
      }

      final bytes = ref.read(crmFilesProvider).downloadedBytes;
      if (bytes == null) return;

      if (isImage) {
        _showImagePreview(bytes, file, isArabic);
      } else {
        final opened = await notifier.openFileExternally(bytes, file.fileName!);
        if (!opened && mounted) {
          _showSnack(
            ref.read(languageProvider.notifier).t('payments.openFailed'),
            isError: true,
          );
        }
      }

      notifier.clearDownload();
    } catch (e) {
      debugPrint("❌ viewAttachment error: $e");
      if (mounted) Navigator.of(context, rootNavigator: true).pop();
      if (mounted) {
        _showSnack(
          ref.read(languageProvider.notifier).t('files.loadFailed'),
          isError: true,
        );
      }
    }
  }

  // ── IMAGE PREVIEW BOTTOM SHEET ──────────────────────────
  void _showImagePreview(Uint8List bytes, CrmFileModel file, bool isArabic) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: BoxDecoration(
            color: isDark ? scheme.surfaceContainerHigh : scheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.onSurfaceVariant.withValues(alpha: .3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [kGradStart, kGradEnd],
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        _getDocIcon(file.subject),
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            file.type,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurface,
                            ),
                          ),
                          Text(
                            file.fileName ?? '',
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: Icon(
                        Icons.close_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(
                color: scheme.outlineVariant.withValues(alpha: .3),
                height: 1,
              ),
              Expanded(
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          bytes,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.broken_image_rounded,
                                size: 48,
                                color: scheme.onSurfaceVariant.withValues(
                                  alpha: .4,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                Translations.get(
                                  'files.unableToDisplay',
                                  isArabic ? 'ar' : 'en',
                                ),
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  MediaQuery.of(ctx).padding.bottom + 16,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      final opened = await ref
                          .read(crmFilesProvider.notifier)
                          .openFileExternally(bytes, file.fileName!);
                      if (!opened && mounted) {
                        _showSnack(
                          ref
                              .read(languageProvider.notifier)
                              .t('payments.openFailed'),
                          isError: true,
                        );
                      }
                    },
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: Text(
                      ref
                          .read(languageProvider.notifier)
                          .t('files.openExternally'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kGradMiddle,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(
                        color: kGradMiddle.withValues(alpha: .3),
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── DELETE ─────────────────────────────────────────────
  Future<void> _confirmDelete(
    int fileId,
    String fileName,
    bool isArabic,
  ) async {
    final confirmed = await DialogUtils.showCustomConfirmDialog(
      context: context,
      ref: ref,
      title: ref.read(languageProvider.notifier).t('files.deleteTitle'),
      message: Translations.get(
        'files.deleteConfirm',
        isArabic ? 'ar' : 'en',
      ).replaceAll('{name}', fileName),
      icon: Icons.delete_rounded,
      iconColor: const Color(0xFFDC2626),
      confirmText: ref.read(languageProvider.notifier).t('common.delete'),
      cancelText: ref.read(languageProvider.notifier).t('common.cancel'),
      isDangerous: true,
    );

    if (confirmed != true) return;

    final success = await ref
        .read(crmFilesProvider.notifier)
        .deleteFile(fileId);

    if (mounted) {
      _showSnack(
        success
            ? ref.read(languageProvider.notifier).t('files.deleteSuccess')
            : ref.read(languageProvider.notifier).t('files.deleteFailed'),
        isError: !success,
      );
    }
  }

  // ── UPLOAD ─────────────────────────────────────────────
  Future<void> _pickAndUpload(CrmFileModel file, bool isArabic) async {
    final notifier = ref.read(crmFilesProvider.notifier);

    try {
      final picked = await notifier.pickFile(subject: file.subject);
      if (picked == null) return;

      final success = await notifier.uploadFile(
        subject: file.subject,
        fileBytes: picked.bytes,
        fileName: picked.name,
      );

      if (mounted) {
        final t = ref.read(languageProvider.notifier);
        _showSnack(
          success
              ? t.t('files.uploadSuccess').replaceAll('{type}', file.type)
              : t.t('files.uploadFailedType').replaceAll('{type}', file.type),
          isError: !success,
        );
      }
    } on FileSizeException catch (_) {
      if (mounted) {
        _showSnack(
          ref.read(languageProvider.notifier).t('files.sizeLimit'),
          isError: true,
        );
      }
    }
  }

  // ── ICONS & COLORS ────────────────────────────────────
  IconData _getDocIcon(String subject) {
    switch (subject.toUpperCase()) {
      case 'EID1':
      case 'EID2':
        return Icons.credit_card_rounded;
      case 'PP1':
        return Icons.airplanemode_active_rounded;
      case 'FB':
        return Icons.family_restroom_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  Color _getDocColor(String subject) {
    switch (subject.toUpperCase()) {
      case 'EID1':
      case 'EID2':
        return const Color(0xFF2563EB);
      case 'PP1':
        return const Color(0xFF7C3AED);
      case 'FB':
        return const Color(0xFF059669);
      default:
        return kGradMiddle;
    }
  }

  String _getFileExt(String? fileName) {
    if (fileName == null) return '';
    final dot = fileName.lastIndexOf('.');
    if (dot == -1) return '';
    return fileName.substring(dot + 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.watch(languageProvider.notifier);
    final crmState = ref.watch(crmFilesProvider);

    final isUploading = crmState.uploadingSubjects.isNotEmpty;

    return PopScope(
      canPop: !isUploading,
      child: Stack(
        children: [
          // ── Main Scaffold ──
          AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.light,
            ),
            child: Directionality(
              textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              child: Scaffold(
                backgroundColor: scheme.surface,
                body: Column(
                  children: [
                    ExecutiveHeader(
                      title: t.t('fileUpload.documents'),
                      subtitle: t.t('notifications.municipality'),
                      category: t.t('report.attachments'),
                      icon: Icons.folder_rounded,
                      isArabic: isArabic,
                      bottomWaveColor: scheme.surface,
                      onBack: () {
                        if (isUploading) return; // Block back while uploading
                        if (widget.onBack != null) {
                          widget.onBack!();
                        } else if (Navigator.canPop(context)) {
                          Navigator.pop(context);
                        }
                      },
                    ),
                    Expanded(
                      child: crmState.isLoading
                          ? _buildShimmer(isDark)
                          : crmState.error != null
                          ? SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: ErrorView(
                                isAr: isArabic,
                                message: crmState.error!,
                                onRetry: () => ref
                                    .read(crmFilesProvider.notifier)
                                    .fetchFiles(),
                                titleEn: 'Failed to Load Documents',
                                titleAr: 'تعذّر تحميل المستندات',
                              ),
                            )
                          : crmState.files.isEmpty
                          ? SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              child: EmptyView(
                                isAr: isArabic,
                                icon: Icons.folder_off_rounded,
                                titleEn: 'No Documents Found',
                                titleAr: 'لا توجد مستندات',
                                subtitleEn:
                                    'No documents are linked to your account.',
                                subtitleAr: 'لا توجد مستندات مرتبطة بحسابك.',
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: () => ref
                                  .read(crmFilesProvider.notifier)
                                  .fetchFiles(),
                              color: kGradMiddle,
                              child: ListView(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  8,
                                  16,
                                  36,
                                ),
                                physics: const BouncingScrollPhysics(
                                  parent: AlwaysScrollableScrollPhysics(),
                                ),
                                children: [
                                  if (crmState.missingFiles.isNotEmpty) ...[
                                    _buildSectionHeader(
                                      Translations.get(
                                        'files.missingAttachments',
                                        isArabic ? 'ar' : 'en',
                                      ),
                                      Icons.warning_amber_rounded,
                                      const Color(0xFFF59E0B),
                                      scheme,
                                      isDark,
                                      crmState.missingFiles.length,
                                    ),
                                    ...crmState.missingFiles
                                        .asMap()
                                        .entries
                                        .map(
                                          (e) => _FadeInItem(
                                            delay: e.key * 60,
                                            child: _buildMissingCard(
                                              e.value,
                                              scheme,
                                              isDark,
                                              isArabic,
                                              crmState.uploadingSubjects,
                                            ),
                                          ),
                                        ),
                                    const SizedBox(height: 20),
                                  ],
                                  if (crmState.uploadedFiles.isNotEmpty) ...[
                                    _buildSectionHeader(
                                      Translations.get(
                                        'files.uploadedDocuments',
                                        isArabic ? 'ar' : 'en',
                                      ),
                                      Icons.check_circle_rounded,
                                      const Color(0xFF16A34A),
                                      scheme,
                                      isDark,
                                      crmState.uploadedFiles.length,
                                    ),
                                    ...crmState.uploadedFiles
                                        .asMap()
                                        .entries
                                        .map(
                                          (e) => _FadeInItem(
                                            delay: e.key * 60,
                                            child: _buildUploadedCard(
                                              e.value,
                                              scheme,
                                              isDark,
                                              isArabic,
                                              crmState.deletingIds,
                                            ),
                                          ),
                                        ),
                                  ],
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Full-Screen Upload Overlay ──
          if (isUploading) _UploadOverlay(isArabic: isArabic, isDark: isDark),
        ],
      ),
    );
  }

  // ── SECTION HEADER ────────────────────────────────────
  Widget _buildSectionHeader(
    String title,
    IconData icon,
    Color color,
    ColorScheme scheme,
    bool isDark,
    int count,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? .15 : .10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? .12 : .08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withValues(alpha: .2)),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── MISSING FILE CARD ─────────────────────────────────
  Widget _buildMissingCard(
    CrmFileModel file,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
    Set<String> uploadingSubjects,
  ) {
    final docColor = _getDocColor(file.subject);
    final isUploading = uploadingSubjects.contains(file.subject);
    final isFamilyBook = file.subject.toUpperCase() == 'FB';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isUploading
              ? kGradMiddle.withValues(alpha: .4)
              : const Color(0xFFF59E0B).withValues(alpha: isDark ? .25 : .35),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: docColor.withValues(alpha: isDark ? .10 : .06),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _getDocIcon(file.subject),
                    color: docColor.withValues(alpha: .5),
                    size: 22,
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: isDark
                          ? scheme.surfaceContainerHigh
                          : Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.warning_rounded,
                      size: 12,
                      color: Color(0xFFF59E0B),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    file.type,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    Translations.get(
                      isFamilyBook
                          ? 'files.uploadRequiredFamily'
                          : 'files.uploadRequired',
                      isArabic ? 'ar' : 'en',
                    ),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFF59E0B).withValues(alpha: .8),
                    ),
                  ),
                ],
              ),
            ),
            if (isUploading)
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: kGradMiddle,
                ),
              )
            else
              GestureDetector(
                onTap: () => _pickAndUpload(file, isArabic),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kGradStart, kGradMiddle, kGradEnd],
                    ),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: kGradMiddle.withValues(alpha: .3),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.upload_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        ref
                            .read(languageProvider.notifier)
                            .t('fileUpload.upload'),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ── UPLOADED FILE CARD ────────────────────────────────
  Widget _buildUploadedCard(
    CrmFileModel file,
    ColorScheme scheme,
    bool isDark,
    bool isArabic,
    Set<int> deletingIds,
  ) {
    final docColor = _getDocColor(file.subject);
    final ext = _getFileExt(file.fileName);
    final isDeleting = file.id != null && deletingIds.contains(file.id);

    return GestureDetector(
      onTap: () => _viewAttachment(file, isArabic),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDeleting
                ? const Color(0xFFDC2626).withValues(alpha: .4)
                : scheme.outlineVariant.withValues(alpha: isDark ? .15 : .25),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Stack(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: docColor.withValues(alpha: isDark ? .15 : .08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _getDocIcon(file.subject),
                      color: docColor,
                      size: 22,
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: isDark
                            ? scheme.surfaceContainerHigh
                            : Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_circle_rounded,
                        size: 12,
                        color: Color(0xFF16A34A),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.type,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            file.fileName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (ext.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: docColor.withValues(
                                alpha: isDark ? .12 : .08,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              ext,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: docColor,
                                letterSpacing: .5,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => _viewAttachment(file, isArabic),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: kGradMiddle.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.visibility_rounded,
                    size: 18,
                    color: kGradMiddle,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (isDeleting)
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Color(0xFFDC2626),
                  ),
                )
              else
                GestureDetector(
                  onTap: () =>
                      _confirmDelete(file.id!, file.fileName!, isArabic),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626).withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ── SHIMMER LOADING ───────────────────────────────────
  Widget _buildShimmer(bool isDark) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: 4,
      itemBuilder: (_, i) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          height: 72,
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white10
                : Colors.black.withValues(alpha: .04),
            borderRadius: BorderRadius.circular(14),
          ),
        );
      },
    );
  }
}

// ── Full-Screen Upload Overlay ──────────────────────────
class _UploadOverlay extends StatefulWidget {
  final bool isArabic;
  final bool isDark;

  const _UploadOverlay({required this.isArabic, required this.isDark});

  @override
  State<_UploadOverlay> createState() => _UploadOverlayState();
}

class _UploadOverlayState extends State<_UploadOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _scaleAnim = Tween<double>(
      begin: 0.95,
      end: 1.05,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    _pulseAnim = Tween<double>(
      begin: 0.4,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      builder: (context, opacity, child) {
        return Opacity(opacity: opacity, child: child);
      },
      child: Container(
        color: (widget.isDark ? Colors.black : Colors.white).withValues(
          alpha: 0.85,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Animated Upload Icon ──
              AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _scaleAnim.value,
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            kGradStart.withValues(
                              alpha: _pulseAnim.value * 0.15,
                            ),
                            kGradMiddle.withValues(
                              alpha: _pulseAnim.value * 0.20,
                            ),
                            kGradEnd.withValues(alpha: _pulseAnim.value * 0.15),
                          ],
                        ),
                        border: Border.all(
                          color: kGradMiddle.withValues(
                            alpha: _pulseAnim.value * 0.4,
                          ),
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.cloud_upload_rounded,
                        size: 40,
                        color: kGradMiddle,
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 24),

              // ── Progress Indicator ──
              SizedBox(
                width: 180,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    minHeight: 4,
                    backgroundColor: kGradMiddle.withValues(
                      alpha: widget.isDark ? 0.15 : 0.1,
                    ),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      kGradMiddle,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // ── Title ──
              Text(
                Translations.get(
                  'files.uploading',
                  widget.isArabic ? 'ar' : 'en',
                ),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                  letterSpacing: -0.3,
                ),
              ),

              const SizedBox(height: 8),

              // ── Subtitle ──
              Text(
                Translations.get(
                  'files.doNotClose',
                  widget.isArabic ? 'ar' : 'en',
                ),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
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
