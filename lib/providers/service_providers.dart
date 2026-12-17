import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/utils/cache_manager.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/models/category_model.dart';
import 'package:smartfujairah/models/my_request_model.dart';
import 'package:smartfujairah/models/response_model.dart';
import 'package:smartfujairah/models/user_model.dart';

// Small parameter classes for typed families
class LoginRequest {
  final String username;
  final String password;
  final bool isCustomer;
  LoginRequest({
    required this.username,
    required this.password,
    this.isCustomer = true,
  });
}

class UpdateLoginParams {
  final String customerID;
  final String deviceID;
  final bool loginStatus;
  UpdateLoginParams({
    required this.customerID,
    required this.deviceID,
    required this.loginStatus,
  });
}

class CategoryParams {
  final String userType;
  final String languageCode;
  CategoryParams({required this.userType, required this.languageCode});
}

class ServiceListParams {
  final int packageId;
  final String languageCode;
  ServiceListParams({required this.packageId, required this.languageCode});
}

class OtpParams {
  final String userId;
  final String mobileNo;
  final String email;
  final String customerType;
  OtpParams({
    required this.userId,
    required this.mobileNo,
    required this.email,
    required this.customerType,
  });
}

class VerifyOtpParams {
  final String userId;
  final String otp;
  final String customerType;
  VerifyOtpParams({
    required this.userId,
    required this.otp,
    required this.customerType,
  });
}

class FetchRequestsParams {
  final String customerId;
  final int custType;
  final String lang;
  FetchRequestsParams({
    required this.customerId,
    required this.custType,
    required this.lang,
  });
}

class CheckCustomerBlockParams {
  final String customerId;
  final String licenseNo;
  final String customerType;
  final String msg;

  CheckCustomerBlockParams({
    required this.customerId,
    required this.licenseNo,
    required this.customerType,
    required this.msg,
  });
}

class BlockCheckResponse {
  final bool isBlocked;
  final String message;

  BlockCheckResponse({required this.isBlocked, required this.message});
}

// Providers
final loginUserProvider = FutureProvider.family<User?, LoginRequest>((
  ref,
  req,
) async {
  return Apis.loginUser(req.username, req.password, req.isCustomer);
});

final updateLoginStatusProvider =
    FutureProvider.family<bool, UpdateLoginParams>((ref, params) async {
      return Apis.updateLoginStatusApi(
        customerID: params.customerID,
        deviceID: params.deviceID,
        loginStatus: params.loginStatus,
      );
    });

final getCategoryListProvider =
    FutureProvider.family<List<Category>, CategoryParams>((ref, params) async {
      return Apis.getCategoryList(params.languageCode);
    });

final getServiceListProvider =
    FutureProvider.family<List<dynamic>, ServiceListParams>((
      ref,
      params,
    ) async {
      final key = CacheKeys.serviceList(params.packageId, params.languageCode);

      final cache = CacheManager();

      try {
        debugPrint("🌐 Loading services API package=${params.packageId}");

        final result = await Apis.getServiceList(
          params.packageId,
          params.languageCode,
        );

        // Save API response
        await cache.saveCachedData(key, result);

        debugPrint("✅ Services API loaded ${result.length}");

        return result;
      } catch (e) {
        debugPrint("⚠️ Service API failed: $e");

        // Offline fallback
        final cached = await cache.getCachedData<List<dynamic>>(key);

        if (cached != null) {
          debugPrint("📦 Loaded services from cache ${cached.length}");

          return cached;
        }

        rethrow;
      }
    });
final sendOtpProvider = FutureProvider.family<bool, OtpParams>((
  ref,
  params,
) async {
  return Apis.sendOtpApi(
    userId: params.userId,
    mobileNo: params.mobileNo,
    email: params.email,
    customerType: params.customerType,
  );
});

final verifyOtpProvider = FutureProvider.family<bool, VerifyOtpParams>((
  ref,
  params,
) async {
  return Apis.verifyOtpApi(
    userId: params.userId,
    otp: params.otp,
    customerType: params.customerType,
  );
});

final suggestProjectsProvider = FutureProvider.family<List<dynamic>, String>((
  ref,
  deviceId,
) async {
  return Apis.getSuggestProjectsIdeas(deviceID: deviceId);
});

final suggestProjectByIdProvider = FutureProvider.family<List<dynamic>, String>(
  (ref, projectId) async {
    return Apis.getSuggestProjectsById(projectId: projectId);
  },
);

final submitProjectRatingProvider =
    FutureProvider.family<bool, Map<String, String>>((ref, payload) async {
      // payload: {projectId, ratingValue, deviceId}
      return Apis.createSuggestedProjectRating(
        projectId: payload['projectId'] ?? '',
        ratingValue: payload['ratingValue'] ?? '0',
        deviceId: payload['deviceId'] ?? '',
      );
    });

final submitProjectCommentProvider =
    FutureProvider.family<CommentResponse, Map<String, String>>((
      ref,
      payload,
    ) async {
      // payload: {projectId, comment, userFullName, deviceId}
      return Apis.createSuggestedProjectComments(
        projectId: payload['projectId'] ?? '',
        comment: payload['comment'] ?? '',
        userFullName: payload['userFullName'] ?? '',
        deviceId: payload['deviceId'] ?? '',
      );
    });

final fetchMyRequestsProvider =
    FutureProvider.family<List<MyRequestModel>, FetchRequestsParams>((
      ref,
      p,
    ) async {
      //debugPrint("🔄 [PROVIDER] fetchMyRequestsProvider called with customerId=${p.customerId}");
      final result = await Apis.fetchMyRequests(
        customerId: p.customerId,
        custType: p.custType,
        lang: p.lang,
      );
      //debugPrint("🔄 [PROVIDER] fetchMyRequestsProvider returning ${result.length} items");
      return result ?? [];
    });
final checkCustomerBlockProvider =
    FutureProvider.family<BlockCheckResponse, CheckCustomerBlockParams>((
      ref,
      params,
    ) async {
      return Apis.checkCustomerBlockForService(
        customerId: params.customerId,
        licenseNo: params.licenseNo,
        customerType: params.customerType,
        msg: params.msg,
      );
    });
// Pattern: add more providers following the same structure for other Apis.* methods.
