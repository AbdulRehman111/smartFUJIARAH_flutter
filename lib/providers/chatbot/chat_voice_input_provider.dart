import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/services/chatbot/chat_voice_input_service.dart';

final chatVoiceInputServiceProvider =
    Provider.autoDispose<ChatVoiceInputService>((ref) {
      final service = ChatVoiceInputService();

      ref.onDispose(() {
        unawaited(service.dispose());
      });

      return service;
    });
