import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:smartfujairah/models/plot_history_model.dart';
import 'package:smartfujairah/network/apis_services.dart';

class PlotHistoryState {
  final List<PlotHistoryModel> history;
  final bool isLoading;

  const PlotHistoryState({this.history = const [], this.isLoading = false});

  PlotHistoryState copyWith({
    List<PlotHistoryModel>? history,
    bool? isLoading,
  }) {
    return PlotHistoryState(
      history: history ?? this.history,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class PlotHistoryNotifier extends StateNotifier<PlotHistoryState> {
  PlotHistoryNotifier() : super(const PlotHistoryState());

  Future<void> loadUserPlotsHistory({
    required String plotId,
    required String userId,
    required String language,
  }) async {
    state = state.copyWith(isLoading: true);

    try {
      final data = await Apis.getLRSUserPlotHistory(
        plotId: plotId,
        userId: userId,
        userLanguage: language,
      );

      state = state.copyWith(history: data, isLoading: false);
    } catch (e) {
      debugPrint("❌ History error: $e");
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> refresh({
    required String plotId,
    required String userId,
    required String language,
  }) async {
    await loadUserPlotsHistory(
      plotId: plotId,
      userId: userId,
      language: language,
    );
  }
}

/// ✅ THIS IS WHAT YOU WERE MISSING
final plotHistoryProvider =
    StateNotifierProvider<PlotHistoryNotifier, PlotHistoryState>(
      (ref) => PlotHistoryNotifier(),
    );
