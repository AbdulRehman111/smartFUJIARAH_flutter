import 'package:smartfujairah/network/apis_services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';

class IdeaDetailsState {
  final Map<String, dynamic>? ideaDetails;
  final List<Map<String, dynamic>> comments;
  final bool isLoading;
  final bool isLiking;
  final bool isSubmittingComment;

  const IdeaDetailsState({
    this.ideaDetails,
    this.comments = const [],
    this.isLoading = true,
    this.isLiking = false,
    this.isSubmittingComment = false,
  });

  IdeaDetailsState copyWith({
    Map<String, dynamic>? ideaDetails,
    List<Map<String, dynamic>>? comments,
    bool? isLoading,
    bool? isLiking,
    bool? isSubmittingComment,
  }) {
    return IdeaDetailsState(
      ideaDetails: ideaDetails ?? this.ideaDetails,
      comments: comments ?? this.comments,
      isLoading: isLoading ?? this.isLoading,
      isLiking: isLiking ?? this.isLiking,
      isSubmittingComment: isSubmittingComment ?? this.isSubmittingComment,
    );
  }
}

class IdeaDetailsNotifier extends StateNotifier<IdeaDetailsState> {
  IdeaDetailsNotifier() : super(const IdeaDetailsState());

  Future<void> loadData(String ideaId) async {
    await Future.wait([_fetchDetails(ideaId), _fetchComments(ideaId)]);
  }

  Future<void> _fetchDetails(String ideaId) async {
    try {
      final list = await Apis.getSuggestProjectsById(projectId: ideaId);
      final details = list.isNotEmpty
          ? Map<String, dynamic>.from(list[0])
          : <String, dynamic>{}; // ← typed empty map
      details['comments'] ??= [];
      state = state.copyWith(ideaDetails: details, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false);
      rethrow;
    }
  }

  Future<void> _fetchComments(String ideaId) async {
    try {
      final list = await Apis.getSuggestedProjectComments(projectId: ideaId);
      state = state.copyWith(comments: List<Map<String, dynamic>>.from(list));
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> handleLike(String ideaId, bool isLike) async {
    state = state.copyWith(isLiking: true);
    try {
      final deviceId = await getAppDeviceId();
      final success = await Apis.createSuggestedProjectRating(
        projectId: ideaId,
        ratingValue: isLike ? '1' : '-1',
        deviceId: deviceId,
      );
      if (success) {
        final updated = Map<String, dynamic>.from(state.ideaDetails ?? {});
        if (isLike) {
          updated['likes'] = (updated['likes'] ?? 0) + 1;
        } else {
          updated['dislikes'] = (updated['dislikes'] ?? 0) + 1;
        }
        state = state.copyWith(ideaDetails: updated);
      }
      return success;
    } finally {
      state = state.copyWith(isLiking: false);
    }
  }

  Future<bool> submitComment({
    required String ideaId,
    required String name,
    required String comment,
  }) async {
    state = state.copyWith(isSubmittingComment: true);
    try {
      final deviceId = await getAppDeviceId();
      final response = await Apis.createSuggestedProjectComments(
        deviceId: deviceId,
        projectId: ideaId,
        comment: comment,
        userFullName: name,
      );
      if (response.success) {
        await _fetchComments(ideaId); // refresh comments list
      }
      return response.success;
    } finally {
      state = state.copyWith(isSubmittingComment: false);
    }
  }
}

// The provider — scoped to the screen via autoDispose
final ideaDetailsProvider = StateNotifierProvider.autoDispose
    .family<IdeaDetailsNotifier, IdeaDetailsState, String>(
      (ref, ideaId) => IdeaDetailsNotifier(),
    );
