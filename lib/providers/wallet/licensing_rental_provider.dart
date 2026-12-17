import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/models/b_license_list_model.dart';
import 'package:smartfujairah/models/b_tenancy_list_model.dart';
import 'package:smartfujairah/network/apis_services.dart';

typedef _LicensingParams = ({String custId, String custType});
typedef _OwnershipParams = ({String custId, String custType});
typedef _RentalParams = ({String custId, String custType});

final licensingProvider = FutureProvider.family<List<BLicenseList>, _LicensingParams>((
  ref,
  params,
) async {
  debugPrint(
    '📄 [licensingProvider] called → custId=${params.custId} custType=${params.custType}',
  );

  final data = await Apis.getTradeLicenses(
    custID: params.custId,
    customerType: params.custType,
  );

  debugPrint('📄 [licensingProvider] raw data: $data');

  if (data == null) {
    debugPrint('📄 [licensingProvider] ❌ data is null → throwing');
    throw Exception(
      'Unable to load licenses. Please check your connection and retry.',
    );
  }

  final ok = data['IsSucsess'] == true || data['status'] == 'Success';
  debugPrint(
    '📄 [licensingProvider] IsSucsess=${data['IsSucsess']} status=${data['status']} ok=$ok',
  );

  if (!ok) {
    final msg = data['ErrorMessage'] as String?;
    debugPrint('📄 [licensingProvider] ❌ not ok → $msg');
    throw Exception(msg?.isNotEmpty == true ? msg : 'Failed to load licenses');
  }

  final details = data['LicenseDetails'] as List<dynamic>? ?? [];
  debugPrint('📄 [licensingProvider] LicenseDetails count: ${details.length}');

  final items = details
      .map((e) => BLicenseList.fromJson(e as Map<String, dynamic>))
      .toList();

  for (var i = 0; i < items.length; i++) {
    debugPrint(
      '📄 item[$i]: ${items[i].licenseNo} | ${items[i].businessNameEn}',
    );
  }

  return items;
});

// ─────────────────────────────────────────────────────────────
// Land Ownership Provider
// ─────────────────────────────────────────────────────────────

final landOwnershipProvider =
    FutureProvider.family<List<BOwnershipList>, _OwnershipParams>((
      ref,
      params,
    ) async {
      debugPrint(
        '🏠 [landOwnershipProvider] called → custId=${params.custId} custType=${params.custType}',
      );

      final data = await Apis.getPropertyDetails(
        custID: params.custId,
        customerType: params.custType,
      );

      debugPrint('🏠 [landOwnershipProvider] raw data: $data');

      if (data == null) {
        debugPrint('🏠 [landOwnershipProvider] ❌ data is null → throwing');
        throw Exception(
          'Unable to load properties. Please check your connection and retry.',
        );
      }

      final ok = data['IsSucsess'] == true || data['status'] == 'Success';
      debugPrint(
        '🏠 [landOwnershipProvider] IsSucsess=${data['IsSucsess']} status=${data['status']} ok=$ok',
      );

      if (!ok) {
        final msg = data['ErrorMessage'] as String?;
        debugPrint('🏠 [landOwnershipProvider] ❌ not ok → $msg');
        throw Exception(
          msg?.isNotEmpty == true ? msg : 'Failed to load properties',
        );
      }

      final details = data['OwnershipDetails'] as List<dynamic>? ?? [];
      debugPrint(
        '🏠 [landOwnershipProvider] OwnershipDetails count: ${details.length}',
      );

      final items = details
          .map((e) => BOwnershipList.fromJson(e as Map<String, dynamic>))
          .toList();

      for (var i = 0; i < items.length; i++) {
        debugPrint(
          '🏠 item[$i]: ${items[i].buildingName} | ${items[i].buildingNo} | ${items[i].manageRole}',
        );
      }

      return items;
    });

final rentalDetailsProvider =
    FutureProvider.family<List<BTenancyList>, _RentalParams>((
      ref,
      params,
    ) async {
      final data = await Apis.getRentalDetails(
        custID: params.custId,
        customerType: params.custType,
      );

      if (data == null) {
        throw Exception('No response from GetRentalDetails');
      }

      final ok =
          (data['IsSucsess'] == true) ||
          (data['status']?.toString().toLowerCase() == 'success');
      if (!ok) {
        final msg =
            data['ErrorMessage']?.toString() ??
            data['ErrorMessageAr']?.toString() ??
            'Request failed';
        throw Exception(msg);
      }

      final list = data['TenancyDetails'];
      if (list == null) throw Exception('TenancyDetails key missing');
      if (list is! List) throw Exception('TenancyDetails is not a list');

      return list
          .whereType<Map<String, dynamic>>()
          .map(BTenancyList.fromJson)
          .toList();
    });
