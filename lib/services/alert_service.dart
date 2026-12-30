import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// 階段結束時的提示音介面（測試時可以替換成假的）。
abstract class AlertService {
  Future<void> chime();

  /// 釋放底層播放器資源。
  Future<void> dispose();
}

/// 用 audioplayers 播放內建的鐘聲（支援 macOS/Windows/iOS/Android/Web）。
class AudioAlertService implements AlertService {
  final AudioPlayer _player = AudioPlayer();

  @override
  Future<void> chime() async {
    try {
      await _player.stop();
      await _player.play(AssetSource('sounds/bell.wav'));
    } catch (error) {
      debugPrint('播放提示音失敗：$error');
    }
  }

  @override
  Future<void> dispose() => _player.dispose();
}
