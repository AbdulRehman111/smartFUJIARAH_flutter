import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/services/chatbot/bot_service.dart';

// Use a factory so each sheet opening gets a fresh or reset service
final botServiceProvider = Provider<BotService>((ref) {
  final service = BotService();

  ref.onDispose(service.dispose);

  return service;
});
