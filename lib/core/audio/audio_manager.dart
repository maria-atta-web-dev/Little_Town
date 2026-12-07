import 'dart:async';
import 'dart:io' show Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Centralized audio manager for My Little Town: Pixel Days.
///
/// Manages distinct looping main-menu and gameplay music tracks plus UI and
/// gameplay sound effects using bundled WAV assets in `assets/audio/`.
class AudioManager {
  AudioManager._internal();

  static final AudioManager instance = AudioManager._internal();

  static const String menuMusicTrack = 'bgm_menu';
  static const String gameplayMusicTrack = 'bgm_gameplay';

  static const Map<String, String> _musicAssets = {
    'bgm_menu': 'audio/bgm_menu.wav',
    'bgm_gameplay': 'audio/bgm_gameplay.wav',
    'bgm_cozy_town': 'audio/bgm_gameplay.wav',
    'town_theme': 'audio/bgm_gameplay.wav',
    'farm_day': 'audio/bgm_gameplay.wav',
  };

  static const Map<String, String> _sfxAssets = {
    'click': 'audio/sfx_click.wav',
    'sfx_click': 'audio/sfx_click.wav',
    'hoe': 'audio/sfx_hoe.wav',
    'sfx_hoe': 'audio/sfx_hoe.wav',
    'water': 'audio/sfx_water.wav',
    'sfx_water': 'audio/sfx_water.wav',
    'harvest': 'audio/sfx_harvest.wav',
    'sfx_harvest': 'audio/sfx_harvest.wav',
    'coin': 'audio/sfx_coin.wav',
    'sfx_coin': 'audio/sfx_coin.wav',
    'cook': 'audio/sfx_cook.wav',
    'sfx_cook': 'audio/sfx_cook.wav',
    'wash': 'audio/sfx_wash.wav',
    'sfx_wash': 'audio/sfx_wash.wav',
    'sleep': 'audio/sfx_sleep.wav',
    'sfx_sleep': 'audio/sfx_sleep.wav',
    'animal': 'audio/sfx_animal.wav',
    'sfx_animal': 'audio/sfx_animal.wav',
  };

  double _musicVolume = 0.7;
  double _sfxVolume = 0.8;
  bool _isMuted = false;

  AudioPlayer? _musicPlayer;
  AudioPlayer? _sfxPlayer;
  bool _musicPlaying = false;
  String? _currentMusicTrack;
  int _musicRequestEpoch = 0;

  /// Whether bundled audio assets are available for playback.
  bool get hasAudioAssets => true;

  /// Current music volume (0.0–1.0).
  double get musicVolume => _musicVolume;

  /// Current SFX volume (0.0–1.0).
  double get sfxVolume => _sfxVolume;

  /// Whether all audio is muted.
  bool get isMuted => _isMuted;

  /// Whether music is currently playing.
  bool get isMusicPlaying => _musicPlaying;

  /// Currently selected background music track id, if any.
  String? get currentMusicTrack => _currentMusicTrack;

  /// Effective music volume after applying mute.
  double get effectiveMusicVolume => _isMuted ? 0.0 : _musicVolume;

  /// Effective SFX volume after applying mute.
  double get effectiveSfxVolume => _isMuted ? 0.0 : _sfxVolume;

  bool get _isHeadlessTest {
    if (kIsWeb) return false;
    try {
      return Platform.environment['FLUTTER_TEST'] == 'true';
    } catch (_) {
      return false;
    }
  }

  AudioPlayer? _ensureMusicPlayer() {
    if (_isHeadlessTest) return null;
    if (_musicPlayer != null) return _musicPlayer;
    return runZonedGuarded<AudioPlayer?>(() {
      final player = AudioPlayer(playerId: 'bgm_main');
      unawaited(player.setReleaseMode(ReleaseMode.loop));
      _musicPlayer = player;
      return player;
    }, (_, _) {});
  }

  AudioPlayer? _ensureSfxPlayer() {
    if (_isHeadlessTest) return null;
    if (_sfxPlayer != null) return _sfxPlayer;
    return runZonedGuarded<AudioPlayer?>(() {
      final player = AudioPlayer(playerId: 'sfx_main');
      unawaited(player.setReleaseMode(ReleaseMode.stop));
      _sfxPlayer = player;
      return player;
    }, (_, _) {});
  }

  /// Sets music volume (0.0–1.0).
  void setMusicVolume(double volume) {
    _musicVolume = volume.clamp(0.0, 1.0);
    _applyMusicVolume();
  }

  /// Sets SFX volume (0.0–1.0).
  void setSfxVolume(double volume) {
    _sfxVolume = volume.clamp(0.0, 1.0);
  }

  /// Sets mute state.
  void setMuted(bool muted) {
    _isMuted = muted;
    _applyMusicVolume();
  }

  /// Switches cleanly to background music [trackId] without overlapping prior tracks.
  Future<void> playMusic(String trackId, {bool loop = true}) async {
    final assetPath =
        _musicAssets[trackId] ?? _musicAssets[gameplayMusicTrack]!;
    if (_musicPlaying && _currentMusicTrack == trackId) {
      _applyMusicVolume();
      return;
    }
    final requestEpoch = ++_musicRequestEpoch;
    _currentMusicTrack = trackId;
    _musicPlaying = true;
    final player = _ensureMusicPlayer();
    if (player == null) return;
    try {
      await player.stop();
      if (requestEpoch != _musicRequestEpoch || !_musicPlaying) return;
      await player.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
      await player.setVolume(effectiveMusicVolume);
      await player.play(AssetSource(assetPath));
    } catch (_) {}
  }

  /// Stops background music.
  Future<void> stopMusic() async {
    _musicRequestEpoch++;
    _musicPlaying = false;
    _currentMusicTrack = null;
    final player = _musicPlayer;
    if (player == null) return;
    try {
      await player.stop();
    } catch (_) {}
  }

  /// Pauses background music.
  Future<void> pauseMusic() async {
    _musicRequestEpoch++;
    _musicPlaying = false;
    final player = _musicPlayer;
    if (player == null) return;
    try {
      await player.pause();
    } catch (_) {}
  }

  /// Resumes background music.
  Future<void> resumeMusic() async {
    if (_currentMusicTrack == null) return;
    final track = _currentMusicTrack!;
    final requestEpoch = ++_musicRequestEpoch;
    _musicPlaying = true;
    final player = _ensureMusicPlayer();
    if (player == null) return;
    try {
      await player.setVolume(effectiveMusicVolume);
      await player.resume();
      if (requestEpoch != _musicRequestEpoch) return;
    } catch (_) {
      await playMusic(track);
    }
  }

  /// Plays a sound effect [sfxId].
  Future<void> playSfx(String sfxId) async {
    if (_isMuted || effectiveSfxVolume <= 0.0) return;
    final assetPath = _sfxAssets[sfxId];
    if (assetPath == null) return;
    final player = _ensureSfxPlayer();
    if (player == null) return;
    try {
      await player.stop();
      await player.setVolume(effectiveSfxVolume);
      await player.play(AssetSource(assetPath));
    } catch (_) {}
  }

  /// Plays the cozy UI button click sound effect.
  Future<void> playClick() => playSfx('click');

  /// Disposes all audio resources.
  Future<void> dispose() async {
    await stopMusic();
    try {
      await _musicPlayer?.dispose();
    } catch (_) {}
    try {
      await _sfxPlayer?.dispose();
    } catch (_) {}
    _musicPlayer = null;
    _sfxPlayer = null;
  }

  void _applyMusicVolume() {
    final player = _musicPlayer;
    if (player == null) return;
    try {
      unawaited(player.setVolume(effectiveMusicVolume));
    } catch (_) {}
  }
}
