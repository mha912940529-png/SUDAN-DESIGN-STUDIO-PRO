import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

// صوت الافتتاحية. يتبع وضع الصامت في الهاتف ولا يوقف موسيقى المستخدم
class IntroSound {
  AudioPlayer? _player;
  bool _closed = false;

  Future<void> play(Duration from) async {
    try {
      final player = _player ??= AudioPlayer();
      await player.setAudioContext(AudioContext(
        android: const AudioContextAndroid(
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.assistanceSonification,
          audioFocus: AndroidAudioFocus.none,
        ),
      ));
      if (_closed) return;
      await player.play(AssetSource('sounds/intro.wav'), position: from);
    } catch (e) {
      // الصوت إضافة: تعذره لا يوقف الافتتاحية
      debugPrint('Intro sound failed: $e');
    }
  }

  Future<void> stop() async {
    try {
      await _player?.stop();
    } catch (e) {
      debugPrint('Intro sound failed: $e');
    }
  }

  Future<void> dispose() async {
    _closed = true;
    try {
      await _player?.dispose();
    } catch (e) {
      debugPrint('Intro sound failed: $e');
    }
    _player = null;
  }
}
