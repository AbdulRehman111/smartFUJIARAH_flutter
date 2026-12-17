import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/network/apis_services.dart';

class ApiService {
  // Wrap static Apis calls so we can inject/test easily via Riverpod
  Future<dynamic> getLoginStatus(String customerID) async {
    return await Apis.getLoginStatusApi(customerID: customerID);
  }

  Future<dynamic> getCategoryList(String userType, String languageCode) async {
    return await Apis.getCategoryList(languageCode);
  }

  Future<bool> updateLoginStatus({
    required String customerID,
    required String deviceID,
    required bool loginStatus,
  }) async {
    return await Apis.updateLoginStatusApi(
      customerID: customerID,
      deviceID: deviceID,
      loginStatus: loginStatus,
    );
  }

  // Add other wrapped API methods as needed
}

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());
