/// Settings feature module.
///
/// Provides game settings with local persistence: music volume, SFX volume,
/// mute, vibration, language, and cloud sync status.
library;

export 'settings_impl.dart';

/// Contract of the settings feature module.
abstract class SettingsFeature {
  /// Music volume level (0.0 = silent, 1.0 = full).
  double get musicVolume;

  /// Sound effects volume level (0.0 = silent, 1.0 = full).
  double get sfxVolume;

  /// Whether the game audio is currently muted.
  bool get isMuted;

  /// Whether vibration feedback is enabled.
  bool get vibrationEnabled;

  /// Selected language code (e.g. 'en', 'es').
  String get languageCode;

  /// Effective music volume after applying mute.
  double get effectiveMusicVolume;

  /// Effective SFX volume after applying mute.
  double get effectiveSfxVolume;

  /// Sets music volume (0.0–1.0).
  void setMusicVolume(double volume);

  /// Sets SFX volume (0.0–1.0).
  void setSfxVolume(double volume);

  /// Sets mute state.
  void setMuted(bool muted);

  /// Sets vibration enabled state.
  void setVibrationEnabled(bool enabled);

  /// Sets language code.
  void setLanguageCode(String code);
}

/// Extended contract of [SettingsFeature] with persistence operations.
abstract class PersistedSettingsFeature implements SettingsFeature {
  /// Loads settings from local storage.
  Future<void> load();

  /// Persists current settings to local storage.
  Future<void> save();
}
