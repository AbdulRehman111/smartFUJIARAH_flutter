import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/network/apis_services.dart';

/// Provider for encrypting customer ID
/// Usage: ref.read(encryptCustomerIdProvider(custId).future)
final encryptCustomerIdProvider = FutureProvider.family<String?, String>((
  ref,
  custId,
) async {
  return Apis.encryptCustomerId(custId);
});
