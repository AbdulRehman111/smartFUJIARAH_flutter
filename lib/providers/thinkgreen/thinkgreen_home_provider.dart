import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/core/translations/translations.dart';

import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';
import 'package:smartfujairah/models/manjami_model.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/services/get_current_location.dart';

class ThinkGreenState {
  final bool loading;
  final bool isConnected;
  final bool hasError;
  final String errorMessage;

  final User? user;
  final ManjamiBinResponse? binResponse;

  final int participants;
  final double recycledKg;
  final double monthlyIncrease;
  final double totalContributions;

  const ThinkGreenState({
    this.loading = false,
    this.isConnected = true,
    this.hasError = false,
    this.errorMessage = '',
    this.user,
    this.binResponse,
    this.participants = 0,
    this.recycledKg = 0,
    this.monthlyIncrease = 0,
    this.totalContributions = 0,
  });

  ThinkGreenState copyWith({
    bool? loading,
    bool? isConnected,
    bool? hasError,
    String? errorMessage,
    User? user,
    ManjamiBinResponse? binResponse,
    int? participants,
    double? recycledKg,
    double? monthlyIncrease,
    double? totalContributions,
  }) {
    return ThinkGreenState(
      loading: loading ?? this.loading,
      isConnected: isConnected ?? this.isConnected,
      hasError: hasError ?? this.hasError,
      errorMessage: errorMessage ?? this.errorMessage,
      user: user ?? this.user,
      binResponse: binResponse ?? this.binResponse,
      participants: participants ?? this.participants,
      recycledKg: recycledKg ?? this.recycledKg,
      monthlyIncrease: monthlyIncrease ?? this.monthlyIncrease,
      totalContributions: totalContributions ?? this.totalContributions,
    );
  }
}

class ThinkGreenController extends StateNotifier<ThinkGreenState> {
  ThinkGreenController(this.ref) : super(const ThinkGreenState());

  final Ref ref;

  // ================= INIT =================
  Future<void> init() async {
    await checkConnectivity();
    await loadUser();
  }

  // ================= CONNECTIVITY =================
  Future<void> checkConnectivity() async {
    try {
      final result = await Connectivity().checkConnectivity();
      final isConnected =
          result.isNotEmpty && result.first != ConnectivityResult.none;

      state = state.copyWith(isConnected: isConnected);
    } catch (_) {
      state = state.copyWith(isConnected: false);
    }
  }

  // ================= USER =================
  Future<void> loadUser() async {
    state = state.copyWith(loading: true, hasError: false, errorMessage: '');

    try {
      final user = await UserPreferences.getUser();

      if (user == null) {
        await loadStats();
        state = state.copyWith(loading: false);
        return;
      }

      state = state.copyWith(user: user);

      await loadBinData();
    } catch (e) {
      state = state.copyWith(
        loading: false,
        hasError: true,
        errorMessage: e.toString(),
      );
    }
  }

  // ================= OIL COLLECTION REQUEST =================
  Future<void> requestForOilCollection({
    required String reqID,
    required bool isArabic,
    required BuildContext context,
  }) async {
    final languageNotifier = ref.read(languageProvider.notifier);
    final language = ref.read(languageProvider.notifier);
    final user = state.user;
    final binResponse = state.binResponse;

    if (binResponse == null) return;

    final customerRole = binResponse.loginRole;

    if (user == null) {
      RouteTracker.currentScreenName = "LoginScreen";
      context.push('/login');
      return;
    }

    if (customerRole != "Hotels") {
      DialogUtils.showErrorDialog(
        message: language.t("manjami.showMsgNotAllowed"),
        context: context,
        title: 'smartFUJAIRAH',
      );
      return;
    }

    try {
      final userName = isArabic ? user.fullNameAr : user.fullNameEn;

      final customerID = user.idn;
      final customerMobile = user.mobile;
      final deviceId = await getAppDeviceId();
      final position = await getCurrentLocation();

      if (position == null) {
        DialogUtils.showErrorDialog(
          message: Translations.get('location.error', isArabic ? 'ar' : 'en'),
          context: context,
          title: 'smartFUJAIRAH',
        );
        return;
      }

      final cordinateX = position.latitude.toString();
      final cordinateY = position.longitude.toString();

      final requestType = (reqID == '3' || reqID == '5' || reqID == '7')
          ? '4'
          : '3';

      late final String compaignType;
      if (reqID == '3' || reqID == '4') {
        compaignType = 'Collection Request from $userName';
      } else if (reqID == '6') {
        compaignType = 'Requests for Bags from $userName';
      } else if (reqID == '5') {
        compaignType = 'Installation Request from $userName';
      } else {
        compaignType = 'Request for Cleaning from $userName';
      }

      final confirmed = await DialogUtils.showConfirmation(
        context,
        languageNotifier.t("common.confirmText"),
      );

      if (confirmed != true) return;

      final result = await Apis.submitCollectionRequest(
        deviceId: deviceId,
        locationX: cordinateX,
        locationY: cordinateY,
        quantity: compaignType,
        picturePath: '',
        customerId: customerID,
        customerName: userName,
        customerMobile: customerMobile,
        customerType: customerRole.toString(),
        wasteType: requestType,
        requestId: reqID,
      );

      debugPrint("Oil Request Result: $result");

      if (result == null) {
        DialogUtils.showErrorDialog(
          message: Translations.get(
            'incident.noServerResponse',
            isArabic ? 'ar' : 'en',
          ),
          context: context,
          title: 'smartFUJAIRAH',
        );
        return;
      }

      final isSuccess = result['IsSucsess'] ?? false;
      final requestNumber = result['Result'];
      final errorMessage = result['ErrorMessage'];

      if (isSuccess) {
        DialogUtils.showSuccess(
          context,
          Translations.get(
            'incident.submitSuccess',
            isArabic ? 'ar' : 'en',
          ).replaceAll('{id}', '$requestNumber'),
        );
      } else {
        DialogUtils.showErrorDialog(
          message:
              errorMessage ??
              Translations.get('incident.submitFailed', isArabic ? 'ar' : 'en'),
          context: context,
          title: 'smartFUJAIRAH',
        );
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  // ================= BIN DATA =================
  Future<void> loadBinData() async {
    final user = state.user;
    if (user == null) return;

    try {
      final response = await Apis.getManjamiBinDetails(
        customerType: user.customerType,
        encryptedUserId: user.encryptedUserID,
      );

      debugPrint("Success: ${response.isSuccess}");
      debugPrint("Abdul inspectorID response: ${response.inspectorID}");

      state = state.copyWith(binResponse: response);

      await loadStats();
    } catch (e, stack) {
      debugPrint("❌ loadBinData error: $e");
      debugPrintStack(stackTrace: stack);

      state = state.copyWith(hasError: true, errorMessage: e.toString());
    } finally {
      state = state.copyWith(loading: false);
    }
  }

  // ================= STATS =================
  Future<void> loadStats() async {
    try {
      final result = await Apis.getCountsMain(role: '2');

      if (result == null || result['IsSucsess'] != true) return;

      dynamic data = result['data'] ?? result;
      if (data is String) {
        data = jsonDecode(data);
      }

      if (data is! Map<String, dynamic>) return;

      final typeListRaw = data['TypeList'];
      final typeList = typeListRaw is Map
          ? Map<String, dynamic>.from(typeListRaw)
          : <String, dynamic>{};

      final contributors = _asList(typeList['ContributorsDetailsType']);
      final wasteData = _asList(typeList['ContributorsDetailsTypeWaste']);
      final monthData = _asMonthList(
        typeList['ContributorsDetailsTypeMonthWise'],
      );

      final participants = contributors.fold<int>(0, (sum, item) {
        if (item is! Map) return sum;
        return sum + _parseDouble(item['TotalRequests']).round();
      });

      final totalContributions = _parseDouble(typeList['TotalContributions']);
      final recycledKg = totalContributions > 0
          ? totalContributions
          : wasteData.fold<double>(0, (sum, item) {
              if (item is! Map) return sum;
              return sum + _parseDouble(item['Quantity']);
            });

      final monthlyIncrease = _calculateMonthlyIncrease(monthData);

      state = state.copyWith(
        participants: participants > 0 ? participants : contributors.length,
        recycledKg: recycledKg,
        totalContributions: totalContributions > 0
            ? totalContributions
            : recycledKg,
        monthlyIncrease: monthlyIncrease,
      );
    } catch (e) {
      debugPrint("ThinkGreen stats load error: $e");
    }
  }

  List<dynamic> _asList(dynamic value) {
    if (value == null) return [];
    if (value is List) return value;
    return [value];
  }

  List<dynamic> _asMonthList(dynamic value) {
    if (value is Map) {
      return _asList(value['MonthWiseList']);
    }
    return _asList(value);
  }

  double _parseDouble(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0;
  }

  double _calculateMonthlyIncrease(List<dynamic> monthData) {
    if (monthData.length < 2) return 0;

    final currentMonth = monthData.last;
    final previousMonth = monthData[monthData.length - 2];
    if (currentMonth is! Map || previousMonth is! Map) return 0;

    final current = _parseDouble(currentMonth['Quantity']);
    final previous = _parseDouble(previousMonth['Quantity']);

    if (previous == 0) return current > 0 ? 100 : 0;
    return ((current - previous) / previous) * 100;
  }

  // ================= REFRESH =================
  Future<void> refresh() async {
    await checkConnectivity();
    if (!state.isConnected) return;
    await loadUser();
  }
}

final thinkGreenProvider =
    StateNotifierProvider<ThinkGreenController, ThinkGreenState>((ref) {
      final controller = ThinkGreenController(ref);

      // ✅ FIX: run AFTER provider is ready
      controller.init();

      return controller;
    });
