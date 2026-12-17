import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/services/chatbot/chatbot_answers.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/providers/chatbot/bot_provider.dart';
import 'package:smartfujairah/providers/chatbot/chat_session_provider.dart';
import 'package:smartfujairah/providers/chatbot/chat_voice_input_provider.dart';
import 'package:smartfujairah/providers/home_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/services/chatbot/bot_service.dart';
import 'package:smartfujairah/services/chatbot/chat_intent_detector.dart';
import 'package:smartfujairah/services/chatbot/chat_request_tracking_service.dart';
import 'package:smartfujairah/services/chatbot/chat_voice_input_service.dart';

enum _ChatFlow { none, confirmingTracking, waitingForReference }

enum ChatSheetResult { minimized, closed }

Future<void> showChatBotSheet(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);

  final result = await showModalBottomSheet<ChatSheetResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,

    // Require explicit minimize or close.
    isDismissible: false,
    enableDrag: false,

    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    constraints: const BoxConstraints(maxWidth: 720),
    builder: (_) => const _ChatBotSheet(),
  );

  if (result == ChatSheetResult.closed) {
    container.read(botServiceProvider).reset();

    container.read(chatSessionProvider.notifier).clear();
  }

  // Minimized: keep BotService and saved session alive.
}

class _ChatBotSheet extends ConsumerStatefulWidget {
  const _ChatBotSheet();

  @override
  ConsumerState<_ChatBotSheet> createState() => _ChatBotSheetState();
}

class _ChatBotSheetState extends ConsumerState<_ChatBotSheet>
    with SingleTickerProviderStateMixin {
  final TextEditingController _input = TextEditingController();

  final ScrollController _scroll = ScrollController();

  final FocusNode _focus = FocusNode();

  final List<ChatMessage> _messages = [];
  final Set<String> _shownIds = {};

  final List<StreamSubscription<dynamic>> _subscriptions = [];

  // Complete messages waiting for simulated reveal.
  final List<ChatMessage> _revealQueue = [];

  late final AnimationController _cursorAnimation;
  late final BotService _bot;

  _ChatFlow _activeFlow = _ChatFlow.none;

  bool _connecting = true;
  bool _connected = false;
  bool _waiting = false;
  bool _sendingMessage = false;
  bool _botTyping = false;
  bool _showSuggestions = true;
  bool _revealing = false;

  String? _pendingAckId;

  Timer? _responseTimeoutTimer;
  Timer? _revealTimer;
  Timer? _engagementTimer;
  int _engagementIndex = 0;
  bool _closingPermanently = false;

  static const Duration _connectTimeout = Duration(seconds: 30);

  static const Duration _responseTimeout = Duration(seconds: 90);
  late final ChatVoiceInputService _voiceService;

  ChatVoiceState _voiceState = const ChatVoiceState();

  final List<StreamSubscription<dynamic>> _voiceSubscriptions = [];
  final ScrollController _suggestionsScroll = ScrollController();
  final ChatIntentDetector _intentDetector = const ChatIntentDetector();
  late final ChatSessionNotifier _sessionNotifier;

  String? _pendingIntentPrompt;
  String? _pendingIntentReference;

  String _t(String key) {
    final language = ref.read(languageProvider);

    return Translations.get(key, language.isRTL ? 'ar' : 'en');
  }

  void _saveCurrentSession() {
    _sessionNotifier.save(
      messages: _messages,
      shownIds: _shownIds,
      flowIndex: _activeFlow.index,
      pendingIntentPrompt: _pendingIntentPrompt,
      pendingIntentReference: _pendingIntentReference,
      showSuggestions: _showSuggestions,
    );
  }

  Widget _buildUserConversationAvatar({double size = 32}) {
    final user = ref.watch(userProvider);
    final language = ref.watch(languageProvider);

    if (user == null) {
      return _buildDefaultUserAvatar(size);
    }

    final picture = user.picture.trim() ?? '';

    final displayName = language.isRTL ? user.fullNameAr : user.fullNameEn;

    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: kGradMiddle.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: kGradMiddle.withValues(alpha: 0.18),
            blurRadius: 7,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipOval(
        child: picture.isEmpty
            ? _buildUserInitial(displayName, size)
            : picture.startsWith('http://') || picture.startsWith('https://')
            ? Image.network(
                picture,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) {
                  return _buildUserInitial(displayName, size);
                },
              )
            : _buildBase64UserImage(picture, displayName, size),
      ),
    );
  }

  Widget _buildBase64UserImage(String source, String name, double size) {
    try {
      final cleanBase64 = source.contains(',')
          ? source.split(',').last
          : source;

      final bytes = base64Decode(cleanBase64);

      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        width: size,
        height: size,
        errorBuilder: (_, _, _) {
          return _buildUserInitial(name, size);
        },
      );
    } catch (_) {
      return _buildUserInitial(name, size);
    }
  }

  Widget _buildUserInitial(String name, double size) {
    final initial = name.trim().isNotEmpty
        ? name.trim().characters.first.toUpperCase()
        : null;

    if (initial == null) {
      return _buildDefaultUserAvatar(size);
    }

    return Container(
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
        ),
      ),
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.42,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _buildDefaultUserAvatar(double size) {
    return Container(
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
        ),
      ),
      child: Icon(Icons.person_rounded, color: Colors.white, size: size * 0.58),
    );
  }

  List<String> _suggestions() {
    return [
      _t('bot.suggestion_services'),
      _t('bot.suggestion_apply'),
      _t('bot.suggestion_support'),
      _t('bot.suggestion_track'),
    ];
  }

  List<String> _acknowledgements() {
    return [_t('bot.ack_1'), _t('bot.ack_2'), _t('bot.ack_3'), _t('bot.ack_4')];
  }

  @override
  void initState() {
    super.initState();

    _bot = ref.read(botServiceProvider);

    _voiceService = ref.read(chatVoiceInputServiceProvider);

    _sessionNotifier = ref.read(chatSessionProvider.notifier);

    final savedSession = ref.read(chatSessionProvider);

    _messages.addAll(savedSession.messages);
    _shownIds.addAll(savedSession.shownIds);

    if (savedSession.flowIndex >= 0 &&
        savedSession.flowIndex < _ChatFlow.values.length) {
      _activeFlow = _ChatFlow.values[savedSession.flowIndex];
    }

    _pendingIntentPrompt = savedSession.pendingIntentPrompt;

    _pendingIntentReference = savedSession.pendingIntentReference;

    _showSuggestions = savedSession.showSuggestions;

    _connected = _bot.isConnected;
    _connecting = !_bot.isConnected;

    _cursorAnimation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _initializeVoice();
    _boot();
  }

  @override
  void dispose() {
    if (!_closingPermanently) {
      _saveCurrentSession();
    }

    _responseTimeoutTimer?.cancel();
    _revealTimer?.cancel();
    _engagementTimer?.cancel();

    for (final subscription in _subscriptions) {
      subscription.cancel();
    }

    for (final subscription in _voiceSubscriptions) {
      subscription.cancel();
    }

    unawaited(_voiceService.stop());

    _cursorAnimation.dispose();
    _input.dispose();
    _scroll.dispose();
    _focus.dispose();
    _suggestionsScroll.dispose();

    super.dispose();
  }

  void _minimizeChat() {
    if (_waiting) return;

    _saveCurrentSession();

    Navigator.pop(context, ChatSheetResult.minimized);
  }

  void _closeChat() {
    _closingPermanently = true;

    _cancelResponseTimeout();
    _stopEngagementMessages();
    _revealTimer?.cancel();
    _revealQueue.clear();

    _sessionNotifier.clear();
    _bot.reset();

    Navigator.pop(context, ChatSheetResult.closed);
  }

  Future<void> _initializeVoice() async {
    _voiceSubscriptions.add(
      _voiceService.stateStream.listen((state) {
        if (!mounted) return;

        final previousError = _voiceState.error;

        setState(() {
          _voiceState = state;
        });

        if (state.error != null && state.error != previousError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.error == 'voice_not_available'
                    ? _t('bot.voice_not_available')
                    : _t('bot.voice_error'),
              ),
            ),
          );
        }
      }),
    );

    _voiceSubscriptions.add(
      _voiceService.transcriptStream.listen((transcript) {
        if (!mounted || _sendingMessage || _waiting) return;

        _input.value = TextEditingValue(
          text: transcript,
          selection: TextSelection.collapsed(offset: transcript.length),
        );

        setState(() {});
      }),
    );

    _voiceSubscriptions.add(
      _voiceService.finalTranscriptStream.listen((transcript) {
        if (!mounted || _waiting || _sendingMessage) return;
        unawaited(_send(prefilled: transcript));
      }),
    );

    await _voiceService.initialize();
  }

  Future<void> _toggleVoiceInput() async {
    if (_waiting) return;

    if (_voiceState.listening) {
      await _voiceService.stop();
      return;
    }

    final language = ref.read(languageProvider);

    await _voiceService.start(
      languageCode: language.languageCode,
      existingText: _input.text,
    );
  }

  List<String> _engagementMessages({bool tracking = false}) {
    if (tracking) {
      return [
        _t('bot.track_engage_1'),
        _t('bot.track_engage_2'),
        _t('bot.track_engage_3'),
        _t('bot.track_engage_4'),
      ];
    }

    return [
      _t('bot.engage_1'),
      _t('bot.engage_2'),
      _t('bot.engage_3'),
      _t('bot.engage_4'),
      _t('bot.engage_5'),
    ];
  }

  void _startEngagementMessages({bool tracking = false}) {
    _stopEngagementMessages();

    final messages = _engagementMessages(tracking: tracking);

    if (messages.isEmpty) return;

    _engagementIndex = 0;

    _engagementTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted || !_waiting) {
        timer.cancel();
        return;
      }

      final pendingId = _pendingAckId;

      if (pendingId == null) {
        timer.cancel();
        return;
      }

      final index = _messages.indexWhere(
        (message) => message.id == pendingId && !message.isUser,
      );

      if (index == -1) {
        timer.cancel();
        return;
      }

      _engagementIndex = (_engagementIndex + 1) % messages.length;

      final current = _messages[index];

      setState(() {
        _messages[index] = current.copyWith(
          text: messages[_engagementIndex],
          isStreaming: true,
        );
      });

      _scrollDown();
    });
  }

  void _stopEngagementMessages() {
    _engagementTimer?.cancel();
    _engagementTimer = null;
    _engagementIndex = 0;
  }

  // ─────────────────────────────────────────────────────────────
  // Connection and listeners
  // ─────────────────────────────────────────────────────────────

  Future<void> _boot() async {
    _listenToBot();

    if (_bot.isConnected) {
      if (!mounted) return;

      setState(() {
        _connecting = false;
        _connected = true;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollDown();
      });

      return;
    }

    final language = ref.read(languageProvider);

    try {
      final connected = await _bot
          .connect(locale: language.isRTL ? 'ar-AE' : 'en-US')
          .timeout(_connectTimeout, onTimeout: () => false);

      if (!mounted) return;

      setState(() {
        _connecting = false;
        _connected = connected;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _connecting = false;
        _connected = false;
      });
    }
  }

  void _listenToBot() {
    _subscriptions.add(
      _bot.onNewMessage.listen((message) {
        if (!mounted || !_shownIds.add(message.id)) {
          return;
        }

        setState(() {
          _removePendingMessage();
          _botTyping = false;
        });

        if (message.isStreaming) {
          setState(() {
            _messages.add(message);
            _waiting = true;
          });

          _scrollDown();
          return;
        }

        _cancelResponseTimeout();
        _queueReveal(message);
      }),
    );

    _subscriptions.add(
      _bot.onMessageUpdate.listen((message) {
        if (!mounted) return;

        final index = _messages.indexWhere((item) => item.id == message.id);

        setState(() {
          _removePendingMessage();

          if (index == -1) {
            _shownIds.add(message.id);
            _messages.add(message);
          } else {
            _messages[index] = message;
          }

          _waiting = message.isStreaming;
          _botTyping = false;
        });

        if (!message.isStreaming) {
          _cancelResponseTimeout();

          setState(() {
            _showSuggestions = _activeFlow == _ChatFlow.none;
          });
        }

        _scrollDown();
      }),
    );

    _subscriptions.add(
      _bot.onTyping.listen((typing) {
        if (!mounted) return;

        setState(() {
          // Avoid showing a second typing bubble while the
          // engagement acknowledgement is already visible.
          _botTyping = _pendingAckId == null && typing;
        });

        if (_botTyping) {
          _scrollDown();
        }
      }),
    );

    _subscriptions.add(
      _bot.onStateChange.listen((state) {
        if (!mounted) return;

        setState(() {
          _connected = state == BotConnectionState.connected;

          if (state == BotConnectionState.disconnected) {
            _connecting = false;
            _waiting = false;
            _botTyping = false;
          }
        });

        if (state == BotConnectionState.disconnected) {
          _sessionNotifier.clear();
        }
      }),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Simulated progressive reveal
  // ─────────────────────────────────────────────────────────────

  void _queueReveal(ChatMessage message) {
    _revealQueue.add(message);

    if (!_revealing) {
      _processRevealQueue();
    }
  }

  void _processRevealQueue() {
    if (_revealQueue.isEmpty) {
      _revealing = false;

      if (mounted) {
        setState(() {
          _waiting = false;
          _botTyping = false;

          if (_activeFlow == _ChatFlow.none) {
            _showSuggestions = true;
          }
        });
      }

      return;
    }

    _revealing = true;

    final completeMessage = _revealQueue.removeAt(0);

    final completeText = completeMessage.text;
    var visibleCharacters = 0;

    final placeholder = completeMessage.copyWith(text: '', isStreaming: true);

    setState(() {
      _messages.add(placeholder);
      _waiting = true;
      _botTyping = false;
    });

    _scrollDown();

    _revealTimer?.cancel();

    _revealTimer = Timer.periodic(const Duration(milliseconds: 18), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      final chunkSize = completeText.length > 500
          ? 14
          : completeText.length > 250
          ? 9
          : completeText.length > 100
          ? 6
          : 3;

      visibleCharacters = (visibleCharacters + chunkSize).clamp(
        0,
        completeText.length,
      );

      final index = _messages.indexWhere(
        (message) => message.id == completeMessage.id,
      );

      if (index == -1) {
        timer.cancel();
        _processRevealQueue();
        return;
      }

      final finished = visibleCharacters >= completeText.length;

      setState(() {
        _messages[index] = completeMessage.copyWith(
          text: completeText.substring(0, visibleCharacters),
          isStreaming: !finished,
        );
      });

      _scrollDown();

      if (finished) {
        timer.cancel();
        _processRevealQueue();
      }
    });
  }

  // ─────────────────────────────────────────────────────────────
  // Suggestions
  // ─────────────────────────────────────────────────────────────

  Future<void> _handleSuggestion(int index, String text) async {
    if (_waiting) return;

    // Track request.
    if (index == 3) {
      final loggedIn = ref.read(isLoggedInProvider);

      final user = ref.read(userProvider);

      if (!loggedIn || user == null) {
        await _showLoginRequired();
        return;
      }

      _startTrackingFlow(text);
      return;
    }

    await _sendBotMessage(text);
  }

  void _startTrackingFlow(String text) {
    final userMessage = ChatMessage(text: text, isUser: true);

    final botMessage = ChatMessage(
      text: _t('bot.track_enter_reference'),
      isUser: false,
    );

    _shownIds
      ..add(userMessage.id)
      ..add(botMessage.id);

    setState(() {
      _messages
        ..add(userMessage)
        ..add(botMessage);

      _activeFlow = _ChatFlow.waitingForReference;

      _showSuggestions = false;
      _waiting = false;
      _botTyping = false;
    });

    _focus.requestFocus();
    _scrollDown();
  }

  void _askTrackingConfirmation({
    required String originalPrompt,
    required String? referenceNumber,
  }) {
    final userMessage = ChatMessage(text: originalPrompt, isUser: true);

    final confirmationMessage = ChatMessage(
      text: referenceNumber == null
          ? _t('bot.confirm_tracking')
          : _t('bot.confirm_tracking_with_reference')
                .replaceAll('{reference}', referenceNumber),
      isUser: false,
    );

    _pendingIntentPrompt = originalPrompt;
    _pendingIntentReference = referenceNumber;

    _shownIds
      ..add(userMessage.id)
      ..add(confirmationMessage.id);

    setState(() {
      _messages
        ..add(userMessage)
        ..add(confirmationMessage);

      _activeFlow = _ChatFlow.confirmingTracking;

      _showSuggestions = false;
      _waiting = false;
      _botTyping = false;
    });

    _focus.requestFocus();
    _scrollDown();
  }

  void _clearPendingIntent() {
    _pendingIntentPrompt = null;
    _pendingIntentReference = null;
  }

  void _appendUserMessage(String text) {
    final message = ChatMessage(text: text, isUser: true);

    _shownIds.add(message.id);

    setState(() {
      _messages.add(message);
    });

    _scrollDown();
  }

  Future<void> _handleTrackingConfirmation(String answer) async {
    final normalized = answer.trim().toLowerCase();

    if (isYesAnswer(normalized)) {
      _appendUserMessage(answer);

      final reference = _pendingIntentReference;

      _clearPendingIntent();

      final loggedIn = ref.read(isLoggedInProvider);

      final user = ref.read(userProvider);

      if (!loggedIn || user == null) {
        _activeFlow = _ChatFlow.none;
        await _showLoginRequired();
        return;
      }

      if (reference != null && reference.isNotEmpty) {
        await _trackReference(reference, addUserMessage: false);
        return;
      }

      setState(() {
        _activeFlow = _ChatFlow.waitingForReference;

        _showSuggestions = false;
      });

      _appendBotMessage(_t('bot.track_enter_reference'));

      _focus.requestFocus();
      return;
    }

    if (isNoAnswer(normalized)) {
      _appendUserMessage(answer);

      final originalPrompt = _pendingIntentPrompt;

      _clearPendingIntent();

      setState(() {
        _activeFlow = _ChatFlow.none;
      });

      if (originalPrompt != null && originalPrompt.isNotEmpty) {
        await _sendBotMessage(originalPrompt, addUserMessage: false);
      } else {
        _appendBotMessage(_t('bot.confirm_tracking_cancelled'));

        setState(() {
          _showSuggestions = true;
        });
      }

      return;
    }

    _appendUserMessage(answer);

    _appendBotMessage(_t('bot.confirm_yes_or_no'));

    _focus.requestFocus();
  }

  // ─────────────────────────────────────────────────────────────
  // Send
  // ─────────────────────────────────────────────────────────────

  Future<void> _send({String? prefilled}) async {
    if (_sendingMessage) return;
    _sendingMessage = true;
    String? submittedText;

    try {
      if (_voiceState.listening) {
        await _voiceService.stop();
      }

      final text = (prefilled ?? _input.text).trim();

      if (text.isEmpty || _waiting) return;
      submittedText = text;

      _input.clear();

      if (_activeFlow == _ChatFlow.confirmingTracking) {
        await _handleTrackingConfirmation(text);
        return;
      }

      if (_activeFlow == _ChatFlow.waitingForReference) {
        await _trackReference(text);
        return;
      }

      final intent = _intentDetector.detect(text);

      if (intent.mayBeTracking) {
        _askTrackingConfirmation(
          originalPrompt: text,
          referenceNumber: intent.referenceNumber,
        );
        return;
      }

      await _sendBotMessage(text);
    } finally {
      _sendingMessage = false;
      if (mounted &&
          submittedText != null &&
          _input.text.trim() == submittedText) {
        _input.clear();
      }
    }
  }

  Future<void> _sendBotMessage(
    String text, {
    bool addUserMessage = true,
  }) async {
    if (!_connected) return;

    final language = ref.read(languageProvider);
    final acknowledgements = _acknowledgements();

    final requestTime = DateTime.now().microsecondsSinceEpoch;

    final userMessage = ChatMessage(
      id: 'bot_user_$requestTime',
      text: text,
      isUser: true,
      status: MessageStatus.sending,
    );

    final acknowledgement = ChatMessage(
      id: 'bot_pending_$requestTime',
      text: acknowledgements[DateTime.now().second % acknowledgements.length],
      isUser: false,
      isStreaming: true,
    );

    _pendingAckId = acknowledgement.id;

    if (addUserMessage) {
      _shownIds.add(userMessage.id);
    }

    _shownIds.add(acknowledgement.id);

    setState(() {
      if (addUserMessage) {
        _messages.add(userMessage);
      }

      _messages.add(acknowledgement);

      _showSuggestions = false;
      _waiting = true;
      _botTyping = false;
    });

    _startEngagementMessages();
    _startResponseTimeout();
    _scrollDown();

    final sent = await _bot.send(
      text,
      locale: language.isRTL ? 'ar-AE' : 'en-US',
    );

    if (!mounted) return;

    final index = _messages.indexWhere(
      (message) => message.id == userMessage.id,
    );

    if (sent) {
      if (addUserMessage && index != -1) {
        setState(() {
          _messages[index] = _messages[index].copyWith(
            status: MessageStatus.sent,
          );
        });
      }

      return;
    }

    _cancelResponseTimeout();

    setState(() {
      _removePendingMessage();

      if (addUserMessage && index != -1) {
        _messages[index] = _messages[index].copyWith(
          status: MessageStatus.failed,
        );
      }

      final errorMessage = ChatMessage(
        text: _t('bot.send_failed'),
        isUser: false,
      );

      _shownIds.add(errorMessage.id);
      _messages.add(errorMessage);

      _waiting = false;
      _botTyping = false;
      _showSuggestions = true;
    });

    _scrollDown();
  }

  // ─────────────────────────────────────────────────────────────
  // Tracking flow
  // ─────────────────────────────────────────────────────────────

  Future<void> _trackReference(
    String reference, {
    bool addUserMessage = true,
  }) async {
    if (_isCancelCommand(reference)) {
      _cancelFlow();
      return;
    }

    final user = ref.read(userProvider);
    final loggedIn = ref.read(isLoggedInProvider);

    if (!loggedIn || user == null) {
      _activeFlow = _ChatFlow.none;
      await _showLoginRequired();
      return;
    }

    final requestTime = DateTime.now().microsecondsSinceEpoch;

    final userMessage = ChatMessage(
      id: 'tracking_user_$requestTime',
      text: reference,
      isUser: true,
    );

    final checkingMessage = ChatMessage(
      id: 'tracking_pending_$requestTime',
      text: _t('bot.track_checking'),
      isUser: false,
      isStreaming: true,
    );

    _pendingAckId = checkingMessage.id;

    if (addUserMessage) {
      _shownIds.add(userMessage.id);
    }

    _shownIds.add(checkingMessage.id);

    setState(() {
      if (addUserMessage) {
        _messages.add(userMessage);
      }

      _messages.add(checkingMessage);

      _waiting = true;
      _botTyping = false;
      _showSuggestions = false;
    });

    _startEngagementMessages(tracking: true);

    _scrollDown();

    final trackingService = ref.read(chatRequestTrackingServiceProvider);

    final result = await trackingService.trackRequest(
      referenceNumber: reference,
      customerId: user.encryptedUserID.isNotEmpty
          ? user.encryptedUserID
          : user.id,
      customerType: user.customerTypeInt,
      isArabic: ref.read(languageProvider).isRTL,
    );

    if (!mounted) return;

    final response = _trackingResponse(result);

    setState(() {
      _removePendingMessage();

      _waiting = false;
      _botTyping = false;

      if (result.type == TrackingResultType.invalidReference ||
          result.type == TrackingResultType.notFound) {
        _activeFlow = _ChatFlow.waitingForReference;

        _showSuggestions = false;
      } else {
        _activeFlow = _ChatFlow.none;

        // Suggestions return after reveal completes.
        _showSuggestions = false;
      }
    });

    final botMessage = ChatMessage(text: response, isUser: false);

    _shownIds.add(botMessage.id);
    _queueReveal(botMessage);
  }

  Widget _buildBotConversationAvatar({double size = 32}) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: kGold.withValues(alpha: 0.55)),
        boxShadow: [
          BoxShadow(
            color: kGradMiddle.withValues(alpha: 0.20),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/icons/Obaid_icon.png',
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) {
            return const Icon(
              Icons.smart_toy_rounded,
              color: kGradMiddle,
              size: 18,
            );
          },
        ),
      ),
    );
  }

  String _trackingResponse(ChatTrackingResult result) {
    switch (result.type) {
      case TrackingResultType.invalidReference:
        return _t('bot.track_invalid_reference');

      case TrackingResultType.notFound:
        return result.message?.trim().isNotEmpty == true
            ? result.message!
            : _t('bot.track_not_found');

      case TrackingResultType.error:
        return _t('bot.track_error');

      case TrackingResultType.success:
        final buffer = StringBuffer()
          ..writeln(_t('bot.track_result_title'))
          ..writeln()
          ..writeln(
            '${_t('bot.track_reference_label')}: '
            '${result.referenceNumber}',
          );

        if (result.transactionReference.isNotEmpty) {
          buffer.writeln(
            '${_t('bot.track_transaction_label')}: '
            '${result.transactionReference}',
          );
        }

        if (result.serviceName?.trim().isNotEmpty == true) {
          buffer.writeln(
            '${_t('bot.track_service_label')}: '
            '${result.serviceName}',
          );
        }

        if (result.status?.trim().isNotEmpty == true) {
          buffer.writeln(
            '${_t('bot.track_status_label')}: '
            '${result.status}',
          );
        }

        if (result.submissionDate?.trim().isNotEmpty == true) {
          buffer.writeln(
            '${_t('bot.track_date_label')}: '
            '${result.submissionDate}',
          );
        }

        if (result.message?.trim().isNotEmpty == true) {
          buffer
            ..writeln()
            ..writeln(result.message);
        }

        if (result.history.isNotEmpty) {
          buffer
            ..writeln()
            ..writeln(_t('bot.track_history_label'));

          for (final item in result.history.reversed.take(3)) {
            final date = item.date?.trim();

            buffer.writeln(
              date == null || date.isEmpty
                  ? '• ${item.status}'
                  : '• $date — ${item.status}',
            );
          }
        }

        buffer
          ..writeln()
          ..write(_t('bot.track_anything_else'));

        return buffer.toString().trim();
    }
  }

  bool _isCancelCommand(String value) {
    final command = value.trim().toLowerCase();

    return command == 'cancel' ||
        command == 'exit' ||
        command == 'إلغاء' ||
        command == 'الغاء';
  }

  void _cancelFlow() {
    final message = ChatMessage(text: _t('bot.track_cancelled'), isUser: false);

    _shownIds.add(message.id);

    setState(() {
      _activeFlow = _ChatFlow.none;
      _showSuggestions = true;
      _messages.add(message);
    });

    _scrollDown();
  }

  // ─────────────────────────────────────────────────────────────
  // Login
  // ─────────────────────────────────────────────────────────────

  Future<void> _showLoginRequired() async {
    _appendBotMessage(_t('bot.login_required_message'));

    final shouldLogin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(_t('bot.login_required_title')),
          content: Text(_t('bot.login_required_description')),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: Text(_t('bot.not_now')),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              icon: const Icon(Icons.login_rounded),
              label: Text(_t('bot.login_now')),
            ),
          ],
        );
      },
    );

    if (shouldLogin != true || !mounted) {
      setState(() {
        _showSuggestions = true;
      });
      return;
    }

    final router = GoRouter.of(context);

    Navigator.pop(context);

    Future.microtask(() {
      router.push('/login');
    });
  }

  // ─────────────────────────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────────────────────────

  void _appendBotMessage(String text) {
    final message = ChatMessage(text: text, isUser: false);

    _shownIds.add(message.id);

    setState(() {
      _messages.add(message);
    });

    _scrollDown();
  }

  void _removePendingMessage() {
    _stopEngagementMessages();

    final pendingId = _pendingAckId;

    if (pendingId == null) return;

    final index = _messages.indexWhere(
      (message) => message.id == pendingId && !message.isUser,
    );

    if (index != -1) {
      _messages.removeAt(index);
    }

    _shownIds.remove(pendingId);
    _pendingAckId = null;
  }

  void _startResponseTimeout() {
    _responseTimeoutTimer?.cancel();

    _responseTimeoutTimer = Timer(_responseTimeout, () {
      if (!mounted || !_waiting) return;

      setState(() {
        _removePendingMessage();

        _messages.add(ChatMessage(text: _t('bot.send_failed'), isUser: false));

        _waiting = false;
        _botTyping = false;
        _showSuggestions = true;
      });

      _scrollDown();
    });
  }

  void _cancelResponseTimeout() {
    _responseTimeoutTimer?.cancel();
    _responseTimeoutTimer = null;
  }

  Future<void> _refresh() async {
    _cancelResponseTimeout();
    _stopEngagementMessages();

    _revealTimer?.cancel();
    _revealTimer = null;
    _revealQueue.clear();
    _revealing = false;

    await _voiceService.stop();

    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }

    _subscriptions.clear();

    // Explicitly close the current Direct Line conversation.
    _bot.reset();

    // Clear saved chat session.
    _sessionNotifier.clear();

    _clearPendingIntent();

    if (!mounted) return;

    setState(() {
      _messages.clear();
      _shownIds.clear();
      _activeFlow = _ChatFlow.none;
      _connecting = true;
      _connected = false;
      _waiting = false;
      _botTyping = false;
      _showSuggestions = true;
      _pendingAckId = null;
    });

    await _boot();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) {
        return;
      }

      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
      );
    });
  }

  // ─────────────────────────────────────────────────────────────
  // UI
  // ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // Keep the auto-disposed voice service alive for the lifetime of this
    // sheet; it is initially obtained with ref.read in initState.
    ref.watch(chatVoiceInputServiceProvider);

    final language = ref.watch(languageProvider);

    final isRTL = language.isRTL;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final screenSize = MediaQuery.sizeOf(context);

    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;

    final availableHeight = screenSize.height - keyboardHeight;

    final maximumHeight = screenSize.height * 0.88;

    final sheetHeight = availableHeight < maximumHeight
        ? availableHeight
        : maximumHeight;

    return Directionality(
      textDirection: isRTL ? ui.TextDirection.rtl : ui.TextDirection.ltr,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(bottom: keyboardHeight),
        child: Container(
          height: sheetHeight,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0D1323) : const Color(0xFFF8F9FD),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : kGradMiddle.withValues(alpha: 0.10),
            ),
          ),
          child: Column(
            children: [
              _buildHeader(isDark),
              Expanded(child: _buildBody(isRTL, isDark)),
              if (_connected && _showSuggestions) _buildSuggestions(isDark),
              if (_connected) _buildInput(isRTL, isDark),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kGradStart, kGradMiddle, kGradEnd],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -50,
            right: -35,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Positioned(
            bottom: -60,
            left: -30,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kGold.withValues(alpha: 0.08),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 12, 16),
              child: Column(
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(17),
                          border: Border.all(
                            color: kGold.withValues(alpha: 0.65),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.22),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: Image.asset(
                            'assets/icons/Obaid_icon.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) {
                              return const Icon(
                                Icons.smart_toy_rounded,
                                color: kGradMiddle,
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _t('bot.title'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.25,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: _connected
                                        ? const Color(0xFF4ADE80)
                                        : _connecting
                                        ? kGold
                                        : Colors.grey,
                                    shape: BoxShape.circle,
                                    boxShadow: _connected
                                        ? [
                                            BoxShadow(
                                              color: const Color(0xFF4ADE80)
                                                  .withValues(alpha: 0.6),
                                              blurRadius: 5,
                                            ),
                                          ]
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _connecting
                                      ? _t('bot.connecting')
                                      : _connected
                                      ? _t('bot.online')
                                      : _t('bot.offline'),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: kGold.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: kGold.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: const Text(
                                    'AI',
                                    style: TextStyle(
                                      color: kGold,
                                      fontSize: 8,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      _headerButton(
                        icon: Icons.refresh_rounded,
                        onTap: _connecting ? null : _refresh,
                      ),
                      const SizedBox(width: 6),
                      _headerButton(
                        icon: Icons.keyboard_arrow_down_rounded,
                        onTap: _waiting ? null : _minimizeChat,
                      ),
                      const SizedBox(width: 6),
                      _headerButton(
                        icon: Icons.close_rounded,
                        onTap: _closeChat,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerButton({required IconData icon, required VoidCallback? onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Icon(
            icon,
            color: onTap == null ? Colors.white38 : Colors.white,
            size: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildSuggestions(bool isDark) {
    final items = _suggestions();
    final isRTL = ref.watch(languageProvider).isRTL;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF11192C) : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : const Color(0xFFE8EAF1),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.045),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: 3,
              end: 3,
              bottom: 8,
            ),
            child: Row(
              children: [
                Container(
                  width: 27,
                  height: 27,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        kGradStart.withValues(alpha: 0.16),
                        kGradEnd.withValues(alpha: 0.08),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    size: 14,
                    color: kGradMiddle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _t('bot.quickAction'),
                    style: TextStyle(
                      color: isDark ? Colors.white70 : const Color(0xFF4A4050),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _suggestionArrow(
                  icon: isRTL
                      ? Icons.arrow_forward_ios_rounded
                      : Icons.arrow_back_ios_new_rounded,
                  isDark: isDark,
                  onTap: () {
                    _scrollSuggestions(false);
                  },
                ),
                const SizedBox(width: 5),
                _suggestionArrow(
                  icon: isRTL
                      ? Icons.arrow_back_ios_new_rounded
                      : Icons.arrow_forward_ios_rounded,
                  isDark: isDark,
                  onTap: () {
                    _scrollSuggestions(true);
                  },
                ),
              ],
            ),
          ),
          SizedBox(
            height: 50,
            child: ScrollConfiguration(
              behavior: const _ChatScrollBehavior(),
              child: ListView.separated(
                controller: _suggestionsScroll,
                primary: false,
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 3),
                itemCount: items.length,
                separatorBuilder: (_, _) {
                  return const SizedBox(width: 8);
                },
                itemBuilder: (_, index) {
                  return _suggestionCard(
                    index: index,
                    text: items[index],
                    isDark: isDark,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _suggestionCard({
    required int index,
    required String text,
    required bool isDark,
  }) {
    final colors = switch (index) {
      0 => const [Color(0xFF2563EB), Color(0xFF60A5FA)],
      1 => const [Color(0xFF7C3AED), Color(0xFFA78BFA)],
      2 => const [Color(0xFF059669), Color(0xFF34D399)],
      _ => const [kGradStart, kGradMiddle],
    };

    final isPrimary = index == 3;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _waiting ? null : () => _handleSuggestion(index, text),
        borderRadius: BorderRadius.circular(15),

        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 160, maxWidth: 235),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              gradient: isPrimary
                  ? LinearGradient(colors: colors)
                  : LinearGradient(
                      colors: [
                        colors.first.withValues(alpha: isDark ? 0.20 : 0.10),
                        colors.last.withValues(alpha: isDark ? 0.10 : 0.04),
                      ],
                    ),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: colors.first.withValues(alpha: isPrimary ? 0.42 : 0.20),
              ),
              boxShadow: isPrimary
                  ? [
                      BoxShadow(
                        color: colors.first.withValues(alpha: 0.22),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 29,
                  height: 29,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: colors),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    _suggestionIcon(index),
                    size: 15,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isPrimary
                          ? Colors.white
                          : isDark
                          ? Colors.white
                          : const Color(0xFF332A39),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 14,
                  color: isPrimary ? Colors.white70 : colors.first,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _suggestionArrow({
    required IconData icon,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Ink(
          width: 29,
          height: 29,
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : const Color(0xFFF3F1F7),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: kGradMiddle.withValues(alpha: 0.14)),
          ),
          child: Icon(icon, size: 12, color: kGradMiddle),
        ),
      ),
    );
  }

  IconData _suggestionIcon(int index) {
    switch (index) {
      case 0:
        return Icons.apps_rounded;
      case 1:
        return Icons.description_outlined;
      case 2:
        return Icons.support_agent_rounded;
      case 3:
        return Icons.track_changes_rounded;
      default:
        return Icons.chat_bubble_outline;
    }
  }

  Widget _buildBody(bool isRTL, bool isDark) {
    if (_connecting) {
      return _buildConnectionLoader(isDark);
    }

    if (!_connected) {
      return _buildConnectionError(isDark);
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [Color(0xFF0D1323), Color(0xFF11192C)]
              : const [Color(0xFFF8F9FD), Color(0xFFF2F4FA)],
        ),
      ),
      child: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(14, 18, 14, 20),
        itemCount: _messages.length + (_botTyping ? 1 : 0),
        itemBuilder: (_, index) {
          if (index == _messages.length) {
            return _typingBubble(isDark);
          }

          return _messageBubble(_messages[index], isDark);
        },
      ),
    );
  }

  Widget _buildConnectionLoader(bool isDark) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              const SizedBox(
                width: 68,
                height: 68,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: kGradMiddle,
                ),
              ),
              _buildBotConversationAvatar(size: 48),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            _t('bot.loading'),
            style: TextStyle(
              color: isDark ? Colors.white70 : const Color(0xFF574E5D),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionError(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.red.withValues(alpha: 0.16)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                color: Colors.redAccent,
                size: 42,
              ),
              const SizedBox(height: 14),
              Text(
                _t('bot.connection_failed'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _refresh,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(_t('bot.retry')),
                style: FilledButton.styleFrom(backgroundColor: kGradMiddle),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _messageBubble(ChatMessage message, bool isDark) {
    final isUser = message.isUser;

    return Padding(
      padding: EdgeInsetsDirectional.only(
        bottom: 14,
        start: isUser ? 38 : 0,
        end: isUser ? 0 : 38,
      ),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            _buildBotConversationAvatar(),
            const SizedBox(width: 8),
          ],

          Flexible(
            child: Column(
              crossAxisAlignment: isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    gradient: isUser
                        ? const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [kGradStart, kGradMiddle, kGradEnd],
                          )
                        : null,
                    color: isUser
                        ? null
                        : isDark
                        ? Colors.white.withValues(alpha: 0.075)
                        : Colors.white,
                    borderRadius: BorderRadiusDirectional.only(
                      topStart: const Radius.circular(18),
                      topEnd: const Radius.circular(18),
                      bottomStart: Radius.circular(isUser ? 18 : 5),
                      bottomEnd: Radius.circular(isUser ? 5 : 18),
                    ),
                    border: isUser
                        ? null
                        : Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : const Color(0xFFE6E3EA),
                          ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: isDark ? 0.18 : 0.055,
                        ),
                        blurRadius: 11,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        child: SelectableText(
                          message.text,
                          style: TextStyle(
                            color: isUser
                                ? Colors.white
                                : isDark
                                ? Colors.white
                                : const Color(0xFF332A39),
                            fontSize: 14,
                            height: 1.46,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (message.isStreaming)
                        AnimatedBuilder(
                          animation: _cursorAnimation,
                          builder: (_, _) {
                            return Opacity(
                              opacity: _cursorAnimation.value,
                              child: Text(
                                ' ▌',
                                style: TextStyle(
                                  color: isUser ? Colors.white70 : kGradMiddle,
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isUser ? _t('bot.you') : _t('bot.assistant_name'),
                  style: TextStyle(
                    color: isDark ? Colors.white30 : Colors.black38,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          if (isUser) ...[
            const SizedBox(width: 8),
            _buildUserConversationAvatar(),
          ],
        ],
      ),
    );
  }

  Future<void> _scrollSuggestions(bool forward) async {
    if (!_suggestionsScroll.hasClients) return;

    final position = _suggestionsScroll.position;

    final distance = forward ? 220.0 : -220.0;

    final target = (_suggestionsScroll.offset + distance).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );

    await _suggestionsScroll.animateTo(
      target,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  Widget _typingBubble(bool isDark) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 12, end: 48),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _buildBotConversationAvatar(),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.07)
                  : Colors.white,
              borderRadius: const BorderRadiusDirectional.only(
                topStart: Radius.circular(18),
                topEnd: Radius.circular(18),
                bottomStart: Radius.circular(5),
                bottomEnd: Radius.circular(18),
              ),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : const Color(0xFFE8E4ED),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var index = 0; index < 3; index++)
                  AnimatedBuilder(
                    animation: _cursorAnimation,
                    builder: (_, _) {
                      final opacity =
                          ((_cursorAnimation.value + index * 0.25) % 1).clamp(
                            0.25,
                            1.0,
                          );

                      return Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: kGradMiddle.withValues(alpha: opacity),
                          shape: BoxShape.circle,
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInput(bool isRTL, bool isDark) {
    final tracking = _activeFlow == _ChatFlow.waitingForReference;
    final confirming = _activeFlow == _ChatFlow.confirmingTracking;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF11192C) : Colors.white,
          border: Border(
            top: BorderSide(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : const Color(0xFFE8EAF1),
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.05),
              blurRadius: 12,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.055)
                      : const Color(0xFFF3F4F8),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: _voiceState.listening
                        ? Colors.red.withValues(alpha: 0.45)
                        : isDark
                        ? Colors.white.withValues(alpha: 0.07)
                        : const Color(0xFFE4E5EC),
                  ),
                ),
                child: TextField(
                  controller: _input,
                  focusNode: _focus,
                  enabled: !_waiting,
                  textDirection: isRTL
                      ? ui.TextDirection.rtl
                      : ui.TextDirection.ltr,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: _voiceState.listening
                        ? _t('bot.listening')
                        : confirming
                        ? _t('bot.confirm_yes_or_no')
                        : tracking
                        ? _t('bot.track_reference_hint')
                        : _t('bot.type_message'),

                    hintStyle: TextStyle(
                      color: isDark ? Colors.white38 : Colors.black38,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      11,
                      4,
                      11,
                    ),
                    suffixIcon: IconButton(
                      onPressed: _waiting ? null : _toggleVoiceInput,
                      icon: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: _voiceState.listening
                              ? Colors.red.withValues(alpha: 0.12)
                              : kGradMiddle.withValues(alpha: 0.09),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _voiceState.listening
                              ? Icons.mic_rounded
                              : Icons.mic_none_rounded,
                          color: _voiceState.listening
                              ? Colors.red
                              : kGradMiddle,
                          size: 19,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: _waiting
                    ? null
                    : const LinearGradient(
                        colors: [kGradStart, kGradMiddle, kGradEnd],
                      ),
                color: _waiting ? Colors.grey.withValues(alpha: 0.25) : null,
                shape: BoxShape.circle,
                boxShadow: _waiting
                    ? null
                    : [
                        BoxShadow(
                          color: kGradMiddle.withValues(alpha: 0.32),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: IconButton(
                onPressed: _waiting ? null : _send,
                icon: Icon(
                  _waiting ? Icons.hourglass_top_rounded : Icons.send_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatScrollBehavior extends MaterialScrollBehavior {
  const _ChatScrollBehavior();

  @override
  Set<ui.PointerDeviceKind> get dragDevices => {
    ...super.dragDevices,
    ui.PointerDeviceKind.touch,
    ui.PointerDeviceKind.mouse,
    ui.PointerDeviceKind.stylus,
  };
}
