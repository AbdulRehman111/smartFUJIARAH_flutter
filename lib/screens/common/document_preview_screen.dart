import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:file_saver/file_saver.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cross_file/cross_file.dart';

import 'package:smartfujairah/widgets/loading_overlay.dart';

import '../../core/translations/translations.dart';

class DocumentPreviewScreen extends StatefulWidget {
  final Uint8List bytes;
  final String fileName;
  final String mimeType;

  const DocumentPreviewScreen({
    super.key,
    required this.bytes,
    required this.fileName,
    required this.mimeType,
  });

  @override
  State<DocumentPreviewScreen> createState() => _DocumentPreviewScreenState();
}

class _DocumentPreviewScreenState extends State<DocumentPreviewScreen> {
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isSharing = false;

  bool get _isPdf =>
      widget.mimeType.toLowerCase().contains('pdf') ||
      widget.fileName.toLowerCase().endsWith('.pdf');

  bool get _isImage {
    final type = widget.mimeType.toLowerCase();
    final name = widget.fileName.toLowerCase();

    return type.startsWith('image/') ||
        name.endsWith('.jpg') ||
        name.endsWith('.jpeg') ||
        name.endsWith('.png') ||
        name.endsWith('.webp') ||
        name.endsWith('.gif');
  }

  String get _safeFileName {
    final original = widget.fileName.trim();

    final name = original.split(RegExp(r'[/\\]')).last;

    final sanitized = name.replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_');

    return sanitized.isEmpty ? 'document' : sanitized;
  }

  String get _fileExtension {
    final name = _safeFileName;
    final index = name.lastIndexOf('.');

    if (index > 0 && index < name.length - 1) {
      return name.substring(index + 1).toLowerCase();
    }

    final mime = widget.mimeType.toLowerCase();

    const mimeExtensions = {
      'application/pdf': 'pdf',
      'image/jpeg': 'jpg',
      'image/jpg': 'jpg',
      'image/png': 'png',
      'image/webp': 'webp',
      'image/gif': 'gif',
      'application/msword': 'doc',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document':
          'docx',
      'application/vnd.ms-excel': 'xls',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet':
          'xlsx',
      'application/vnd.ms-powerpoint': 'ppt',
      'application/vnd.openxmlformats-officedocument.presentationml.presentation':
          'pptx',
      'text/plain': 'txt',
      'text/csv': 'csv',
    };

    return mimeExtensions[mime] ?? 'bin';
  }

  String get _fileNameWithoutExtension {
    final name = _safeFileName;
    final extension = _fileExtension;

    if (name.toLowerCase().endsWith('.$extension')) {
      return name.substring(0, name.length - extension.length - 1);
    }

    return name;
  }

  String get _effectiveMimeType {
    if (widget.mimeType.trim().isNotEmpty) {
      return widget.mimeType.trim();
    }

    const extensionMimeTypes = {
      'pdf': 'application/pdf',
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
      'gif': 'image/gif',
      'doc': 'application/msword',
      'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xls': 'application/vnd.ms-excel',
      'xlsx':
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'txt': 'text/plain',
      'csv': 'text/csv',
    };

    return extensionMimeTypes[_fileExtension] ?? 'application/octet-stream';
  }

  void _hideLoader() {
    if (!mounted || !_isLoading) return;

    setState(() => _isLoading = false);
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  // ------------------------------------------------------------
  // DOWNLOAD DOCUMENT
  // ------------------------------------------------------------

  Future<void> _saveDocument() async {
    if (_isSaving || widget.bytes.isEmpty) return;

    setState(() => _isSaving = true);

    try {
      final savedPath = await FileSaver.instance.saveAs(
        name: _fileNameWithoutExtension,
        bytes: widget.bytes,
        fileExtension: _fileExtension,
        mimeType: MimeType.custom,
        customMimeType: _effectiveMimeType,
        dialogTitle: 'Save document',
      );

      if (!mounted) return;

      if (savedPath != null && savedPath.isNotEmpty) {
        _showMessage('Document saved successfully.');
      }
    } catch (e) {
      debugPrint('Document save failed: $e');

      _showMessage('Unable to save document. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  // ------------------------------------------------------------
  // SHARE DOCUMENT
  // ------------------------------------------------------------

  Future<void> _shareDocument() async {
    if (_isSharing || widget.bytes.isEmpty) return;

    setState(() => _isSharing = true);

    try {
      final fileName = _safeFileName;

      await SharePlus.instance.share(
        ShareParams(
          title: fileName,
          files: [
            XFile.fromData(
              widget.bytes,
              name: fileName,
              mimeType: _effectiveMimeType,
            ),
          ],
          fileNameOverrides: [fileName],
        ),
      );
    } catch (e) {
      debugPrint('Document sharing failed: $e');

      _showMessage('Unable to share document. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: const Color(0xFFF1F3F6),

          appBar: AppBar(
            backgroundColor: const Color(0xFF12315B),
            foregroundColor: Colors.white,
            elevation: 0,

            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Document Preview',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                Text(
                  _safeFileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),

            actions: [
              // Download
              IconButton(
                tooltip: 'Download document',
                onPressed: _isSaving || widget.bytes.isEmpty
                    ? null
                    : _saveDocument,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.download_outlined),
              ),

              // Share
              IconButton(
                tooltip: 'Share document',
                onPressed: _isSharing || widget.bytes.isEmpty
                    ? null
                    : _shareDocument,
                icon: _isSharing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.share_outlined),
              ),

              const SizedBox(width: 4),
            ],
          ),

          body: _buildContent(),
        ),

        // Smart Fujairah loading overlay.
        if (_isLoading)
          Positioned.fill(
            child: LoadingOverlayWidget(
              title: Translations.get('home.municipality', 'en'),
              subtitle: 'Preparing document preview...',
              blur: true,
            ),
          ),
      ],
    );
  }

  // ------------------------------------------------------------
  // DOCUMENT CONTENT
  // ------------------------------------------------------------

  Widget _buildContent() {
    if (widget.bytes.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _hideLoader();
      });

      return const Center(child: Text('Document is empty'));
    }

    // PDF PREVIEW
    if (_isPdf) {
      return PdfViewer.data(
        widget.bytes,
        sourceName:
            '${_safeFileName}_${widget.bytes.length}_${widget.bytes.hashCode}',
        params: PdfViewerParams(
          onDocumentChanged: (document) {
            _hideLoader();
          },
        ),
      );
    }

    // IMAGE PREVIEW
    if (_isImage) {
      return Container(
        color: const Color(0xFFE9EDF2),
        width: double.infinity,
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 6,
          child: Center(
            child: Image.memory(
              widget.bytes,
              fit: BoxFit.contain,
              frameBuilder: (context, child, frame, loadedSynchronously) {
                if (loadedSynchronously || frame != null) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _hideLoader();
                  });
                }

                return child;
              },
              errorBuilder: (_, error, stackTrace) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _hideLoader();
                });

                return const Icon(
                  Icons.broken_image_outlined,
                  size: 64,
                  color: Colors.grey,
                );
              },
            ),
          ),
        ),
      );
    }

    // UNSUPPORTED FORMAT
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _hideLoader();
    });

    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Preview is not available for this file format. '
          'You can download or share the original document.',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
