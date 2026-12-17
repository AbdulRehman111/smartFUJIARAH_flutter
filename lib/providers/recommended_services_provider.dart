import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/home_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';

final recommendedServicesProvider = FutureProvider<List<dynamic>>((ref) async {
  // Replace with your actual values (from auth/user state)
  final user = ref.watch(userProvider);
  final customerId = user?.id;
  final custType = int.tryParse(user?.customerTypeInt ?? '');
  final lang = ref.watch(languageProvider).isRTL;

  // The Home route can remain mounted briefly while logout/navigation settles.
  // Never request recommendations with null identity values during that time.
  if (customerId == null || customerId.isEmpty || custType == null) {
    return const [];
  }

  return Apis.fetchRecommendedServices(
    customerId: customerId.toString(),
    custType: custType,
    lang: lang ? 'ar=AE' : 'en=GB',
  );
});
