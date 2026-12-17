import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/models/general_form_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/core/utils/api_failure_message.dart';
import 'package:smartfujairah/core/utils/secure_logger.dart';

class GeneralFormState {
  final bool isLoading;
  final bool isSubmitting;
  final bool isSuccess;
  final String? errorMessage;
  final GeneralFormResponse? formResponse;
  final Map<int, dynamic> fieldValues;

  // Store bytes, not temporary File paths.
  final Map<int, Uint8List> fileAttachments;
  final Map<int, String> fileNames;
  final List<Map<String, dynamic>> landCriteria;
  final int? selectedLandCriteriaId;

  const GeneralFormState({
    this.isLoading = false,
    this.isSubmitting = false,
    this.isSuccess = false,
    this.errorMessage,
    this.formResponse,
    this.fieldValues = const {},
    this.fileAttachments = const {},
    this.fileNames = const {},
    this.landCriteria = const [],
    this.selectedLandCriteriaId,
  });

  GeneralFormState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    bool? isSuccess,
    String? errorMessage,
    bool clearError = false,
    GeneralFormResponse? formResponse,
    Map<int, dynamic>? fieldValues,
    Map<int, Uint8List>? fileAttachments,
    Map<int, String>? fileNames,
    List<Map<String, dynamic>>? landCriteria,
    int? selectedLandCriteriaId,
    bool clearLandCriteriaSelection = false,
  }) {
    return GeneralFormState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSuccess: isSuccess ?? this.isSuccess,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      formResponse: formResponse ?? this.formResponse,
      fieldValues: fieldValues ?? this.fieldValues,
      fileAttachments: fileAttachments ?? this.fileAttachments,
      fileNames: fileNames ?? this.fileNames,
      landCriteria: landCriteria ?? this.landCriteria,
      selectedLandCriteriaId: clearLandCriteriaSelection
          ? null
          : selectedLandCriteriaId ?? this.selectedLandCriteriaId,
    );
  }
}

class GeneralFormNotifier extends StateNotifier<GeneralFormState> {
  GeneralFormNotifier() : super(const GeneralFormState());

  static const int _maxFileSize = 10 * 1024 * 1024;

  Future<void> fetchForm(String serviceId, {String languageCode = 'en'}) async {
    final isService9 = int.tryParse(serviceId.trim()) == 9;

    state = state.copyWith(
      isLoading: true,
      isSuccess: false,
      landCriteria: const [],
      clearLandCriteriaSelection: true,
      clearError: true,
    );

    try {
      final result = await Apis.getGeneralForm(serviceId);

      if (!mounted) return;

      if (result == null) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: Translations.get('form.loadFailed', languageCode),
        );
        return;
      }

      final response = GeneralFormResponse.fromJson(result);

      List<Map<String, dynamic>> criteria = [];

      if (isService9) {
        final loaded = await Apis.getLandCriteria();

        if (!mounted) return;

        if (loaded == null) {
          state = state.copyWith(
            isLoading: false,
            formResponse: response,
            errorMessage: Translations.get('form.loadFailed', languageCode),
          );
          return;
        }

        criteria = loaded;
      }

      state = state.copyWith(
        isLoading: false,
        formResponse: response,
        landCriteria: criteria,
        clearError: true,
      );
    } catch (error) {
      if (!mounted) return;

      secureLog('general_form.load_failed type=${error.runtimeType}');

      state = state.copyWith(
        isLoading: false,
        errorMessage: ApiFailureMessage.forError(
          error,
          languageCode: languageCode,
        ),
      );
    }
  }

  void setLandCriteria(int id) {
    final exists = state.landCriteria.any(
      (item) => int.tryParse(item['Id'].toString()) == id,
    );

    if (!exists) return;

    state = state.copyWith(selectedLandCriteriaId: id, clearError: true);
  }

  void setFieldValue(int fieldId, dynamic value) {
    final updatedValues = Map<int, dynamic>.from(state.fieldValues);

    updatedValues[fieldId] = value;

    state = state.copyWith(fieldValues: updatedValues, clearError: true);
  }

  Future<void> pickFile(int fieldId, {String languageCode = 'en'}) async {
    try {
      state = state.copyWith(clearError: true);

      final List<PlatformFile> result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
      );

      if (result.isEmpty) return;

      final PlatformFile selectedFile = result.first;

      // Get the selected file path.
      final filePath = selectedFile.path;

      if (filePath == null || filePath.isEmpty) {
        state = state.copyWith(
          errorMessage: Translations.get(
            'common.unexpectedError',
            languageCode,
          ),
        );
        return;
      }

      final file = File(filePath);

      if (!await file.exists()) {
        state = state.copyWith(
          errorMessage: Translations.get(
            'common.unexpectedError',
            languageCode,
          ),
        );
        return;
      }

      // Check before reading so oversized selections do not spike memory use.
      final fileStat = await file.stat();
      if (fileStat.size > _maxFileSize) {
        state = state.copyWith(
          errorMessage: Translations.get('form.fileTooLarge', languageCode),
        );
        return;
      }

      // Read the file into memory.
      final Uint8List bytes = await file.readAsBytes();

      // Check actual file size.
      if (bytes.length > _maxFileSize) {
        state = state.copyWith(
          errorMessage: Translations.get('form.fileTooLarge', languageCode),
        );
        return;
      }

      if (bytes.isEmpty) {
        state = state.copyWith(
          errorMessage: Translations.get(
            'common.unexpectedError',
            languageCode,
          ),
        );
        return;
      }

      final updatedFiles = Map<int, Uint8List>.from(state.fileAttachments);

      final updatedNames = Map<int, String>.from(state.fileNames);

      updatedFiles[fieldId] = bytes;
      updatedNames[fieldId] = selectedFile.name;

      state = state.copyWith(
        fileAttachments: updatedFiles,
        fileNames: updatedNames,
        clearError: true,
      );

      secureLog('general_form.file_selected bytes=${bytes.length}');
    } catch (error) {
      secureLog('general_form.file_select_failed type=${error.runtimeType}');

      state = state.copyWith(
        errorMessage: Translations.get('common.unexpectedError', languageCode),
      );
    }
  }

  void removeFile(int fieldId) {
    final updatedFiles = Map<int, Uint8List>.from(state.fileAttachments);

    final updatedNames = Map<int, String>.from(state.fileNames);

    updatedFiles.remove(fieldId);
    updatedNames.remove(fieldId);

    state = state.copyWith(
      fileAttachments: updatedFiles,
      fileNames: updatedNames,
      clearError: true,
    );
  }

  void setSubmitting(bool value) {
    state = state.copyWith(isSubmitting: value, clearError: value);
  }

  void setSubmissionSuccess(bool value) {
    state = state.copyWith(isSuccess: value, isSubmitting: false);
  }

  void setSubmissionError(String message) {
    state = state.copyWith(
      isSubmitting: false,
      isSuccess: false,
      errorMessage: message,
    );
  }

  void reset() {
    state = const GeneralFormState();
  }
}

final generalFormProvider =
    StateNotifierProvider.autoDispose<GeneralFormNotifier, GeneralFormState>(
      (ref) => GeneralFormNotifier(),
    );
