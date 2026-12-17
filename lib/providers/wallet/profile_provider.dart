import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/models/profile_model.dart';
import 'package:smartfujairah/models/company_profile_model.dart';
import 'package:smartfujairah/network/apis_services.dart';

class ProfileState {
  final ProfileDetails? profileDetails;
  final CompanyProfileDetails? companyDetails;
  final bool isLoading;
  final String? errorMessage;
  final bool lookupsLoaded;
  final String customerType;

  const ProfileState({
    this.profileDetails,
    this.companyDetails,
    this.isLoading = false,
    this.errorMessage,
    this.lookupsLoaded = false,
    this.customerType = 'Customer',
  });

  bool get hasError => errorMessage != null;
  bool get isCompany => customerType != 'Customer';

  ProfileState copyWith({
    ProfileDetails? profileDetails,
    CompanyProfileDetails? companyDetails,
    bool? isLoading,
    String? errorMessage,
    bool? lookupsLoaded,
    String? customerType,
    bool clearError = false,
    bool clearProfile = false,
    bool clearCompany = false,
  }) {
    return ProfileState(
      profileDetails: clearProfile
          ? null
          : (profileDetails ?? this.profileDetails),
      companyDetails: clearCompany
          ? null
          : (companyDetails ?? this.companyDetails),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      lookupsLoaded: lookupsLoaded ?? this.lookupsLoaded,
      customerType: customerType ?? this.customerType,
    );
  }
}

class ProfileNotifier extends StateNotifier<ProfileState> {
  ProfileNotifier() : super(const ProfileState());

  Future<void> fetchProfileDetails(
    String customerId,
    String customerType,
  ) async {
    debugPrint('📌 customerType received: "$customerType"'); // ← Add this

    state = state.copyWith(
      isLoading: true,
      clearError: true,
      customerType: customerType,
    );

    try {
      final response = await Apis.getProfileDetailsApi(
        customerId,
        customerType,
      );

      debugPrint(
        '📌 response data type: ${response['data'].runtimeType}',
      ); // ← Add this

      if (response['success'] == true && response['data'] != null) {
        if (customerType == 'Customer') {
          state = state.copyWith(
            profileDetails: response['data'] as ProfileDetails,
            isLoading: false,
            clearCompany: true,
          );
        } else {
          state = state.copyWith(
            companyDetails: response['data'] as CompanyProfileDetails,
            isLoading: false,
            clearProfile: true,
          );
        }
      } else {
        state = state.copyWith(
          errorMessage: response['message'] ?? 'Failed to load profile',
          isLoading: false,
        );
      }
    } catch (e) {
      debugPrint('❌ fetchProfileDetails error: $e');
      state = state.copyWith(errorMessage: e.toString(), isLoading: false);
    }
  }

  void clearProfile() {
    state = const ProfileState();
  }
}

final profileProvider = StateNotifierProvider<ProfileNotifier, ProfileState>((
  ref,
) {
  return ProfileNotifier();
});
