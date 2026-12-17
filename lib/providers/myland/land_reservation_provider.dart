import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/core/utils/common.dart';
import 'package:smartfujairah/models/plot_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/screens/webview/directions_web_view.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:smartfujairah/network/urls.dart';

/// State class for Land Reservation screen
class LandReservationState {
  final List<UserPlot> userPlots;
  final bool isLoadingPlots;
  final bool isLoadingReservation;
  final String? error;
  final bool showFamily;
  final String currentLanguage;
  final bool isCanceling;

  const LandReservationState({
    this.userPlots = const [],
    this.isLoadingPlots = false,
    this.isLoadingReservation = false,
    this.error,
    this.showFamily = false,
    this.currentLanguage = 'en',
    this.isCanceling = false,
  });

  LandReservationState copyWith({
    List<UserPlot>? userPlots,
    bool? isLoadingPlots,
    bool? isLoadingReservation,
    String? error,
    bool? showFamily,
    String? currentLanguage,
    bool? isCanceling,
    bool clearError = false,
    bool clearUserPlots = false,
  }) {
    return LandReservationState(
      userPlots: clearUserPlots ? [] : (userPlots ?? this.userPlots),
      isLoadingPlots: isLoadingPlots ?? this.isLoadingPlots,
      isLoadingReservation: isLoadingReservation ?? this.isLoadingReservation,
      error: clearError ? null : (error ?? this.error),
      showFamily: showFamily ?? this.showFamily,
      currentLanguage: currentLanguage ?? this.currentLanguage,
      isCanceling: isCanceling ?? this.isCanceling,
    );
  }
}

/// Notifier for Land Reservation screen
class LandReservationNotifier extends StateNotifier<LandReservationState> {
  final Ref ref;

  LandReservationNotifier(this.ref) : super(const LandReservationState()) {
    _loadInitialState();
  }

  /// Load initial state (language and user plots)
  Future<void> _loadInitialState() async {
    await loadLanguage();
    await loadUserPlots();
  }

  /// Load current language
  Future<void> loadLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final language = prefs.getString("app_language") ?? "en";
      state = state.copyWith(currentLanguage: language);
    } catch (e) {
      debugPrint("Error loading language: $e");
    }
  }

  /// Load user plots from API
  Future<void> loadUserPlots() async {
    state = state.copyWith(isLoadingPlots: true, clearError: true);

    try {
      final user = await UserPreferences.getUser();
      if (user == null) {
        state = state.copyWith(isLoadingPlots: false, error: "User not found");
        return;
      }

      final plots = await Apis.fetchUserPlots(
        user.encryptedUserID,
        state.currentLanguage,
      );
      state = state.copyWith(userPlots: plots, isLoadingPlots: false);

      debugPrint("Loaded ${plots.length} user plots");
    } catch (e) {
      debugPrint('Error loading plots: $e');
      state = state.copyWith(
        isLoadingPlots: false,
        error: "Failed to load reservation history",
      );
    }
  }

  /// Toggle family mode
  void toggleFamily() {
    state = state.copyWith(showFamily: !state.showFamily);
  }

  /// Get reservation from API
  Future<void> getReservationFromApi(
    String code,
    BuildContext context,
    bool useSimulator,
  ) async {
    state = state.copyWith(isLoadingReservation: true, clearError: true);

    try {
      final user = await UserPreferences.getUser();
      if (user == null) {
        state = state.copyWith(
          isLoadingReservation: false,
          error: "User not found",
        );
        // ignore: use_build_context_synchronously
        context.go('/login');
        return;
      }

      final languageState = ref.read(languageProvider);
      final langCode = languageState.languageCode;

      // DialogUtils.showInfo(context, state.showFamily ? "1" : "0");
      final result = await Apis.getLRSReserveCodeResultService(
        userLanguage: langCode,
        reserveCode: code,
        userId: user.encryptedUserID,
        username: user.username,
        isFamilyMode: state.showFamily ? "1" : "0",
        familyName: user.familyNameEn,
        familyNameAr: user.familyNameAr,
      );

      debugPrint("📩 Reservation API Response: $result");

      if (!context.mounted) {
        state = state.copyWith(isLoadingReservation: false);
        return;
      }

      if (result == null) {
        _showSnackBar(context, "No response from server. Please try again.");
        state = state.copyWith(isLoadingReservation: false);
        return;
      }

      final results = result["Results"]?.toString().toUpperCase() ?? "";
      final statusCode = result["StatusCode"]?.toString() ?? "";
      final statusMessage = result["StatusMessage"]?.toString() ?? "";
      final statusMessageAr = result["StatusMessageAr"]?.toString() ?? "";

      if (results != "SUCCESS") {
        if (statusCode == "ERR-00123") {
          await DialogUtils.showErrorDialog(
            context: context,
            title: "Duplicate Reservation",
            message: statusMessage.isNotEmpty
                ? statusMessage
                : "Multiple reservations with the same code are not allowed.",
            messageAr: statusMessageAr,
          );
        } else {
          await DialogUtils.showErrorDialog(
            context: context,
            title: "Request Failed",
            message: statusMessage.isNotEmpty
                ? statusMessage
                : "The reservation request could not be completed.",
            messageAr: statusMessageAr,
          );
        }
        state = state.copyWith(isLoadingReservation: false);
        return;
      }

      final reserveList = result["reserveList"] as List<dynamic>? ?? [];
      final kmlPath = result["kmlPath"]?.toString() ?? "";

      if (reserveList.isEmpty) {
        _showSnackBar(context, "Reservation code not found.");
        state = state.copyWith(isLoadingReservation: false);
        return;
      }

      // Navigate to KML map
      if (kmlPath.isNotEmpty) {
        navigateToKmlMap(
          context,
          '$KMLFilePathBaseURL/temp/$kmlPath',
          code,
          useSimulator,
        );
        // final kmlUrl = '$KMLFilePathBaseURL/temp/$kmlPath';

        // Use context to navigate - will be handled by UI
        state = state.copyWith(
          isLoadingReservation: false,
          // error: "MAP:$kmlUrl:$code", // Signal to UI to show map
        );
      } else {
        _showSnackBar(context, "No KML file available for this reservation.");
        state = state.copyWith(isLoadingReservation: false);
      }
    } catch (e, stack) {
      debugPrint("❌ Exception in getReservationFromApi: $e");
      debugPrint(stack.toString());

      if (context.mounted) {
        final langState = ref.read(languageProvider);
        _showSnackBar(
          context,
          Translations.get(
            'common.somethingWentWrong',
            langState.isRTL ? 'ar' : 'en',
          ),
        );
      }

      state = state.copyWith(isLoadingReservation: false, error: e.toString());
    }
  }

  Future<void> getReservationFromApiSimulator(
    String code,
    BuildContext context,
    bool useSimulator,
  ) async {
    state = state.copyWith(isLoadingReservation: true, clearError: true);

    try {
      final user = await UserPreferences.getUser();
      if (user == null) {
        state = state.copyWith(
          isLoadingReservation: false,
          error: "User not found",
        );
        return;
      }

      final languageState = ref.read(languageProvider);
      final langCode = languageState.languageCode;

      final result = await Apis.getLRSReserveCodeResultServiceSimulator(
        userLanguage: langCode,
        reserveCode: code,
        userId: user.encryptedUserID,
        username: user.username,
        isFamilyMode: state.showFamily ? "1" : "0",
        familyName: user.familyNameEn,
        familyNameAr: user.familyNameAr,
      );

      debugPrint("📩 Reservation API Response: $result");

      if (!context.mounted) {
        state = state.copyWith(isLoadingReservation: false);
        return;
      }

      if (result == null) {
        _showSnackBar(context, "No response from server. Please try again.");
        state = state.copyWith(isLoadingReservation: false);
        return;
      }

      final results = result["Results"]?.toString().toUpperCase() ?? "";
      final statusCode = result["StatusCode"]?.toString() ?? "";
      final statusMessage = result["StatusMessage"]?.toString() ?? "";
      final statusMessageAr = result["StatusMessageAr"]?.toString() ?? "";

      if (results != "SUCCESS") {
        if (statusCode == "ERR-00123") {
          await DialogUtils.showErrorDialog(
            context: context,
            title: "Duplicate Reservation",
            message: statusMessage.isNotEmpty
                ? statusMessage
                : "Multiple reservations with the same code are not allowed.",
            messageAr: statusMessageAr,
          );
        } else {
          await DialogUtils.showErrorDialog(
            context: context,
            title: "Request Failed",
            message: statusMessage.isNotEmpty
                ? statusMessage
                : "The reservation request could not be completed.",
            messageAr: statusMessageAr,
          );
        }
        state = state.copyWith(isLoadingReservation: false);
        return;
      }

      final reserveList = result["reserveList"] as List<dynamic>? ?? [];
      final kmlPath = result["kmlPath"]?.toString() ?? "";

      if (reserveList.isEmpty) {
        _showSnackBar(context, "Reservation code not found.");
        state = state.copyWith(isLoadingReservation: false);
        return;
      }

      // Navigate to KML map
      if (kmlPath.isNotEmpty) {
        navigateToKmlMap(
          context,
          '$KMLFilePathBaseURL/temp/$kmlPath',
          code,
          true,
        );
        // final kmlUrl = '$KMLFilePathBaseURL/temp/$kmlPath';

        // Use context to navigate - will be handled by UI
        state = state.copyWith(
          isLoadingReservation: false,
          // error: "MAP:$kmlUrl:$code", // Signal to UI to show map
        );
      } else {
        _showSnackBar(context, "No KML file available for this reservation.");
        state = state.copyWith(isLoadingReservation: false);
      }
    } catch (e, stack) {
      debugPrint("❌ Exception in getReservationFromApi: $e");
      debugPrint(stack.toString());
      _showSnackBar(context, "Something went wrong. Please try again later.");
      state = state.copyWith(
        isLoadingReservation: false,
        error: "Failed to fetch reservation: $e",
      );
    }
  }

  /// Cancel reservation

  Future<void> cancelReservation({
    required BuildContext context,
    required WidgetRef ref,
    required String plotID,
    required String reserveCode,
    required String username,
    required String password,
    required String userId,
  }) async {
    final languageNotifier = ref.read(languageProvider.notifier);
    final isArabic = state.currentLanguage == 'ar';

    // Prevent multiple simultaneous cancellations
    if (state.isCanceling) {
      if (context.mounted) {
        _showSnackBar(
          context,
          Translations.get('land.cancelInProgress', isArabic ? 'ar' : 'en'),
        );
      }
      return;
    }

    String confirmationTitle = Translations.get(
      'land.confirmation',
      isArabic ? 'ar' : 'en',
    );
    String confirmationMsg = Translations.get(
      'land.cancelReservationConfirm',
      isArabic ? 'ar' : 'en',
    );

    final confirmed = await DialogUtils.showCustomConfirmDialog(
      context: context,
      message: confirmationMsg,
      title: confirmationTitle,
      ref: ref,
    );
    if (confirmed != true) return;

    try {
      // Show loading state
      state = state.copyWith(isCanceling: true);

      // Call the API directly
      await Apis.callLRSCancelRequestService(
        username,
        password,
        userId,
        plotID,
        reserveCode,
      );

      // Remove cancelled plot from UI list
      final updatedPlots = state.userPlots
          .where((plot) => plot.plotId != plotID)
          .toList();
      state = state.copyWith(userPlots: updatedPlots);

      if (context.mounted) {
        _showSnackBar(
          context,
          Translations.get('land.cancelledSuccess', isArabic ? 'ar' : 'en'),
        );
      }
    } catch (e) {
      debugPrint('Error cancelling reservation: $e');
      if (context.mounted) {
        _showSnackBar(
          context,
          Translations.get('land.cancelFailed', isArabic ? 'ar' : 'en'),
        );
      }
    } finally {
      // Hide loading state
      state = state.copyWith(isCanceling: false);
    }
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// Submit purchase request
  Future<void> submitPurchaseRequest({
    required BuildContext context,
    required String plotID,
    required String reserveCode,
  }) async {
    final isArabic = state.currentLanguage == 'ar';
    String confirmationTitle = Translations.get(
      'land.confirmation',
      isArabic ? 'ar' : 'en',
    );
    String confirmationMsg = Translations.get(
      'land.submitRequestConfirm',
      isArabic ? 'ar' : 'en',
    );

    bool confirmed =
        await showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: Text(confirmationTitle),
            content: Text(confirmationMsg),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  Translations.get('common.cancel', isArabic ? 'ar' : 'en'),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(
                  Translations.get('common.yes', isArabic ? 'ar' : 'en'),
                ),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed) return;

    try {
      // Check internet connection
      var connectivityResult = await Connectivity().checkConnectivity();
      bool online = connectivityResult != ConnectivityResult.none;

      if (!online) {
        if (context.mounted) {
          _showSnackBar(context, "No internet connection");
        }
        return;
      }

      final user = await UserPreferences.getUser();
      if (user == null) return;

      await Apis.callLRSReserveCodeProcessService(
        reserveCode,

        user.encryptedUserID,
        'PURCHASEREQUEST',
        plotID,
      );

      if (context.mounted) {
        _showSnackBar(context, "Purchase request submitted successfully");
        // Reload plots
        await loadUserPlots();
      }
    } catch (e) {
      debugPrint("Error submitting request: $e");
      if (context.mounted) {
        _showSnackBar(context, "Failed to submit request");
      }
    }
  }

  /// Navigate to KML map
  // void navigateToKmlMap(BuildContext context, String kmlUrl, String code) {
  //   Navigator.push(
  //     context,
  //     MaterialPageRoute(
  //       builder: (_) => KmlMapScreen(
  //         kmlUrl: kmlUrl,
  //         reservationCode: code,
  //         simulator: false,
  //       ),
  //     ),
  //   );
  // }

  void navigateToKmlMap(
    BuildContext context,
    String kmlUrl,
    String code,
    bool useSimulator,
  ) {
    debugPrint(kmlUrl);
    context
        .push(
          '/kml-map',
          extra: {'kmlUrl': kmlUrl, 'code': code, 'simulator': useSimulator},
        )
        .then((_) => RouteTracker.popScreen());
  }

  /// Navigate to plot history
  void navigateToPlotHistory(BuildContext context, UserPlot plot) {
    final languageNotifier = ref.watch(languageProvider);
    final isArabic = languageNotifier.isRTL;

    context
        .push(
          '/myland/plot-history',
          extra: {'plotId': plot.plotId, 'isArabic': isArabic ? 'ar' : 'en'},
        )
        .then((_) => RouteTracker.popScreen());
  }

  /// Navigate to directions
  void navigateToDirections(BuildContext context, String coordinates) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Get Directions"),
        content: DirectionsButton(coordinatesString: coordinates),
      ),
    );
  }

  /// Refresh plots
  Future<void> refresh() async {
    await loadUserPlots();
  }

  Future<void> refreshPlots(String userId, String lang) async {
    try {
      state = state.copyWith(isLoadingPlots: true);

      final plots = await Apis.fetchUserPlots(userId, lang);

      state = state.copyWith(userPlots: plots, isLoadingPlots: false);
    } catch (e) {
      state = state.copyWith(isLoadingPlots: false);
    }
  }

  /// Clear error
  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

/// Provider for Land Reservation state
final landReservationProvider =
    StateNotifierProvider<LandReservationNotifier, LandReservationState>((ref) {
      return LandReservationNotifier(ref);
    });
