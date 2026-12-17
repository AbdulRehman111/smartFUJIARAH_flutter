import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/models/inspector/inspector_manjami_model.dart';

import 'package:smartfujairah/network/apis_services.dart';

final inspectorManjamiProvider =
    StateNotifierProvider<ManjamiNotifier, InspectorManjamiState>(
      (ref) => ManjamiNotifier(),
    );

class ManjamiNotifier extends StateNotifier<InspectorManjamiState> {
  ManjamiNotifier() : super(InspectorManjamiState());

  bool isLoading = false;
  bool isClosing = false;

  List<InspectorManjamiItem> _allProceedItems = [];
  Future<void> loadInspectorCollectionManjami() async {
    state = state.copyWith(isLoading: true, items: []);

    try {
      final response = await Apis.getInspectorManjamiCollectionList(
        custID: "21",
        requesttype: "1",
      );

      debugPrint("MANJAMI RESPONSE: $response");

      final data = response?['TypeList'];

      if (data is List) {
        final items = data
            .map((e) => InspectorManjamiItem.fromJson(e))
            .toList();

        state = state.copyWith(items: items, isLoading: false);
      } else {
        state = state.copyWith(items: [], isLoading: false);
      }
    } catch (e, stack) {
      debugPrint("MANJAMI ERROR: $e");
      debugPrint(stack.toString());

      state = state.copyWith(items: [], isLoading: false);
    }
  }

  DateTime? _parseRequestDate(String date) {
    try {
      if (date.isEmpty) return null;

      return DateTime.parse(date);
    } catch (e) {
      debugPrint("DATE PARSE ERROR => $date");
      return null;
    }
  }

  void filterProceedByDate(DateTime? start, DateTime? end) {
    if (start == null && end == null) {
      state = state.copyWith(items: List.from(_allProceedItems));
      return;
    }

    final filtered = _allProceedItems.where((item) {
      final itemDate = _parseRequestDate(item.requestDate);

      if (itemDate == null) {
        return false;
      }

      // Remove time part
      final onlyItemDate = DateTime(
        itemDate.year,
        itemDate.month,
        itemDate.day,
      );

      if (start != null) {
        final onlyStartDate = DateTime(start.year, start.month, start.day);

        if (onlyItemDate.isBefore(onlyStartDate)) {
          return false;
        }
      }

      if (end != null) {
        final onlyEndDate = DateTime(end.year, end.month, end.day);

        if (onlyItemDate.isAfter(onlyEndDate)) {
          return false;
        }
      }

      return true;
    }).toList();

    debugPrint("START DATE => $start");
    debugPrint("END DATE => $end");
    debugPrint("FILTERED ITEMS COUNT => ${filtered.length}");

    state = state.copyWith(items: filtered);
  }

  Future<void> loadInspectorProceedList({required String year}) async {
    state = state.copyWith(isLoading: true, items: []);

    try {
      final user = await UserPreferences.getUser();
      final response = await Apis.getInspectorProcessedRequests(
        custID: user!.encryptedUserID,
        year: year,
      );

      debugPrint("PROCESSED RESPONSE YEAR $year => $response");

      if (response == null) {
        state = state.copyWith(items: [], isLoading: false);
        return;
      }

      final data = response['TypeList'];

      if (data is List) {
        _allProceedItems = data
            .map((e) => InspectorManjamiItem.fromJson(e))
            .toList();

        state = state.copyWith(items: _allProceedItems, isLoading: false);
      } else {
        _allProceedItems.clear();

        state = state.copyWith(items: [], isLoading: false);
      }
    } catch (e, stack) {
      debugPrint("PROCESS ERROR $e");
      debugPrint(stack.toString());

      state = state.copyWith(items: [], isLoading: false);
    }
  }

  /// CLOSE MANJAMI REQUEST API
  Future<Map<String, dynamic>?> closeManjamiRequest({
    required String userId,
    required String locX,
    required String locY,
    required String locX1,
    required String locY1,
    required String quantity,
    required String reqId,
    required String financialNo,
  }) async {
    isClosing = true;

    try {
      final response = await Apis.closeInspectorManjamiRequest(
        userId: userId,
        locX: locX,
        locY: locY,
        locX1: locX1,
        locY1: locY1,
        quantity: quantity,
        reqId: reqId,
        financialNo: financialNo,
      );

      debugPrint("CLOSE RESPONSE => $response");

      if (response != null) {
        await loadInspectorCollectionManjami();

        return response;
      }
    } catch (e) {
      debugPrint("Close Request Provider Error: $e");
    } finally {
      isClosing = false;
    }

    return null;
  }

  void search(String query) {
    final q = query.trim().toLowerCase();

    if (q.isEmpty) {
      state = state.copyWith(items: List.from(_allProceedItems));

      return;
    }

    final filteredItems = _allProceedItems.where((item) {
      return item.empName.toLowerCase().contains(q) ||
          item.empMobile.toLowerCase().contains(q) ||
          item.refNo.toLowerCase().contains(q) ||
          item.binTagID.toLowerCase().contains(q) ||
          item.comments.toLowerCase().contains(q);
    }).toList();

    state = state.copyWith(items: filteredItems);
  }
}
