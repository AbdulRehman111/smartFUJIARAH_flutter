import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/services/chatbot/bot_service.dart';

class ChatSessionState {
  final List<ChatMessage> messages;
  final Set<String> shownIds;
  final int flowIndex;
  final String? pendingIntentPrompt;
  final String? pendingIntentReference;
  final bool showSuggestions;

  const ChatSessionState({
    this.messages = const [],
    this.shownIds = const {},
    this.flowIndex = 0,
    this.pendingIntentPrompt,
    this.pendingIntentReference,
    this.showSuggestions = true,
  });

  ChatSessionState copyWith({
    List<ChatMessage>? messages,
    Set<String>? shownIds,
    int? flowIndex,
    String? pendingIntentPrompt,
    String? pendingIntentReference,
    bool? showSuggestions,
    bool clearPendingIntent = false,
  }) {
    return ChatSessionState(
      messages: messages ?? this.messages,
      shownIds: shownIds ?? this.shownIds,
      flowIndex: flowIndex ?? this.flowIndex,
      pendingIntentPrompt: clearPendingIntent
          ? null
          : pendingIntentPrompt ?? this.pendingIntentPrompt,
      pendingIntentReference: clearPendingIntent
          ? null
          : pendingIntentReference ?? this.pendingIntentReference,
      showSuggestions: showSuggestions ?? this.showSuggestions,
    );
  }
}

class ChatSessionNotifier extends StateNotifier<ChatSessionState> {
  ChatSessionNotifier() : super(const ChatSessionState());

  void save({
    required List<ChatMessage> messages,
    required Set<String> shownIds,
    required int flowIndex,
    required String? pendingIntentPrompt,
    required String? pendingIntentReference,
    required bool showSuggestions,
  }) {
    state = ChatSessionState(
      messages: List<ChatMessage>.from(messages),
      shownIds: Set<String>.from(shownIds),
      flowIndex: flowIndex,
      pendingIntentPrompt: pendingIntentPrompt,
      pendingIntentReference: pendingIntentReference,
      showSuggestions: showSuggestions,
    );
  }

  void clear() {
    state = const ChatSessionState();
  }
}

final chatSessionProvider =
    StateNotifierProvider<ChatSessionNotifier, ChatSessionState>((ref) {
      return ChatSessionNotifier();
    });
