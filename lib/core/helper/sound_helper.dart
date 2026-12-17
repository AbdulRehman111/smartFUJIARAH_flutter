// lib/core/utils/sound_helper.dart
import 'package:audioplayers/audioplayers.dart';

class SoundHelper {
  static final AudioPlayer _player = AudioPlayer();

  static Future<void> playSuccessPayment() async {
    try {
      await _player.play(AssetSource('sounds/payment.ogg'));
    } catch (_) {}
  }

  static Future<void> playSuccess() async {
    try {
      await _player.play(AssetSource('sounds/success.ogg'));
    } catch (_) {}
  }
}
