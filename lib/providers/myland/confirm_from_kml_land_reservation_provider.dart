import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/network/api_response_parser.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/widgets/common/bottom_sheet_response.dart';

class ReservationNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref ref;

  ReservationNotifier(this.ref) : super(const AsyncData(null));

  Future<void> submitRequest({
    required BuildContext context, // bottom sheet context
    required BuildContext parentContext, // screen context
    required String plotID,
    required String reserveStatus,
    required bool isSimulator,
    required String language,
    required String reservationCode,
    required WidgetRef ref,
    required Future<void> Function()? onSuccessRefresh,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final user = await UserPreferences.getUser();
    final isAr = language == 'ar';
    final lang = language.isNotEmpty ? language : 'en';

    await prefs.setString('plotID', plotID);
    await prefs.setString('reservestatus', reserveStatus);

    final confirmationMsg = Translations.get('land.confirmSubmitMsg', lang);
    final confirmationTitle = Translations.get('land.confirmRequest', lang);

    final confirmed = await DialogUtils.showCustomConfirmDialog(
      context: parentContext,
      message: confirmationMsg,
      title: confirmationTitle,
      ref: ref,
    );

    if (confirmed != true) return;

    /// Close bottom sheet AFTER confirmation
    if (context.mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }

    /// Check internet
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult == ConnectivityResult.none) {
      if (parentContext.mounted) {
        await showFailedBottomSheet(
          parentContext,
          message: Translations.get('common.noInternet', lang),
          isAr: isAr,
        );
      }
      return;
    }

    try {
      state = const AsyncLoading();

      /// SHOW LOADING BOTTOM SHEET
      if (parentContext.mounted) {
        showLoadingBottomSheet(parentContext, isAr);
      }

      /// ======================
      /// SIMULATOR FLOW
      /// ======================
      if (isSimulator) {
        await Future.delayed(const Duration(seconds: 2));

        // Close loading bottom sheet
        if (parentContext.mounted) {
          Navigator.of(parentContext, rootNavigator: true).pop();
        }

        if (parentContext.mounted) {
          await showSuccessBottomSheet(
            parentContext,
            message: isAr
                ? 'تم إرسال الطلب بنجاح (محاكي)'
                : 'Request submitted successfully (Simulator)',
            refNo: plotID,
            isAr: isAr,
          );
        }

        await Future.delayed(const Duration(milliseconds: 200));

        if (parentContext.mounted) {
          GoRouter.of(parentContext).pop();
        }

        state = const AsyncData(null);
        return;
      }

      /// ======================
      /// API CALL
      /// ======================
      final result = await Apis.callLRSReserveCodeProcessService(
        reservationCode,
        user!.encryptedUserID,
        reserveStatus,
        plotID,
      );

      /// Close loading bottom sheet
      if (parentContext.mounted) {
        Navigator.of(parentContext, rootNavigator: true).pop();
      }

      if (result.success) {
        if (!parentContext.mounted) return;

        // Show success bottom sheet
        await showSuccessBottomSheet(
          parentContext,
          message: isAr
              ? 'تم إرسال الطلب بنجاح'
              : 'Request submitted successfully',
          refNo: result.message.toString(),
          isAr: isAr,
        );

        // Refresh list
        if (onSuccessRefresh != null) {
          await onSuccessRefresh();
        }

        if (parentContext.mounted) {
          if (Navigator.of(parentContext).canPop()) {
            Navigator.of(parentContext).pop();
          }
        }
      } else {
        if (!parentContext.mounted) return;

        final message = ApiResponseParser.getStatusMessage(result.message);

        // Show error bottom sheet
        await showFailedBottomSheet(
          parentContext,
          message: message,
          isAr: isAr,
        );
      }

      state = const AsyncData(null);
    } catch (e) {
      /// Close loading bottom sheet on error
      if (parentContext.mounted) {
        Navigator.of(parentContext, rootNavigator: true).pop();
      }

      if (parentContext.mounted) {
        await showFailedBottomSheet(
          parentContext,
          message: Translations.get('common.unexpectedError', lang),
          isAr: isAr,
        );
      }

      state = AsyncError(e, StackTrace.current);
    }
  }
}

final reservationProvider =
    StateNotifierProvider<ReservationNotifier, AsyncValue<void>>(
      (ref) => ReservationNotifier(ref),
    );
