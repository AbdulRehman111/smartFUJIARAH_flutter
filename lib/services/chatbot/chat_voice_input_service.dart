import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class ChatVoiceState {
  final bool available;
  final bool initialized;
  final bool listening;
  final String? error;

  const ChatVoiceState({
    this.available = false,
    this.initialized = false,
    this.listening = false,
    this.error,
  });

  ChatVoiceState copyWith({
    bool? available,
    bool? initialized,
    bool? listening,
    String? error,
    bool clearError = false,
  }) {
    return ChatVoiceState(
      available: available ?? this.available,
      initialized: initialized ?? this.initialized,
      listening: listening ?? this.listening,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class ChatVoiceInputService {
  final stt.SpeechToText _speech = stt.SpeechToText();

  final StreamController<ChatVoiceState> _stateController =
      StreamController<ChatVoiceState>.broadcast();

  final StreamController<String> _transcriptController =
      StreamController<String>.broadcast();
  final StreamController<String> _finalTranscriptController =
      StreamController<String>.broadcast();

  ChatVoiceState _state = const ChatVoiceState();

  String _baseText = '';
  bool _disposed = false;

  Stream<ChatVoiceState> get stateStream => _stateController.stream;

  Stream<String> get transcriptStream => _transcriptController.stream;

  Stream<String> get finalTranscriptStream => _finalTranscriptController.stream;

  ChatVoiceState get state => _state;

  bool get isListening => _state.listening;

  Future<bool> initialize() async {
    if (_disposed) return false;

    if (_state.initialized) {
      return _state.available;
    }

    try {
      final available = await _speech.initialize(
        onStatus: _handleStatus,
        onError: (error) {
          _emitState(_state.copyWith(listening: false, error: error.errorMsg));
        },
      );

      _emitState(
        ChatVoiceState(
          available: available,
          initialized: true,
          listening: false,
        ),
      );

      return available;
    } catch (error, stack) {
      debugPrint('Voice initialization failed: $error');
      debugPrintStack(stackTrace: stack);

      _emitState(
        ChatVoiceState(
          available: false,
          initialized: true,
          listening: false,
          error: error.toString(),
        ),
      );

      return false;
    }
  }

  Future<bool> start({
    required String languageCode,
    String existingText = '',
  }) async {
    if (_disposed) return false;

    final available = await initialize();

    if (!available) {
      _emitState(
        _state.copyWith(listening: false, error: 'voice_not_available'),
      );

      return false;
    }

    if (_state.listening) {
      return true;
    }

    _baseText = existingText.trim();

    _emitState(_state.copyWith(listening: true, clearError: true));

    try {
      final localeId = await _resolveLocale(languageCode);
      await _speech.listen(
        listenOptions: stt.SpeechListenOptions(
          localeId: localeId,
          listenMode: stt.ListenMode.dictation,
          partialResults: true,
          cancelOnError: true,
        ),
        onResult: (result) {
          if (_disposed) return;

          final recognized = result.recognizedWords.trim();

          final combined = <String>[
            if (_baseText.isNotEmpty) _baseText,
            if (recognized.isNotEmpty) recognized,
          ].join(' ');

          if (!_transcriptController.isClosed) {
            _transcriptController.add(combined);
          }

          if (result.finalResult) {
            if (combined.isNotEmpty && !_finalTranscriptController.isClosed) {
              _finalTranscriptController.add(combined);
            }
            _emitState(_state.copyWith(listening: false));
          }
        },
      );

      return true;
    } catch (error, stack) {
      debugPrint('Unable to start voice input: $error');
      debugPrintStack(stackTrace: stack);

      _emitState(_state.copyWith(listening: false, error: error.toString()));

      return false;
    }
  }

  Future<String?> _resolveLocale(String languageCode) async {
    final requestedLanguage = languageCode.toLowerCase().split(
      RegExp('[-_]'),
    )[0];
    try {
      final locales = await _speech.locales();
      for (final locale in locales) {
        if (locale.localeId.toLowerCase() ==
            (requestedLanguage == 'ar' ? 'ar_ae' : 'en_us')) {
          return locale.localeId;
        }
      }
      for (final locale in locales) {
        if (locale.localeId.toLowerCase().startsWith('${requestedLanguage}_') ||
            locale.localeId.toLowerCase().startsWith('$requestedLanguage-')) {
          return locale.localeId;
        }
      }
    } catch (error) {
      debugPrint('Unable to read speech locales: ${error.runtimeType}');
    }

    // Let the operating system choose its default if it lacks this language.
    return null;
  }

  Future<void> stop() async {
    if (_disposed) return;

    try {
      await _speech.stop();
    } catch (error) {
      debugPrint('Unable to stop voice input: $error');
    } finally {
      _emitState(_state.copyWith(listening: false));
    }
  }

  Future<void> cancel() async {
    if (_disposed) return;

    try {
      await _speech.cancel();
    } catch (error) {
      debugPrint('Unable to cancel voice input: $error');
    } finally {
      _baseText = '';

      _emitState(_state.copyWith(listening: false));
    }
  }

  void clearError() {
    _emitState(_state.copyWith(clearError: true));
  }

  void _handleStatus(String status) {
    if (_disposed) return;

    final normalized = status.toLowerCase();

    if (normalized == 'done' || normalized == 'notlistening') {
      _emitState(_state.copyWith(listening: false));
    } else if (normalized == 'listening') {
      _emitState(_state.copyWith(listening: true));
    }
  }

  void _emitState(ChatVoiceState state) {
    if (_disposed) return;

    _state = state;

    if (!_stateController.isClosed) {
      _stateController.add(state);
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;

    try {
      await _speech.cancel();
    } catch (_) {}

    _disposed = true;

    await _stateController.close();
    await _transcriptController.close();
    await _finalTranscriptController.close();
  }
}
