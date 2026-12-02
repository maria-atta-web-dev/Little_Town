import 'dart:async';

import 'package:flutter/foundation.dart';

/// Centralized audio manager for My Little Town: Pixel Days.
///
/// Manages background music and sound effects with separate volume controls,
/// mute support, and lifecycle management. Audio assets are not bundled with
/// this release — callers should check [hasAudioAssets] before attempting
/// playback. When assets are unavailable, all methods are no-ops so the game
/// remains fully functional without audio.
class AudioManager {
  AudioManager._internal();

  static final AudioManager instance = AudioManager._internal();

  double _musicVolume = 0.7;
  double _sfxVolume = 0.8;
  bool _isMuted = false;

  StreamSubscription? _musicSubscription;
  bool _musicPlaying = false;
  String? _currentMusicTrack;

  /// Whether audio asset files are available for playback.
  ///
  /// This release does not bundle audio assets. Set to `true` when audio
  /// files are added to `pubspec.yaml` and loaded.
  bool get hasAudioAssets => false;

  /// Current music volume (0.0–1.0).
  double get musicVolume => _musicVolume;

  /// Current SFX volume (0.0–1.0).
  double get sfxVolume => _sfxVolume;

  /// Whether all audio is muted.
  bool get isMuted => _isMuted;

  /// Whether music is currently playing.
  bool get isMusicPlaying => _musicPlaying;

  /// Effective music volume after applying mute.
  double get effectiveMusicVolume => _isMuted ? 0.0 : _musicVolume;

  /// Effective SFX volume after applying mute.
  double get effectiveSfxVolume => _isMuted ? 0.0 : _sfxVolume;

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

  /// Plays background music [trackId]. Loops by default.
  ///
  /// No-op when no audio assets are available.
  Future<void> playMusic(String trackId, {bool loop = true}) async {
    if (!hasAudioAssets) {
      if (kDebugMode) {
        debugPrint(
          'AudioManager: playMusic($trackId) - no audio assets available',
        );
      }
      return;
    }
    _currentMusicTrack = trackId;
    _musicPlaying = true;
    _applyMusicVolume();
  }

  /// Stops background music.
  Future<void> stopMusic() async {
    if (!hasAudioAssets) return;
    _musicPlaying = false;
    _currentMusicTrack = null;
    _musicSubscription?.cancel();
    _musicSubscription = null;
  }

  /// Pauses background music.
  Future<void> pauseMusic() async {
    if (!hasAudioAssets) return;
    _musicPlaying = false;
  }

  /// Resumes background music.
  Future<void> resumeMusic() async {
    if (!hasAudioAssets || _currentMusicTrack == null) return;
    _musicPlaying = true;
    _applyMusicVolume();
  }

  /// Plays a sound effect [sfxId].
  ///
  /// No-op when no audio assets are available.
  Future<void> playSfx(String sfxId) async {
    if (!hasAudioAssets) {
      if (kDebugMode) {
        debugPrint('AudioManager: playSfx($sfxId) - no audio assets available');
      }
      return;
    }
  }

  /// Disposes all audio resources.
  Future<void> dispose() async {
    await stopMusic();
  }

  void _applyMusicVolume() {
    if (!hasAudioAssets) return;
    // Volume applied to the active audio player when assets are available.
  }
}
