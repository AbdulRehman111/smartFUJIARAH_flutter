import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';

final landOwnershipProvider =
    AsyncNotifierProvider<LandOwnershipController, List<dynamic>>(
      LandOwnershipController.new,
    );

class LandOwnershipController extends AsyncNotifier<List<dynamic>> {
  late String userId;
  late String customerType;

  /// called when provider is first created
  @override
  Future<List<dynamic>> build() async {
    // listen to language change automatically
    ref.listen(languageProvider, (_, _) {
      reload();
    });

    return [];
  }

  /// init with params
  Future<void> init({
    required String userIdParam,
    required String customerTypeParam,
  }) async {
    userId = userIdParam;
    customerType = customerTypeParam;

    await load();
  }

  /// API CALL
  Future<void> load() async {
    state = const AsyncLoading();

    try {
      final languageState = ref.read(languageProvider);
      final langCode = languageState.languageCode;

      final toggledCustType = customerType == '1' ? 0 : 1;

      final result = await Apis.fetchLandOwnership(
        customerId: userId,
        custType: toggledCustType,
        lang: langCode,
      );

      state = AsyncData(result);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  /// reload (used when language changes)
  Future<void> reload() async {
    await load();
  }

  /// pull-to-refresh
  Future<void> refresh() async {
    await load();
  }
}
