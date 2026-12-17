import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:smartfujairah/models/crm_file_model.dart';
import 'package:smartfujairah/network/apis_services.dart';

// ── State ────────────────────────────────────────────────
class CrmFilesState {
  final List<CrmFileModel> files;
  final bool isLoading;
  final String? error;
  final Set<int> deletingIds;
  final Set<String> uploadingSubjects;
  final int? downloadingFileId;
  final Uint8List? downloadedBytes;
  final String? downloadedFileName;
  final String? downloadError;

  const CrmFilesState({
    this.files = const [],
    this.isLoading = false,
    this.error,
    this.deletingIds = const {},
    this.uploadingSubjects = const {},
    this.downloadingFileId,
    this.downloadedBytes,
    this.downloadedFileName,
    this.downloadError,
  });

  List<CrmFileModel> get uploadedFiles =>
      files.where((f) => f.hasFile).toList();

  List<CrmFileModel> get missingFiles =>
      files.where((f) => !f.hasFile).toList();

  CrmFilesState copyWith({
    List<CrmFileModel>? files,
    bool? isLoading,
    String? error,
    Set<int>? deletingIds,
    Set<String>? uploadingSubjects,
    int? downloadingFileId,
    Uint8List? downloadedBytes,
    String? downloadedFileName,
    String? downloadError,
    bool clearDownload = false,
    bool clearError = false,
    bool clearDownloadError = false,
  }) {
    return CrmFilesState(
      files: files ?? this.files,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      deletingIds: deletingIds ?? this.deletingIds,
      uploadingSubjects: uploadingSubjects ?? this.uploadingSubjects,
      downloadingFileId: clearDownload
          ? null
          : (downloadingFileId ?? this.downloadingFileId),
      downloadedBytes: clearDownload
          ? null
          : (downloadedBytes ?? this.downloadedBytes),
      downloadedFileName: clearDownload
          ? null
          : (downloadedFileName ?? this.downloadedFileName),
      downloadError: clearDownloadError
          ? null
          : (downloadError ?? this.downloadError),
    );
  }
}

class FileSizeException implements Exception {
  final String message;
  const FileSizeException(this.message);

  @override
  String toString() => message;
}

// ── Notifier ─────────────────────────────────────────────
class CrmFilesNotifier extends StateNotifier<CrmFilesState> {
  CrmFilesNotifier() : super(const CrmFilesState());

  String _customerId = '';
  String _customerType = '';

  void init({required String customerId, required String customerType}) {
    _customerId = customerId;
    _customerType = customerType;
    fetchFiles();
  }

  // ── Fetch Files ──
  Future<void> fetchFiles() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final list = await Apis.getCrmFiles(
        customerId: _customerId,
        customerType: _customerType,
      );
      state = state.copyWith(files: list, isLoading: false);
    } catch (e) {
      debugPrint("❌ fetchFiles error: $e");
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  // ── Delete File ──
  Future<bool> deleteFile(int fileId) async {
    state = state.copyWith(deletingIds: {...state.deletingIds, fileId});
    try {
      final success = await Apis.deleteCrmFile(
        fileId: fileId,
        customerType: _customerType,
      );

      final updatedDeleting = {...state.deletingIds}..remove(fileId);
      state = state.copyWith(deletingIds: updatedDeleting);

      if (success) await fetchFiles();
      return success;
    } catch (e) {
      debugPrint("❌ deleteFile error: $e");
      final updatedDeleting = {...state.deletingIds}..remove(fileId);
      state = state.copyWith(deletingIds: updatedDeleting);
      return false;
    }
  }

  // ── Upload File ──
  Future<bool> uploadFile({
    required String subject,
    required Uint8List fileBytes,
    required String fileName,
  }) async {
    state = state.copyWith(
      uploadingSubjects: {...state.uploadingSubjects, subject},
    );
    try {
      final result = await Apis.uploadCrmFile(
        customerId: _customerId,
        customerType: _customerType,
        fileType: subject,
        fileBytes: fileBytes,
        fileName: fileName,
      );
      final success = result['success'] == true;

      final updatedUploading = {...state.uploadingSubjects}..remove(subject);
      state = state.copyWith(uploadingSubjects: updatedUploading);

      if (success) await fetchFiles();
      return success;
    } catch (e) {
      debugPrint("❌ uploadFile error: $e");
      final updatedUploading = {...state.uploadingSubjects}..remove(subject);
      state = state.copyWith(uploadingSubjects: updatedUploading);
      return false;
    }
  }

  // ── Download File (for preview) ──
  Future<bool> downloadFile(CrmFileModel file) async {
    if (file.path == null || file.fileName == null) return false;

    state = state.copyWith(
      downloadingFileId: file.id,
      clearDownloadError: true,
    );

    try {
      final bytes = await Apis.downloadCrmFile(file.path!);

      if (bytes == null) {
        state = CrmFilesState(
          files: state.files,
          isLoading: state.isLoading,
          error: state.error,
          deletingIds: state.deletingIds,
          uploadingSubjects: state.uploadingSubjects,
          downloadingFileId: null,
          downloadedBytes: null,
          downloadedFileName: null,
          downloadError: 'Failed to download file',
        );
        return false;
      }

      state = CrmFilesState(
        files: state.files,
        isLoading: state.isLoading,
        error: state.error,
        deletingIds: state.deletingIds,
        uploadingSubjects: state.uploadingSubjects,
        downloadingFileId: null,
        downloadedBytes: bytes,
        downloadedFileName: file.fileName,
        downloadError: null,
      );
      return true;
    } catch (e) {
      debugPrint("❌ downloadFile error: $e");
      state = CrmFilesState(
        files: state.files,
        isLoading: state.isLoading,
        error: state.error,
        deletingIds: state.deletingIds,
        uploadingSubjects: state.uploadingSubjects,
        downloadingFileId: null,
        downloadedBytes: null,
        downloadedFileName: null,
        downloadError: e.toString(),
      );
      return false;
    }
  }

  // ── Clear downloaded file from state ──
  void clearDownload() {
    state = state.copyWith(clearDownload: true, clearDownloadError: true);
  }

  // ── Pick file for upload ──

  Future<({Uint8List bytes, String name})?> pickFile({
    required String subject,
  }) async {
    final isFamilyBook = subject.toUpperCase() == 'FB';

    final allowedExtensions = isFamilyBook
        ? ['pdf', 'doc', 'docx']
        : ['jpeg', 'jpg', 'png', 'gif', 'bmp', 'pdf', 'docx'];

    try {
      final List<PlatformFile> result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: allowedExtensions,
      );

      if (result.isEmpty) return null;

      final picked = result.first;

      // file_picker 13.1.0 does not provide picked.bytes.
      // Read the selected file directly from its path.
      if (picked.path == null || picked.path!.isEmpty) {
        debugPrint('❌ Selected file path is unavailable');
        return null;
      }

      final file = File(picked.path!);

      if (!await file.exists()) {
        debugPrint('❌ Selected file does not exist');
        return null;
      }

      final Uint8List fileBytes = await file.readAsBytes();

      if (fileBytes.isEmpty) {
        debugPrint('❌ Selected file is empty');
        return null;
      }

      // ── 2MB size validation ──
      const maxSizeBytes = 2 * 1024 * 1024; // 2MB

      if (fileBytes.lengthInBytes > maxSizeBytes) {
        final sizeMB = (fileBytes.lengthInBytes / (1024 * 1024))
            .toStringAsFixed(1);

        throw FileSizeException('File size ($sizeMB MB) exceeds the 2MB limit');
      }

      return (bytes: fileBytes, name: picked.name);
    } on FileSizeException {
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('❌ pickFile error: $e');
      debugPrintStack(stackTrace: stackTrace);
      return null;
    }
  }

  // ── Pick & Upload in one go ──
  Future<bool> pickAndUploadFile({required String subject}) async {
    final picked = await pickFile(subject: subject);
    if (picked == null) return false;

    return uploadFile(
      subject: subject,
      fileBytes: picked.bytes,
      fileName: picked.name,
    );
  }

  // ── Open file externally ──
  Future<bool> openFileExternally(Uint8List bytes, String fileName) async {
    try {
      final dir = await getTemporaryDirectory();
      final filePath = '${dir.path}/$fileName';
      await File(filePath).writeAsBytes(bytes);
      await OpenFilex.open(filePath);
      return true;
    } catch (e) {
      debugPrint('❌ Open file error: $e');
      return false;
    }
  }

  // ── Helper: Check if file is an image ──
  static bool isImageFile(String? fileName) {
    if (fileName == null) return false;
    final ext = getExtension(fileName).toLowerCase();
    return ['jpg', 'jpeg', 'png', 'gif', 'bmp'].contains(ext);
  }

  static String getExtension(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot == -1) return '';
    return fileName.substring(dot + 1);
  }
}

// ── Provider ─────────────────────────────────────────────
final crmFilesProvider = StateNotifierProvider<CrmFilesNotifier, CrmFilesState>(
  (ref) {
    return CrmFilesNotifier();
  },
);
