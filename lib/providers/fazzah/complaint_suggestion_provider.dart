import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_sound/public/flutter_sound_recorder.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/models/complaint_attachment.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/models/category_model.dart';
import 'package:smartfujairah/network/apis_services.dart';

/// =====================================================
/// STATE
/// =====================================================
class ReportIssueState {
  final bool submitting;
  final bool isReferenceMode;

  final bool loadingCategories;
  final bool loadingMainCategory;
  final bool loadingSubCategory;
  final bool loadingBranches;
  final bool loadingLocation;

  final double? lat;
  final double? lng;

  final String? selectedBranch;
  final String? selectedMainCategory;
  final String? selectedSubCategory;
  final String? selectedCategory;

  final List<ComplaintCategory> categories;
  final List<ComplaintMainCategory> mainCategories;
  final List<SubCategory> subCategories;
  final List<Branches> branches;

  final bool imageDone;
  final bool videoDone;
  final bool audioDone;
  final bool isRecording;

  final List<ComplaintAttachment> attachments;
  final String? otpCode;
  final int otpRemainingSeconds;
  final bool otpActive;
  final int otpAttempts;

  const ReportIssueState({
    this.submitting = false,
    this.isReferenceMode = false,
    this.loadingCategories = false,
    this.loadingMainCategory = false,
    this.loadingSubCategory = false,
    this.loadingBranches = false,
    this.loadingLocation = false,
    this.lat,
    this.lng,
    this.selectedBranch,
    this.selectedMainCategory,
    this.selectedSubCategory,
    this.selectedCategory,
    this.categories = const [],
    this.mainCategories = const [],
    this.subCategories = const [],
    this.branches = const [],
    this.imageDone = false,
    this.videoDone = false,
    this.audioDone = false,
    this.isRecording = false,
    this.attachments = const [],
    this.otpCode,
    this.otpRemainingSeconds = 0,
    this.otpActive = false,
    this.otpAttempts = 0,
  });

  ReportIssueState copyWith({
    bool? submitting,
    bool? isReferenceMode,
    bool? loadingCategories,
    bool? loadingMainCategory,
    bool? loadingSubCategory,
    bool? loadingBranches,
    bool? loadingLocation,
    double? lat,
    double? lng,
    String? selectedBranch,
    String? selectedMainCategory,
    String? selectedSubCategory,
    String? selectedCategory,
    List<ComplaintCategory>? categories,
    List<ComplaintMainCategory>? mainCategories,
    List<SubCategory>? subCategories,
    List<Branches>? branches,
    bool? imageDone,
    bool? videoDone,
    bool? audioDone,
    bool? isRecording,
    List<ComplaintAttachment>? attachments,
    String? otpCode,
    int? otpRemainingSeconds,
    bool? otpActive,
    int? otpAttempts,
  }) {
    return ReportIssueState(
      submitting: submitting ?? this.submitting,
      isReferenceMode: isReferenceMode ?? this.isReferenceMode,
      loadingCategories: loadingCategories ?? this.loadingCategories,
      loadingMainCategory: loadingMainCategory ?? this.loadingMainCategory,
      loadingSubCategory: loadingSubCategory ?? this.loadingSubCategory,
      loadingBranches: loadingBranches ?? this.loadingBranches,
      loadingLocation: loadingLocation ?? this.loadingLocation,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      selectedBranch: selectedBranch ?? this.selectedBranch,
      selectedMainCategory: selectedMainCategory ?? this.selectedMainCategory,
      selectedSubCategory: selectedSubCategory ?? this.selectedSubCategory,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      categories: categories ?? this.categories,
      mainCategories: mainCategories ?? this.mainCategories,
      subCategories: subCategories ?? this.subCategories,
      branches: branches ?? this.branches,
      imageDone: imageDone ?? this.imageDone,
      videoDone: videoDone ?? this.videoDone,
      audioDone: audioDone ?? this.audioDone,
      isRecording: isRecording ?? this.isRecording,
      attachments: attachments ?? this.attachments,

      // ✅ FIXED OTP
      otpCode: otpCode ?? this.otpCode,
      otpRemainingSeconds: otpRemainingSeconds ?? this.otpRemainingSeconds,
      otpActive: otpActive ?? this.otpActive,
      otpAttempts: otpAttempts ?? this.otpAttempts,
    );
  }
}

/// =====================================================
/// NOTIFIER
/// =====================================================
class ReportIssueNotifier extends StateNotifier<ReportIssueState> {
  ReportIssueNotifier() : super(const ReportIssueState());

  FlutterSoundRecorder? recorder;
  Timer? _otpTimer;
  // ---------------- MODE ----------------
  void toggleReferenceMode(bool value) {
    state = state.copyWith(
      isReferenceMode: value,
      selectedCategory: null,
      selectedMainCategory: null,
      selectedSubCategory: null,
      subCategories: [],
    );
  }

  void resetOtpAttempts() {
    state = state.copyWith(otpAttempts: 0);
  }

  void increaseOtpAttempts() {
    state = state.copyWith(otpAttempts: state.otpAttempts + 1);
  }

  void startOtpTimer() {
    _otpTimer?.cancel();

    const totalSeconds = 300;

    state = state.copyWith(otpRemainingSeconds: totalSeconds, otpActive: true);

    _otpTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final current = state.otpRemainingSeconds;

      if (current <= 1) {
        timer.cancel();

        state = state.copyWith(
          otpRemainingSeconds: 0,
          otpActive: false,
          otpCode: null,
        );
      } else {
        state = state.copyWith(otpRemainingSeconds: current - 1);
      }
    });
  }

  void stopOtpTimer() {
    _otpTimer?.cancel();
    state = state.copyWith(otpActive: false, otpRemainingSeconds: 0);
  }

  // ---------------- DROPDOWNS ----------------
  void setBranch(String? value) =>
      state = state.copyWith(selectedBranch: value);

  void setMainCategory(String? value) {
    state = state.copyWith(
      selectedMainCategory: value,
      selectedSubCategory: null,
      subCategories: [],
    );
    if (value != null) fetchSubCategories(value);
  }

  void setSubCategory(String? value) =>
      state = state.copyWith(selectedSubCategory: value);

  void setCategory(String? value) => state = state.copyWith(
    selectedCategory: value,
    selectedMainCategory: null,
    selectedSubCategory: null,
    subCategories: [],
  );

  // ---------------- LOCATION ----------------
  Future<void> fetchLocation() async {
    state = state.copyWith(loadingLocation: true);

    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        final pos = await Geolocator.getCurrentPosition();
        state = state.copyWith(lat: pos.latitude, lng: pos.longitude);
      }
    } finally {
      state = state.copyWith(loadingLocation: false);
    }
  }

  // ---------------- ATTACHMENTS ----------------
  // Future<void> captureImage(BuildContext context) async {
  //   final file = await ImagePicker().pickImage(
  //     source: ImageSource.camera,
  //     imageQuality: 30,
  //   );

  //   if (file == null) return;

  //   final bytes = await File(file.path).readAsBytes();
  //   final updated = [
  //     ...state.attachments,
  //     ComplaintAttachment(
  //       type: "0",
  //       file: base64Encode(bytes),
  //       fileName: file.path.split("/").last,
  //     ),
  //   ];

  //   state = state.copyWith(imageDone: true, attachments: updated);
  // }

  Future<void> captureImage(BuildContext context) async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.camera,
      imageQuality: 30,
    );

    if (file == null) return;

    final attachment = await createAttachment(File(file.path), "0");

    final updated = [...state.attachments, attachment];

    state = state.copyWith(imageDone: true, attachments: updated);
  }

  Future<void> captureVideo(BuildContext context) async {
    final video = await ImagePicker().pickVideo(source: ImageSource.camera);

    if (video == null) return;

    final attachment = await createAttachment(File(video.path), "1");

    final updated = [...state.attachments, attachment];

    state = state.copyWith(videoDone: true, attachments: updated);
  }

  Future<void> startRecording() async {
    await Permission.microphone.request();

    recorder ??= FlutterSoundRecorder();
    await recorder!.openRecorder();
    await recorder!.startRecorder(toFile: "audio.aac");

    state = state.copyWith(isRecording: true);
  }

  Future<void> fetchSubCategories(String mainId) async {
    state = state.copyWith(
      loadingSubCategory: true,
      subCategories: [],
      selectedSubCategory: null,
    );

    final list = await Apis.getSubCategoriesAPI(mainId);

    state = state.copyWith(loadingSubCategory: false, subCategories: list);
  }

  Future<bool> sendOtp(String mobile) async {
    try {
      stopOtpTimer();

      final res = await Apis.generatePinCodeFazzah(mobileNumber: mobile);

      if (res["success"] == true) {
        state = state.copyWith(
          otpCode: res["otp"],
          otpActive: true,
          otpRemainingSeconds: 300, // FIX
          otpAttempts: 0, // RESET ATTEMPTS
        );

        startOtpTimer();

        return true;
      }

      return false;
    } catch (e) {
      return false;
    }
  }

  bool verifyOtp(String inputOtp) {
    if (!state.otpActive) return false;
    if (state.otpRemainingSeconds <= 0) return false;
    if (state.otpCode == null) return false;

    final isCorrect = state.otpCode == inputOtp;

    if (isCorrect) {
      // reset everything on success
      state = state.copyWith(
        otpCode: null,
        otpActive: false,
        otpRemainingSeconds: 0,
        otpAttempts: 0,
      );
      return true;
    }

    final newAttempts = state.otpAttempts + 1;

    state = state.copyWith(otpAttempts: newAttempts);

    if (newAttempts >= 3) {
      state = state.copyWith(
        otpActive: false,
        otpRemainingSeconds: 0,
        otpCode: null,
      );
    }

    return false;
  }

  Future<void> checkCustomerByEID({
    required BuildContext context,
    required WidgetRef ref,
    required TextEditingController emiratesIdController,
    required TextEditingController mobController,
    required TextEditingController nameController,
    required bool clickStatus,
    required Function callbackProceed,
  }) async {
    try {
      final custEID = emiratesIdController.text.trim();
      final lang = Localizations.localeOf(context).languageCode;

      if (custEID.isEmpty) {
        callbackProceed();
        return;
      }

      final eidNoDash = custEID.replaceAll("-", "");

      if (!RegExp(r'^[0-9]+$').hasMatch(eidNoDash)) {
        DialogUtils.showError(
          context,
          lang == "ar"
              ? "صيغة رقم الهوية غير صحيحة"
              : "Invalid Emirates ID format",
        );
        return;
      }

      if (eidNoDash.length != 15) {
        DialogUtils.showError(
          context,
          lang == "ar"
              ? "رقم الهوية يجب أن يكون 15 خانة"
              : "Emirates ID must be exactly 15 digits",
        );
        return;
      }

      final data = await Apis.getCustomerByEID(custEID);

      if (data["IsSucsess"] == true) {
        final result = data["Results"][0];

        mobController.text = result["MobileNum"] ?? "";
        nameController.text = lang == "ar"
            ? result["Name_Ar"]
            : result["Name_En"];

        if (clickStatus) {
          DialogUtils.showSuccess(
            context,
            lang == "ar" ? "تم العثور على السجل" : "Record Found",
          );
        } else {
          callbackProceed();
        }
      } else {
        mobController.clear();
        nameController.clear();

        if (clickStatus) {
          DialogUtils.showError(
            context,
            lang == "ar" ? "لا توجد سجلات" : "No records found",
          );
        } else {
          callbackProceed();
        }
      }
    } catch (e) {
      DialogUtils.showError(context, e.toString());
    }
  }

  Future<void> stopRecording(BuildContext context) async {
    final path = await recorder?.stopRecorder();
    state = state.copyWith(isRecording: false);

    if (path == null) return;

    final attachment = await createAttachment(
      File(path),
      "2", // audio type code
    );

    final updated = [...state.attachments, attachment];

    state = state.copyWith(audioDone: true, attachments: updated);
  }

  // ---------------- SUBMIT ----------------

  Future<void> submitComplaint({
    required BuildContext context,
    required TextEditingController nameController,
    required TextEditingController mobController,
    required TextEditingController subjectController,
    required TextEditingController commentsController,
    required TextEditingController referenceController,
    required User? user,
    required List<ComplaintAttachment> attachments,
  }) async {
    state = state.copyWith(submitting: true);

    try {
      final lat = state.lat;
      final lng = state.lng;

      final requestData = {
        "name": nameController.text.trim(),
        "userId": "157",
        "complaintText": commentsController.text.trim(),
        "complaintSubject": subjectController.text.trim(),
        "phoneNumber": mobController.text.trim(),
        "filesdata": attachments.isNotEmpty
            ? attachments
                  .map(
                    (e) => {
                      "type": e.type,
                      "file": e.file,
                      "fileName": e.fileName,
                    },
                  )
                  .toList()
            : [],
        "refNo": state.isReferenceMode ? referenceController.text.trim() : "",
        "customerId": user?.id ?? "",
        "customerType": user?.customerType ?? "Customer",
        "maincategory": state.selectedMainCategory ?? "",
        "subcategory": state.selectedSubCategory ?? "",
        "location": (lat != null && lng != null)
            ? "https://www.google.com/maps?q=${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}"
            : "",
        "branch": state.selectedBranch ?? "",
        "categoryName": "",
      };

      // DEBUG: Print request payload
      debugPrint("========== SUBMIT COMPLAINT DEBUG ==========");
      debugPrint("Request payload:");

      // Avoid printing potentially large base64 file contents.
      final debugData = Map<String, dynamic>.from(requestData);
      final debugFiles = (debugData["filesdata"] as List).map((item) {
        final file = Map<String, dynamic>.from(item as Map);
        file["file"] = "<base64 omitted>";
        return file;
      }).toList();

      debugData["filesdata"] = debugFiles;
      debugPrint("$debugData", wrapWidth: 200);

      debugPrint("Attachments count: ${attachments.length}");
      debugPrint("User ID: ${user?.id}");
      debugPrint("Selected main category: ${state.selectedMainCategory}");
      debugPrint("Selected subcategory: ${state.selectedSubCategory}");

      final res = await Apis.submitComplaintApi(requestData);

      // DEBUG: Print response
      debugPrint("========== COMPLAINT API RESPONSE ==========");
      debugPrint("Response: $res");

      final success = res["success"] == true;
      final message = res["message"] ?? (success ? "Success" : "Failed");

      if (success) {
        DialogUtils.showSuccess(context, message);

        state = state.copyWith(
          attachments: [],
          imageDone: false,
          videoDone: false,
          audioDone: false,
        );
      } else {
        DialogUtils.showError(context, message.toString());
      }
    } catch (e, stackTrace) {
      debugPrint("========== COMPLAINT API ERROR ==========");
      debugPrint("Error: $e");

      if (e is DioException) {
        debugPrint("Request URL: ${e.requestOptions.uri}");
        debugPrint("HTTP Method: ${e.requestOptions.method}");
        debugPrint("Request Headers: ${e.requestOptions.headers}");
        debugPrint("Request Data: ${e.requestOptions.data}");
        debugPrint("Status Code: ${e.response?.statusCode}");
        debugPrint("Response Headers: ${e.response?.headers}");
        debugPrint("Response Body: ${e.response?.data}");
      }

      debugPrint("Stack trace: $stackTrace");

      DialogUtils.showError(context, e.toString());
    } finally {
      state = state.copyWith(submitting: false);
    }
  }

  Future<void> fetchCategories() async {
    state = state.copyWith(loadingCategories: true);

    try {
      final list = await Apis.fetchComplaintCategories();

      state = state.copyWith(categories: list, loadingCategories: false);
    } catch (e) {
      state = state.copyWith(loadingCategories: false);
    }
  }

  void resetForm() {
    state = const ReportIssueState();
  }

  Future<void> fetchMainCategories() async {
    state = state.copyWith(loadingMainCategory: true);

    try {
      final list = await Apis.fetchComplaintMainCategories();

      state = state.copyWith(mainCategories: list, loadingMainCategory: false);
    } catch (e) {
      state = state.copyWith(loadingMainCategory: false);
    }
  }

  Future<void> fetchBranches() async {
    state = state.copyWith(loadingBranches: true);

    try {
      final list = await Apis.fetchBranches();

      state = state.copyWith(branches: list, loadingBranches: false);
    } catch (e) {
      state = state.copyWith(loadingBranches: false);
    }
  }
}

/// =====================================================
/// PROVIDER
/// =====================================================
final reportIssueProvider =
    StateNotifierProvider<ReportIssueNotifier, ReportIssueState>(
      (ref) => ReportIssueNotifier(),
    );
