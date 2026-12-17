import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/core/utils/api_failure_message.dart';

/// Service detail state
class ServiceDetailState {
  final Map<String, dynamic>? service;
  final bool isLoading;
  final String? error;

  const ServiceDetailState({this.service, this.isLoading = false, this.error});

  ServiceDetailState copyWith({
    Map<String, dynamic>? service,
    bool? isLoading,
    String? error,
  }) {
    return ServiceDetailState(
      service: service ?? this.service,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// Service detail notifier
class ServiceDetailNotifier extends StateNotifier<ServiceDetailState> {
  ServiceDetailNotifier() : super(const ServiceDetailState());

  /// Load service details from API
  Future<void> loadServiceDetails({
    required String serviceId,
    required String lang,
    required String customerType,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final service = await Apis.getServiceDetails(
        serviceId,
        lang,
        customerType,
        '', // serviceURL - not used in the API
      );

      if (service != null) {
        state = state.copyWith(service: service, isLoading: false);
      } else {
        state = state.copyWith(
          isLoading: false,
          error: ApiFailureMessage.forStatusCode(null, languageCode: lang),
        );
      }
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: ApiFailureMessage.forError(error, languageCode: lang),
      );
    }
  }

  /// Load service from map data (fallback for cached/passive data)
  void loadServiceFromData(Map<String, dynamic> serviceData) {
    state = state.copyWith(service: serviceData, isLoading: false, error: null);
  }

  /// Clear current service details
  void clear() {
    state = const ServiceDetailState();
  }

  /// Get procedure steps
  List<dynamic> getProcedureSteps() {
    return (state.service?['ProcedureStep'] as List<dynamic>?) ?? [];
  }

  /// Get payment modes
  List<dynamic> getPaymentModes() {
    return (state.service?['PaymentMode'] as List<dynamic>?) ?? [];
  }

  /// Get service rules
  List<dynamic> getServiceRules() {
    return (state.service?['ServiceRules'] as List<dynamic>?) ?? [];
  }

  /// Get service link
  String getServiceLink() {
    return state.service?['ServiceLink'] ?? '';
  }

  /// Get service name
  String getServiceName(String languageCode) {
    if (state.service == null) return '';
    return languageCode == 'ar'
        ? state.service!['NameAr'] ?? state.service!['Name'] ?? ''
        : state.service!['NameEn'] ?? state.service!['Name'] ?? '';
  }

  /// Get service description
  String getServiceDescription(String languageCode) {
    if (state.service == null) return '';
    return languageCode == 'ar'
        ? state.service!['DescriptionAr'] ??
              state.service!['Description'] ??
              'لا يوجد وصف متاح'
        : state.service!['DescriptionEn'] ??
              state.service!['Description'] ??
              'No description available';
  }

  /// Get service ID
  String getServiceId() {
    final id = state.service?['Id'] ?? state.service?['ServiceID'];
    return id?.toString() ?? '';
  }
}

/// Service detail provider
final serviceDetailProvider =
    StateNotifierProvider<ServiceDetailNotifier, ServiceDetailState>(
      (ref) => ServiceDetailNotifier(),
    );
