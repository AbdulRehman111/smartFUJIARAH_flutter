import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/widgets/voice_assistant.dart';

final voiceServicesProvider = StateProvider<List<VoiceServiceCommand>>(
  (ref) => const <VoiceServiceCommand>[],
);

void registerServicesForVoice(
  WidgetRef ref,
  List<Map<String, dynamic>> services, {
  required String userId,
  required String customerType,
  required String userName,
  required String languageCode,
}) {
  final commands = services.map((service) {
    return VoiceServiceCommand.fromMap(
      service,
      applyArguments: {
        'baseUrl': service['baseUrl']?.toString() ?? '',
        'userId': userId,
        'customerType': customerType,
        'userName': userName,
        'lang': languageCode,
        'serviceName': service['serviceName']?.toString(),
        'serviceIcon': service['serviceIcon']?.toString(),
      },
    );
  }).toList();

  ref.read(voiceServicesProvider.notifier).state = commands;
}

void clearVoiceServices(WidgetRef ref) {
  ref.read(voiceServicesProvider.notifier).state = const [];
}
