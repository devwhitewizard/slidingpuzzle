import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Handles game sound effects.
///
/// Sound playback is optional and fails gracefully when assets are missing or
/// audio is unavailable on the current platform.
class SoundService {
  // ignore: prefer_initializing_formals
  SoundService({bool createPlayers = true}) : _createPlayers = createPlayers;

  final bool _createPlayers;
  AudioPlayer? _movePlayer;
  AudioPlayer? _completePlayer;

  bool _enabled = true;
  bool _initialized = false;

  bool get enabled => _enabled;

  AudioPlayer? get _safeMovePlayer {
    if (!_createPlayers) return null;
    try {
      return _movePlayer ??= AudioPlayer();
    } catch (e) {
      debugPrint('SoundService player create warning: $e');
      return null;
    }
  }

  AudioPlayer? get _safeCompletePlayer {
    if (!_createPlayers) return null;
    try {
      return _completePlayer ??= AudioPlayer();
    } catch (e) {
      debugPrint('SoundService player create warning: $e');
      return null;
    }
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final move = _safeMovePlayer;
      final complete = _safeCompletePlayer;
      if (move == null || complete == null) return;
      await move.setReleaseMode(ReleaseMode.stop);
      await complete.setReleaseMode(ReleaseMode.stop);
      // Preload sources for lower latency.
      await move.setSource(AssetSource('sounds/move.wav'));
      await complete.setSource(AssetSource('sounds/complete.wav'));
    } catch (e) {
      debugPrint('SoundService init warning: $e');
    }
  }

  void setEnabled(bool value) {
    _enabled = value;
  }

  void toggle() {
    _enabled = !_enabled;
  }

  Future<void> playMove() async {
    if (!_enabled) return;
    final player = _safeMovePlayer;
    if (player == null) return;
    await _play(player, 'sounds/move.wav');
  }

  Future<void> playComplete() async {
    if (!_enabled) return;
    final player = _safeCompletePlayer;
    if (player == null) return;
    await _play(player, 'sounds/complete.wav');
  }

  Future<void> _play(AudioPlayer player, String asset) async {
    try {
      await player.stop();
      await player.play(AssetSource(asset));
    } catch (e) {
      // Missing asset or unsupported platform: ignore gracefully.
      debugPrint('SoundService playback warning: $e');
    }
  }

  Future<void> dispose() async {
    try {
      await _movePlayer?.dispose();
      await _completePlayer?.dispose();
    } catch (e) {
      debugPrint('SoundService dispose warning: $e');
    }
  }
}



