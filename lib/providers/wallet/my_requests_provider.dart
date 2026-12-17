import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartfujairah/models/my_request_model.dart';
import 'package:smartfujairah/network/apis_services.dart';

class MyRequestsParams {
  final String customerId;
  final int customerType;
  final String language;

  const MyRequestsParams({
    required this.customerId,
    required this.customerType,
    required this.language,
  });

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is MyRequestsParams &&
            customerId == other.customerId &&
            customerType == other.customerType &&
            language == other.language;
  }

  @override
  int get hashCode => Object.hash(customerId, customerType, language);
}

class MyRequestsState {
  final List<MyRequestModel> allRequests;
  final String searchQuery;
  final int selectedTabIndex;
  final DateTime? lastUpdated;

  const MyRequestsState({
    this.allRequests = const [],
    this.searchQuery = '',
    this.selectedTabIndex = 0,
    this.lastUpdated,
  });

  MyRequestsState copyWith({
    List<MyRequestModel>? allRequests,
    String? searchQuery,
    int? selectedTabIndex,
    DateTime? lastUpdated,
  }) {
    return MyRequestsState(
      allRequests: allRequests ?? this.allRequests,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedTabIndex: selectedTabIndex ?? this.selectedTabIndex,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  List<MyRequestModel> get filteredRequests {
    final query = searchQuery.trim().toLowerCase();
    if (query.isEmpty) return allRequests;

    return allRequests.where((request) {
      return request.referenceNo.toLowerCase().contains(query) ||
          request.serviceName.toLowerCase().contains(query) ||
          request.status.toLowerCase().contains(query);
    }).toList();
  }

  List<MyRequestModel> get pendingRequests {
    const pendingStatuses = {
      'pending',
      'forwarded',
      'forwarded to user',
      'draft',
      'approvalpending',
      'approval pending',
      'تم الحفظ',
    };

    return filteredRequests.where((request) {
      return pendingStatuses.contains(request.status.trim().toLowerCase());
    }).toList();
  }

  List<MyRequestModel> get completedRequests {
    const completedStatuses = {
      'completed',
      'cancelled',
      'canceled',
      'rejected',
    };

    return filteredRequests.where((request) {
      return completedStatuses.contains(request.status.trim().toLowerCase());
    }).toList();
  }
}

class MyRequestsNotifier extends StateNotifier<MyRequestsState> {
  MyRequestsNotifier() : super(const MyRequestsState());

  void updateSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void changeTab(int index) {
    state = state.copyWith(selectedTabIndex: index);
  }

  void refreshRequests(List<MyRequestModel> requests) {
    state = state.copyWith(
      allRequests: List<MyRequestModel>.unmodifiable(requests),
      lastUpdated: DateTime.now(),
    );
  }

  void clearSearch() {
    state = state.copyWith(searchQuery: '');
  }

  void clear() {
    state = const MyRequestsState();
  }
}

final myRequestsProvider =
    StateNotifierProvider<MyRequestsNotifier, MyRequestsState>(
      (ref) => MyRequestsNotifier(),
    );

final fetchMyRequestsDataProvider =
    FutureProvider.family<List<MyRequestModel>, MyRequestsParams>((
      ref,
      params,
    ) async {
      try {
        final requests = await Apis.fetchMyRequests(
          customerId: params.customerId,
          custType: params.customerType,
          lang: params.language,
        );

        debugPrint('MY REQUESTS: fetch completed; count=${requests.length}');

        return List<MyRequestModel>.unmodifiable(requests);
      } catch (e, stackTrace) {
        debugPrint('MY REQUESTS API ERROR: $e');
        debugPrintStack(stackTrace: stackTrace);
        rethrow;
      }
    });
