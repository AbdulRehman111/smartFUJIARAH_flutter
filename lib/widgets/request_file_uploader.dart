import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/network/apis_services.dart';

Future<bool> showAddRequestFilesSheet({
  required BuildContext context,
  required String requestRefNo,
  required bool isArabic,
}) async {
  return await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _AddRequestFilesSheet(
          requestRefNo: requestRefNo,
          isArabic: isArabic,
        ),
      ) ??
      false;
}

class _AddRequestFilesSheet extends StatefulWidget {
  final String requestRefNo;
  final bool isArabic;

  const _AddRequestFilesSheet({
    required this.requestRefNo,
    required this.isArabic,
  });

  @override
  State<_AddRequestFilesSheet> createState() => _AddRequestFilesSheetState();
}

class _AddRequestFilesSheetState extends State<_AddRequestFilesSheet> {
  static const int _maximumFileSize = 10 * 1024 * 1024;

  final List<PlatformFile> _selectedFiles = [];
  final Map<String, Uint8List> _fileBytes = {};
  bool _uploading = false;
  String? _errorMessage;

  Future<void> _pickFiles() async {
    try {
      final List<PlatformFile> result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
      );

      if (!mounted || result.isEmpty) return;

      final acceptedFiles = <PlatformFile>[];
      var rejectedCount = 0;

      for (final selectedFile in result) {
        try {
          final filePath = selectedFile.path;

          // Cannot access the selected file.
          if (filePath == null || filePath.isEmpty) {
            rejectedCount++;
            continue;
          }

          final file = File(filePath);

          if (!await file.exists()) {
            rejectedCount++;
            continue;
          }

          // Read the actual file bytes.
          final bytes = await file.readAsBytes();

          // Invalid or empty file.
          if (bytes.isEmpty) {
            rejectedCount++;
            continue;
          }

          // Maximum 10 MB.
          if (bytes.length > _maximumFileSize) {
            rejectedCount++;
            continue;
          }

          // Check duplicate based on file name + actual file size.
          final duplicate = _selectedFiles.any(
            (current) =>
                current.name == selectedFile.name &&
                _fileBytes[current.name]?.length == bytes.length,
          );

          if (!duplicate) {
            // PlatformFile no longer contains bytes in file_picker 13.1.0.
            // Store the bytes separately for uploading.
            _fileBytes[selectedFile.name] = bytes;

            acceptedFiles.add(selectedFile);
          }
        } catch (e) {
          debugPrint('Error processing file ${selectedFile.name}: $e');
          rejectedCount++;
        }
      }

      if (!mounted) return;

      setState(() {
        _selectedFiles.addAll(acceptedFiles);

        _errorMessage = rejectedCount > 0
            ? Translations.get(
                'files.ignoredInvalid',
                widget.isArabic ? 'ar' : 'en',
              ).replaceAll('{count}', '$rejectedCount')
            : null;
      });
    } catch (error, stackTrace) {
      debugPrint('❌ File picker error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _errorMessage = Translations.get(
          'files.unableToSelect',
          widget.isArabic ? 'ar' : 'en',
        );
      });
    }
  }

  Future<void> _uploadFiles() async {
    if (_uploading || _selectedFiles.isEmpty) return;

    setState(() {
      _uploading = true;
      _errorMessage = null;
    });

    try {
      final response = await Apis.addMoreFiles(
        requestRefNo: widget.requestRefNo,

        // Get bytes from our separate map.
        filesBytes: _selectedFiles
            .map((file) => _fileBytes[file.name]!)
            .toList(),

        fileNames: _selectedFiles.map((file) => file.name).toList(),

        customerFiles: "false",
      );

      if (!mounted) return;

      if (response['success'] == true) {
        Navigator.pop(context, true);
      } else {
        setState(() {
          _errorMessage =
              response['message']?.toString() ??
              Translations.get(
                'files.unableToUpload',
                widget.isArabic ? 'ar' : 'en',
              );
        });
      }
    } catch (error, stackTrace) {
      debugPrint('❌ File upload error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _errorMessage = Translations.get(
          'files.uploadError',
          widget.isArabic ? 'ar' : 'en',
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          _uploading = false;
        });
      }
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Directionality(
      textDirection: widget.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: BoxDecoration(
            color: isDark ? scheme.surfaceContainerHigh : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.onSurfaceVariant.withValues(alpha: .20),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 20),

              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [kGradStart, kGradMiddle, kGradEnd],
                      ),
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: kGradMiddle.withValues(alpha: .25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.cloud_upload_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          Translations.get(
                            'files.addMore',
                            widget.isArabic ? 'ar' : 'en',
                          ),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${Translations.get('report.reference', widget.isArabic ? 'ar' : 'en')}: '
                          '#${widget.requestRefNo}',
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              OutlinedButton.icon(
                onPressed: _uploading ? null : _pickFiles,
                icon: const Icon(Icons.add_rounded, size: 19),
                label: Text(
                  Translations.get(
                    'files.chooseFiles',
                    widget.isArabic ? 'ar' : 'en',
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  foregroundColor: kGradStart,
                  side: BorderSide(color: kGradStart.withValues(alpha: .30)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),

              if (_selectedFiles.isNotEmpty) ...[
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const BouncingScrollPhysics(),
                    itemCount: _selectedFiles.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final file = _selectedFiles[index];

                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: kGradStart.withValues(
                            alpha: isDark ? .10 : .05,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: kGradMiddle.withValues(alpha: .12),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: kGradMiddle.withValues(alpha: .10),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: const Icon(
                                Icons.description_rounded,
                                color: kGradMiddle,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    file.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _formatFileSize(
                                      _fileBytes[file.name]?.length ?? 0,
                                    ),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: _uploading
                                  ? null
                                  : () {
                                      setState(() {
                                        _selectedFiles.removeAt(index);
                                      });
                                    },
                              icon: const Icon(Icons.close_rounded, size: 18),
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],

              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: isDark ? .12 : .06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.red.withValues(alpha: .20),
                    ),
                  ),
                  child: Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.red.shade600,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _selectedFiles.isEmpty || _uploading
                      ? null
                      : _uploadFiles,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kGradMiddle,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: scheme.onSurfaceVariant.withValues(
                      alpha: .12,
                    ),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _uploading
                      ? const SizedBox(
                          width: 21,
                          height: 21,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.4,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.upload_rounded, size: 19),
                            const SizedBox(width: 8),
                            Text(
                              Translations.get(
                                'files.uploadFiles',
                                widget.isArabic ? 'ar' : 'en',
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

bool canUploadMoreFiles(String status) {
  const terminalStatuses = {'completed', 'cancelled', 'canceled', 'rejected'};

  return !terminalStatuses.contains(status.trim().toLowerCase());
}
