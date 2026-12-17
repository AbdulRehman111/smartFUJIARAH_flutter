import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/models/complaint.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';

final tabIndexProvider = StateProvider<int>((ref) => 0);
final complaintsProvider = FutureProvider.autoDispose<List<Complaint>>((
  ref,
) async {
  final user = await UserPreferences.getUser();
  if (user == null) return [];

  final result = await Apis.fetchMyComplaintsApi(
    custID: user.id,
    customerType: user.customerType,
  );

  return result ?? [];
});
