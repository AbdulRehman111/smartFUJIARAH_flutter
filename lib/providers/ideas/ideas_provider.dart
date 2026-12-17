import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';

final ideasProvider = StateNotifierProvider<IdeasNotifier, IdeasState>((ref) {
  return IdeasNotifier();
});

int page = 1;
int limit = 20;
bool hasMore = true;

class IdeasState {
  final List<dynamic> ideas;
  final bool isLoading;
  final bool hasError;

  // pagination
  final int page;
  final int limit;
  final bool hasMore;
  final int itemsToShow;

  const IdeasState({
    this.ideas = const [],
    this.isLoading = false,
    this.hasError = false,
    this.page = 1,
    this.limit = 20,
    this.hasMore = true,
    this.itemsToShow = 20,
  });

  IdeasState copyWith({
    List<dynamic>? ideas,
    bool? isLoading,
    bool? hasError,
    int? page,
    int? limit,
    bool? hasMore,
    int? itemsToShow,
  }) {
    return IdeasState(
      ideas: ideas ?? this.ideas,
      isLoading: isLoading ?? this.isLoading,
      hasError: hasError ?? this.hasError,
      page: page ?? this.page,
      limit: limit ?? this.limit,
      hasMore: hasMore ?? this.hasMore,
      itemsToShow: itemsToShow ?? this.itemsToShow,
    );
  }
}

class IdeasNotifier extends StateNotifier<IdeasState> {
  IdeasNotifier() : super(const IdeasState());

  Future<void> loadIdeas({bool refresh = false}) async {
    state = state.copyWith(
      isLoading: true,
      hasError: false,
      page: refresh ? 1 : state.page,
      ideas: refresh ? [] : state.ideas,
      itemsToShow: 20,
    );

    try {
      final deviceID = await getAppDeviceId();
      final response = await Apis.getSuggestProjectsIdeas(deviceID: deviceID);

      final List<dynamic> newIdeas = response;

      state = state.copyWith(
        ideas: newIdeas,
        isLoading: false,
        hasMore: newIdeas.length >= state.limit,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, hasError: true);
    }
  }

  Future<void> refreshIdeas() async {
    await loadIdeas(refresh: true);
  }

  void showMore() {
    final next = state.itemsToShow + state.limit;

    state = state.copyWith(
      itemsToShow: next,
      hasMore: next < state.ideas.length,
    );
  }
}
