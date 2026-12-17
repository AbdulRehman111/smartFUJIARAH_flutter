import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/models/plot_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class UploadFileScreen extends ConsumerStatefulWidget {
  final UserPlot plot;
  final String currentLanguage;
  final String userID;

  const UploadFileScreen({
    super.key,
    required this.plot,
    this.currentLanguage = 'en',
    required this.userID,
  });

  @override
  ConsumerState<UploadFileScreen> createState() => _UploadFileScreenState();
}

class _UploadFileScreenState extends ConsumerState<UploadFileScreen> {
  PlatformFile? selectedFile;
  List<Map<String, String>> uploadHistory = [];
  bool isLoading = true;
  bool isUploading = false;

  bool get _isAr => widget.currentLanguage == 'ar';

  @override
  void initState() {
    super.initState();
    _fetchUploadHistory();
  }

  Future<void> _fetchUploadHistory() async {
    try {
      final history = await Apis.getUserUploadFileHistoryRaw(
        widget.userID,
        widget.plot.plotId ?? '',
      );
      if (!mounted) return;
      setState(() {
        uploadHistory = history;
        isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching upload history: $e");
      if (!mounted) return;
      setState(() => isLoading = false);
    }
  }

  Future<void> _pickFile() async {
    final List<PlatformFile> result = await FilePicker.pickFiles();

    if (result.isNotEmpty && mounted) {
      setState(() {
        selectedFile = result.first;
      });
    }
  }

  void _uploadFile() {
    if (selectedFile == null) return;
    final t = ref.read(languageProvider.notifier);

    final now = DateTime.now();
    setState(() {
      isUploading = true;
    });

    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      setState(() {
        uploadHistory.insert(0, {
          'fileName': selectedFile!.name,
          'uploadDate': DateFormat('yyyy-MM-dd HH:mm:ss').format(now),
        });
        selectedFile = null;
        isUploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Colors.white,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(t.t('uploadFile.uploadSuccess')),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 2),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.read(languageProvider.notifier);

    return Directionality(
      textDirection: _isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('uploadFile.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('uploadFile.category'),
              icon: Icons.cloud_upload_rounded,
              isArabic: _isAr,
              bottomWaveColor: scheme.surface,
              onBack: () => Navigator.pop(context),
            ),

            Expanded(
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                children: [
                  // Plot info card
                  _buildPlotInfoCard(t, scheme, isDark),
                  const SizedBox(height: 16),

                  // File picker card
                  _buildFilePickerCard(t, scheme, isDark),
                  const SizedBox(height: 20),

                  // Upload history section
                  _buildSectionHeader(t, scheme, isDark),
                  const SizedBox(height: 12),

                  if (isLoading)
                    _buildLoading(t, scheme)
                  else if (uploadHistory.isEmpty)
                    _buildEmpty(t, scheme)
                  else
                    ...uploadHistory.asMap().entries.map(
                      (entry) => _buildHistoryCard(
                        entry.key,
                        entry.value,
                        t,
                        scheme,
                        isDark,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlotInfoCard(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kGradStart, kGradMiddle, kGradEnd],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.landscape_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.t('uploadFile.plotDocuments'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${t.t('uploadFile.plotId')}: ${widget.plot.plotId ?? '-'}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: .55),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: .20)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.folder_rounded, size: 13, color: Colors.white),
                const SizedBox(width: 5),
                Text(
                  '${uploadHistory.length}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilePickerCard(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final hasFile = selectedFile != null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: hasFile
              ? kGradMiddle.withValues(alpha: .3)
              : scheme.outlineVariant.withValues(alpha: isDark ? .3 : .5),
          width: hasFile ? 1.5 : 1,
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        children: [
          // Drop zone area
          InkWell(
            onTap: _pickFile,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28),
              decoration: BoxDecoration(
                color: hasFile
                    ? kGradMiddle.withValues(alpha: isDark ? .08 : .04)
                    : scheme.surfaceContainerHighest.withValues(
                        alpha: isDark ? .3 : .5,
                      ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: hasFile
                      ? kGradMiddle.withValues(alpha: .2)
                      : scheme.outlineVariant.withValues(alpha: .3),
                  style: hasFile ? BorderStyle.solid : BorderStyle.none,
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: hasFile
                          ? kGradMiddle.withValues(alpha: .12)
                          : scheme.onSurfaceVariant.withValues(alpha: .08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      hasFile
                          ? Icons.description_rounded
                          : Icons.cloud_upload_rounded,
                      color: hasFile ? kGradMiddle : scheme.onSurfaceVariant,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (hasFile) ...[
                    Text(
                      selectedFile!.name,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatFileSize(File(selectedFile!.path!).lengthSync()),
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ] else ...[
                    Text(
                      t.t('uploadFile.tapToSelect'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t.t('uploadFile.supportedFormats'),
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  label: t.t('uploadFile.browse'),
                  icon: Icons.folder_open_rounded,
                  onTap: _pickFile,
                  scheme: scheme,
                  isDark: isDark,
                  isOutlined: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: _buildActionButton(
                  label: isUploading
                      ? t.t('uploadFile.uploading')
                      : t.t('uploadFile.uploadNow'),
                  icon: isUploading
                      ? Icons.hourglass_top_rounded
                      : Icons.cloud_upload_rounded,
                  onTap: hasFile && !isUploading ? _uploadFile : null,
                  scheme: scheme,
                  isDark: isDark,
                  isOutlined: false,
                  isDisabled: !hasFile || isUploading,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required VoidCallback? onTap,
    required ColorScheme scheme,
    required bool isDark,
    required bool isOutlined,
    bool isDisabled = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isDisabled ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            gradient: isOutlined || isDisabled
                ? null
                : const LinearGradient(
                    colors: [kGradStart, kGradMiddle, kGradEnd],
                  ),
            color: isDisabled
                ? scheme.onSurfaceVariant.withValues(alpha: .08)
                : isOutlined
                ? Colors.transparent
                : null,
            borderRadius: BorderRadius.circular(14),
            border: isOutlined
                ? Border.all(color: scheme.outlineVariant.withValues(alpha: .5))
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: isDisabled
                    ? scheme.onSurfaceVariant.withValues(alpha: .4)
                    : isOutlined
                    ? scheme.onSurface
                    : Colors.white,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isDisabled
                      ? scheme.onSurfaceVariant.withValues(alpha: .4)
                      : isOutlined
                      ? scheme.onSurface
                      : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: kGradMiddle.withValues(alpha: isDark ? .12 : .08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.history_rounded,
            color: kGradMiddle,
            size: 18,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            t.t('uploadFile.uploadHistory'),
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
        ),
        if (!isLoading)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: kGradMiddle.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${uploadHistory.length}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: kGradMiddle,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHistoryCard(
    int index,
    Map<String, String> item,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final fileName = item['fileName'] ?? '';
    final uploadDate = item['uploadDate'] ?? '';
    final extension = fileName.contains('.')
        ? fileName.split('.').last.toUpperCase()
        : 'FILE';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Row(
        children: [
          // File type badge
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _getFileColor(extension)
                  .withValues(alpha: isDark ? .15 : .08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                extension.length > 4 ? extension.substring(0, 4) : extension,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: _getFileColor(extension),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // File info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      uploadDate,
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Status
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: isDark ? .15 : .08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_rounded,
              size: 14,
              color: Colors.green.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading(LanguageNotifier t, ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Center(
        child: Column(
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kGradMiddle.withValues(alpha: .08),
              ),
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(
                  color: kGradMiddle,
                  strokeWidth: 2.5,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              t.t('uploadFile.loading'),
              style: TextStyle(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(LanguageNotifier t, ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Center(
        child: Column(
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kGradMiddle.withValues(alpha: .08),
              ),
              child: const Icon(
                Icons.folder_off_rounded,
                size: 40,
                color: kGradMiddle,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t.t('uploadFile.noFiles'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                t.t('uploadFile.noFilesHint'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getFileColor(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return Colors.red;
      case 'doc':
      case 'docx':
        return Colors.blue;
      case 'xls':
      case 'xlsx':
        return Colors.green;
      case 'jpg':
      case 'jpeg':
      case 'png':
        return Colors.orange;
      default:
        return kGradMiddle;
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
