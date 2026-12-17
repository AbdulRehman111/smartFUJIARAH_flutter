import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

class ChatMessage {
  static int _localIdCounter = 0;

  static String _generateId() {
    return 'local_${DateTime.now().millisecondsSinceEpoch}_${_localIdCounter++}';
  }

  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final MessageStatus status;
  final bool isStreaming;
  final MessageReaction? reaction;

  ChatMessage({
    String? id,
    required this.text,
    required this.isUser,
    DateTime? timestamp,
    this.isStreaming = false,
    this.status = MessageStatus.sent,
    this.reaction,
  }) : id = id ?? _generateId(),
       timestamp = timestamp ?? DateTime.now();

  ChatMessage copyWith({
    String? text,
    bool? isStreaming,
    MessageStatus? status,
    MessageReaction? reaction,
    bool clearReaction = false,
  }) {
    return ChatMessage(
      id: id,
      text: text ?? this.text,
      isUser: isUser,
      timestamp: timestamp,
      isStreaming: isStreaming ?? this.isStreaming,
      status: status ?? this.status,
      reaction: clearReaction ? null : reaction ?? this.reaction,
    );
  }
}

enum MessageStatus { sending, sent, failed }

enum MessageReaction { liked, disliked }

enum BotConnectionState { disconnected, connecting, connected, reconnecting }

class BotService {
  static const String _tokenEndpoint =
      'https://e87b444bdb4def549e52b2b5dcd3af.4c.environment.api.powerplatform.com'
      '/copilotstudio/agenticruntime/botsbyschema/cr000_obaid-_1ZJUhg'
      '/directline/token?api-version=2022-03-01-preview';

  static const String _directLineUrl =
      'https://directline.botframework.com/v3/directline';

  static const Duration _tokenRefreshInterval = Duration(minutes: 12);

  static const Duration _pollInterval = Duration(seconds: 2);

  static const Duration _requestTimeout = Duration(seconds: 15);

  static const Duration _streamIdleTimeout = Duration(seconds: 8);

  static const int _maxRetries = 2;

  String? _conversationId;
  String? _token;
  String? _userId;
  String? _watermark;
  String _locale = 'en-US';

  WebSocketChannel? _webSocket;
  Timer? _tokenRefreshTimer;
  Timer? _pollTimer;

  bool _disposed = false;

  BotConnectionState _connectionState = BotConnectionState.disconnected;

  final Set<String> _processedIds = <String>{};
  final Set<String> _processedStreamChunks = <String>{};
  final Set<String> _sentTexts = <String>{};

  final Map<String, String> _streamBuffers = <String, String>{};

  final Map<String, String> _streamMessageIds = <String, String>{};

  final Map<String, String> _streamTypes = <String, String>{};

  final Map<String, int> _streamSequences = <String, int>{};

  final Map<String, Timer> _streamIdleTimers = <String, Timer>{};

  final _messageController = StreamController<ChatMessage>.broadcast();

  final _updateController = StreamController<ChatMessage>.broadcast();

  final _stateController = StreamController<BotConnectionState>.broadcast();

  final _typingController = StreamController<bool>.broadcast();

  Stream<ChatMessage> get onNewMessage => _messageController.stream;

  Stream<ChatMessage> get onMessageUpdate => _updateController.stream;

  Stream<BotConnectionState> get onStateChange => _stateController.stream;

  Stream<bool> get onTyping => _typingController.stream;

  BotConnectionState get connectionState => _connectionState;

  bool get isConnected => _connectionState == BotConnectionState.connected;

  Future<bool> connect({String locale = 'en-US'}) async {
    if (_disposed) return false;

    if (isConnected && _conversationId != null && _token != null) {
      return true;
    }

    _locale = locale;
    _setConnectionState(BotConnectionState.connecting);

    try {
      _userId = 'sf_${DateTime.now().millisecondsSinceEpoch}';

      _token = await _fetchToken();

      if (_token == null || _token!.isEmpty) {
        _setConnectionState(BotConnectionState.disconnected);
        return false;
      }

      _startTokenRefresh();

      final conversation = await _startConversation();

      if (conversation == null) {
        _setConnectionState(BotConnectionState.disconnected);
        return false;
      }

      _conversationId = conversation['conversationId']?.toString();

      final conversationToken = conversation['token']?.toString();

      if (conversationToken != null && conversationToken.isNotEmpty) {
        _token = conversationToken;
      }

      if (_conversationId == null || _conversationId!.isEmpty) {
        _setConnectionState(BotConnectionState.disconnected);
        return false;
      }

      final streamUrl = conversation['streamUrl']?.toString();

      if (streamUrl != null && streamUrl.isNotEmpty) {
        _connectWebSocket(streamUrl);
      } else {
        _startPolling();
      }

      _setConnectionState(BotConnectionState.connected);

      // Trigger the initial greeting.
      try {
        await _postActivity({
          'type': 'event',
          'name': 'startConversation',
          'locale': _locale,
        });
      } catch (error) {
        debugPrint('Bot greeting event failed: $error');
      }

      return true;
    } catch (error, stack) {
      debugPrint('Bot connection failed: $error');
      debugPrintStack(stackTrace: stack);

      _setConnectionState(BotConnectionState.disconnected);

      return false;
    }
  }

  Future<bool> send(String text, {String? locale}) async {
    final trimmed = text.trim();

    if (trimmed.isEmpty || _disposed) {
      return false;
    }

    final effectiveLocale = locale ?? _locale;
    final normalizedText = trimmed.toLowerCase();

    _sentTexts.add(normalizedText);

    if (_conversationId == null || _token == null || !isConnected) {
      final connected = await connect(locale: effectiveLocale);

      if (!connected) {
        _sentTexts.remove(normalizedText);
        return false;
      }
    }

    try {
      var statusCode = await _postActivity({
        'type': 'message',
        'text': trimmed,
        'textFormat': 'plain',
        'locale': effectiveLocale,
      });

      if (statusCode == 401) {
        final refreshed = await _refreshToken();

        if (!refreshed) {
          _sentTexts.remove(normalizedText);
          return false;
        }

        statusCode = await _postActivity({
          'type': 'message',
          'text': trimmed,
          'textFormat': 'plain',
          'locale': effectiveLocale,
        });
      }

      final success = statusCode == 200 || statusCode == 201;

      if (!success) {
        _sentTexts.remove(normalizedText);
      }

      return success;
    } catch (error, stack) {
      _sentTexts.remove(normalizedText);

      debugPrint('Bot send failed: $error');
      debugPrintStack(stackTrace: stack);

      return false;
    }
  }

  void reset() {
    _pollTimer?.cancel();
    _pollTimer = null;

    _tokenRefreshTimer?.cancel();
    _tokenRefreshTimer = null;

    _webSocket?.sink.close();
    _webSocket = null;

    for (final timer in _streamIdleTimers.values) {
      timer.cancel();
    }

    _streamIdleTimers.clear();
    _streamBuffers.clear();
    _streamMessageIds.clear();
    _streamTypes.clear();
    _streamSequences.clear();

    _processedIds.clear();
    _processedStreamChunks.clear();
    _sentTexts.clear();

    _conversationId = null;
    _token = null;
    _userId = null;
    _watermark = null;

    if (!_typingController.isClosed) {
      _typingController.add(false);
    }

    _setConnectionState(BotConnectionState.disconnected);
  }

  void dispose() {
    if (_disposed) return;

    _disposed = true;
    reset();

    _messageController.close();
    _updateController.close();
    _stateController.close();
    _typingController.close();
  }

  void _setConnectionState(BotConnectionState state) {
    if (_connectionState == state) return;

    _connectionState = state;

    if (!_stateController.isClosed) {
      _stateController.add(state);
    }
  }

  Future<String?> _fetchToken() async {
    for (var attempt = 1; attempt <= _maxRetries; attempt++) {
      try {
        final response = await http
            .get(Uri.parse(_tokenEndpoint))
            .timeout(_requestTimeout);

        debugPrint('Bot token status: ${response.statusCode}');

        if (response.statusCode == 200) {
          final decoded = jsonDecode(response.body);

          if (decoded is Map) {
            final token = decoded['token']?.toString();

            if (token != null && token.isNotEmpty) {
              return token;
            }
          }
        } else {
          debugPrint('Bot token request failed: ${response.statusCode}');
        }
      } catch (error) {
        debugPrint('Bot token attempt $attempt failed: $error');
      }
    }

    return null;
  }

  Future<bool> _refreshToken() async {
    final token = _token;

    if (token == null || token.isEmpty) {
      return false;
    }

    try {
      final response = await http
          .post(
            Uri.parse('$_directLineUrl/tokens/refresh'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(_requestTimeout);

      if (response.statusCode != 200) {
        return false;
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map) return false;

      final refreshedToken = decoded['token']?.toString();

      if (refreshedToken == null || refreshedToken.isEmpty) {
        return false;
      }

      _token = refreshedToken;
      return true;
    } catch (error) {
      debugPrint('Bot token refresh failed: $error');
      return false;
    }
  }

  void _startTokenRefresh() {
    _tokenRefreshTimer?.cancel();

    _tokenRefreshTimer = Timer.periodic(_tokenRefreshInterval, (_) {
      _refreshToken();
    });
  }

  Future<Map<String, dynamic>?> _startConversation() async {
    try {
      final response = await http
          .post(
            Uri.parse('$_directLineUrl/conversations'),
            headers: {
              'Authorization': 'Bearer $_token',
              'Content-Type': 'application/json',
            },
          )
          .timeout(_requestTimeout);

      if (response.statusCode != 200 && response.statusCode != 201) {
        debugPrint(
          'Start conversation failed: '
          '${response.statusCode} ${response.body}',
        );
        return null;
      }

      final decoded = jsonDecode(response.body);

      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (error, stack) {
      debugPrint('Start conversation failed: $error');
      debugPrintStack(stackTrace: stack);
    }

    return null;
  }

  Future<int> _postActivity(Map<String, dynamic> activity) async {
    final conversationId = _conversationId;
    final token = _token;
    final userId = _userId;

    if (conversationId == null || token == null || userId == null) {
      return 400;
    }

    final payload = <String, dynamic>{
      ...activity,
      'from': {'id': userId, 'name': 'User', 'role': 'user'},
    };

    final response = await http
        .post(
          Uri.parse(
            '$_directLineUrl/conversations/'
            '$conversationId/activities',
          ),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(_requestTimeout);

    return response.statusCode;
  }

  void _connectWebSocket(String url) {
    _webSocket?.sink.close();

    try {
      final socket = WebSocketChannel.connect(Uri.parse(url));

      _webSocket = socket;

      socket.stream.listen(
        (rawData) {
          try {
            final payload = rawData is String
                ? rawData
                : rawData is List<int>
                ? utf8.decode(rawData)
                : rawData.toString();

            final decoded = jsonDecode(payload);

            if (decoded is! Map) return;

            final data = Map<String, dynamic>.from(decoded);

            final watermark = data['watermark'];

            if (watermark != null) {
              _watermark = watermark.toString();
            }

            final activities = data['activities'];

            if (activities is List) {
              _handleActivities(activities);
            }
          } catch (error, stack) {
            debugPrint('WebSocket parsing failed: $error');
            debugPrintStack(stackTrace: stack);
          }
        },
        onError: (Object error) {
          debugPrint('WebSocket error; using polling: $error');
          _startPolling();
        },
        onDone: () {
          if (!_disposed && isConnected) {
            debugPrint('WebSocket closed; using polling');
            _startPolling();
          }
        },
        cancelOnError: false,
      );
    } catch (error) {
      debugPrint('WebSocket connection failed: $error');
      _startPolling();
    }
  }

  void _startPolling() {
    if (_disposed) return;

    _pollTimer?.cancel();

    // Fetch immediately, then continue periodically.
    _poll();

    _pollTimer = Timer.periodic(_pollInterval, (_) => _poll());
  }

  Future<void> _poll() async {
    final conversationId = _conversationId;
    final token = _token;

    if (conversationId == null || token == null || _disposed) {
      return;
    }

    try {
      final uri =
          Uri.parse(
            '$_directLineUrl/conversations/'
            '$conversationId/activities',
          ).replace(
            queryParameters: _watermark == null
                ? null
                : {'watermark': _watermark!},
          );

      final response = await http
          .get(uri, headers: {'Authorization': 'Bearer $token'})
          .timeout(_requestTimeout);

      if (response.statusCode == 401) {
        await _refreshToken();
        return;
      }

      if (response.statusCode != 200) {
        return;
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map) return;

      final watermark = decoded['watermark'];

      if (watermark != null) {
        _watermark = watermark.toString();
      }

      final activities = decoded['activities'];

      if (activities is List) {
        _handleActivities(activities);
      }
    } catch (error) {
      debugPrint('Bot polling failed: $error');
    }
  }

  void _handleActivities(List activities) {
    for (final rawActivity in activities) {
      if (rawActivity is! Map) continue;

      final activity = Map<String, dynamic>.from(rawActivity);

      final id = activity['id']?.toString() ?? '';

      final type = activity['type']?.toString().toLowerCase() ?? '';

      final from = activity['from'] is Map
          ? Map<String, dynamic>.from(activity['from'])
          : <String, dynamic>{};

      final fromId = from['id']?.toString() ?? '';

      final fromRole = from['role']?.toString().toLowerCase() ?? '';

      if (fromId == _userId || fromRole == 'user') {
        continue;
      }

      final channelData = activity['channelData'] is Map
          ? Map<String, dynamic>.from(activity['channelData'])
          : <String, dynamic>{};

      final value = activity['value'] is Map
          ? Map<String, dynamic>.from(activity['value'])
          : <String, dynamic>{};

      final streamType =
          (channelData['streamType'] ?? value['streamType'] ?? '')
              .toString()
              .toLowerCase();

      final activityName = activity['name']?.toString().toLowerCase() ?? '';

      final streamId =
          (channelData['streamId'] ?? value['streamId'] ?? activity['streamId'])
              ?.toString();

      final sequence = _parseInt(
        channelData['streamSequence'] ??
            channelData['sequence'] ??
            value['streamSequence'] ??
            value['sequence'],
      );

      final chunk = _extractStreamChunk(
        activity: activity,
        value: value,
        channelData: channelData,
      );

      final isFinal =
          streamType == 'final' ||
          streamType == 'end' ||
          streamType == 'complete' ||
          streamType == 'completed' ||
          value['isFinal'] == true ||
          channelData['isFinal'] == true;

      final isStreamActivity =
          streamId != null ||
          streamType == 'streaming' ||
          streamType == 'informative' ||
          streamType == 'chunk' ||
          streamType == 'delta' ||
          isFinal ||
          activityName.contains('stream') ||
          activityName.contains('chunk');

      debugPrint(
        'Direct Line activity: '
        'type=$type, '
        'streamType=$streamType, '
        'streamId=$streamId, '
        'sequence=$sequence, '
        'textLength=${chunk.length}',
      );

      if (isStreamActivity && (chunk.isNotEmpty || isFinal)) {
        final streamKey =
            streamId ??
            activity['replyToId']?.toString() ??
            (id.isNotEmpty
                ? id
                : 'stream_${DateTime.now().microsecondsSinceEpoch}');

        final previousSequence = _streamSequences[streamKey];

        if (!isFinal &&
            sequence != null &&
            previousSequence != null &&
            sequence <= previousSequence) {
          continue;
        }

        if (sequence != null) {
          _streamSequences[streamKey] = sequence;
        }

        final chunkKey =
            '$streamKey|${sequence ?? chunk.hashCode}|$streamType|$isFinal';

        if (!_processedStreamChunks.add(chunkKey)) {
          continue;
        }

        _handleStreamChunk(
          streamKey: streamKey,
          activityId: id,
          chunk: chunk,
          streamType: streamType,
          isFinal: isFinal,
        );

        continue;
      }

      if (type == 'typing') {
        if (!_typingController.isClosed) {
          _typingController.add(true);
        }
        continue;
      }

      if (type != 'message') continue;

      if (id.isNotEmpty && !_processedIds.add(id)) {
        continue;
      }

      final text = activity['text']?.toString().trim() ?? '';

      if (text.isEmpty) continue;

      if (_sentTexts.remove(text.toLowerCase())) {
        continue;
      }

      if (!_typingController.isClosed) {
        _typingController.add(false);
      }

      final message = ChatMessage(
        id: id.isEmpty ? null : id,
        text: text,
        isUser: false,
      );

      if (!_messageController.isClosed) {
        _messageController.add(message);
      }
    }
  }

  String _extractStreamChunk({
    required Map<String, dynamic> activity,
    required Map<String, dynamic> value,
    required Map<String, dynamic> channelData,
  }) {
    final candidates = <dynamic>[
      activity['text'],
      activity['delta'],
      activity['content'],
      value['delta'],
      value['text'],
      value['content'],
      value['message'],
      channelData['delta'],
      channelData['text'],
      channelData['content'],
      channelData['message'],
    ];

    for (final candidate in candidates) {
      if (candidate == null) continue;

      final text = candidate.toString();

      if (text.isNotEmpty) return text;
    }

    return '';
  }

  void _handleStreamChunk({
    required String streamKey,
    required String activityId,
    required String chunk,
    required String streamType,
    required bool isFinal,
  }) {
    final hadExisting = _streamBuffers.containsKey(streamKey);

    final previous = _streamBuffers[streamKey] ?? '';

    final previousType = _streamTypes[streamKey] ?? '';

    // Informative statuses such as "Searching..." should be
    // replaced when the real answer starts.
    final shouldReplaceInformative =
        previousType == 'informative' && streamType != 'informative';

    final updatedText = shouldReplaceInformative
        ? chunk
        : _mergeStreamText(previous: previous, incoming: chunk);

    final messageId = _streamMessageIds.putIfAbsent(
      streamKey,
      () => activityId.isNotEmpty ? activityId : 'stream_$streamKey',
    );

    _streamBuffers[streamKey] = updatedText;
    _streamTypes[streamKey] = streamType;

    final message = ChatMessage(
      id: messageId,
      text: updatedText,
      isUser: false,
      isStreaming: !isFinal,
    );

    if (!_typingController.isClosed) {
      _typingController.add(false);
    }

    if (!hadExisting) {
      if (!_messageController.isClosed) {
        _messageController.add(message);
      }
    } else {
      if (!_updateController.isClosed) {
        _updateController.add(message);
      }
    }

    _streamIdleTimers.remove(streamKey)?.cancel();

    if (isFinal) {
      _clearStream(streamKey);
    } else {
      _streamIdleTimers[streamKey] = Timer(
        _streamIdleTimeout,
        () => _finishIdleStream(streamKey),
      );
    }
  }

  String _mergeStreamText({
    required String previous,
    required String incoming,
  }) {
    if (incoming.isEmpty) return previous;
    if (previous.isEmpty) return incoming;

    // Cumulative streaming response.
    if (incoming.startsWith(previous)) {
      return incoming;
    }

    // Older or duplicate cumulative chunk.
    if (previous.startsWith(incoming) || previous.endsWith(incoming)) {
      return previous;
    }

    // Delta-only response.
    return '$previous$incoming';
  }

  void _finishIdleStream(String streamKey) {
    final text = _streamBuffers[streamKey];
    final messageId = _streamMessageIds[streamKey];

    if (text == null || text.isEmpty || messageId == null) {
      _clearStream(streamKey);
      return;
    }

    final message = ChatMessage(
      id: messageId,
      text: text,
      isUser: false,
      isStreaming: false,
    );

    if (!_updateController.isClosed) {
      _updateController.add(message);
    }

    if (!_typingController.isClosed) {
      _typingController.add(false);
    }

    _clearStream(streamKey);
  }

  void _clearStream(String streamKey) {
    _streamIdleTimers.remove(streamKey)?.cancel();
    _streamBuffers.remove(streamKey);
    _streamMessageIds.remove(streamKey);
    _streamTypes.remove(streamKey);
    _streamSequences.remove(streamKey);
  }

  int? _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }
}
