import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Sons de réussite et d'échec du jeu.
class AudioService {
  static const String successAsset = 'sounds/success.wav';
  static const String errorAsset = 'sounds/error.wav';

  AudioPlayer? _player;
  bool _initialized = false;

  bool get isInitialized => _initialized;

  Future<void> init() async {
    try {
      final AudioPlayer player = _player ??= AudioPlayer();
      await player.setReleaseMode(ReleaseMode.stop);
      _initialized = true;
    } catch (error) {
      _initialized = false;
      if (kDebugMode) {
        debugPrint('AudioService indisponible : $error');
      }
    }
  }

  Future<void> playSuccess() => _play(successAsset);

  Future<void> playError() => _play(errorAsset);

  Future<void> _play(String asset) async {
    final AudioPlayer? player = _player;
    if (!_initialized || player == null) return;
    try {
      await player.stop();
      await player.play(AssetSource(asset));
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Lecture audio impossible ($asset) : $error');
      }
    }
  }

  Future<void> dispose() async {
    try {
      await _player?.dispose();
    } catch (_) {
      // Rien à faire : le lecteur est déjà libéré.
    }
    _player = null;
    _initialized = false;
  }
}
