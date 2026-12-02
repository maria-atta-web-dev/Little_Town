import 'dart:convert';

import 'package:hive/hive.dart';
import 'package:my_little_town/core/constants/app_constants.dart';
import 'package:my_little_town/features/settings/settings.dart';

/// Music volume level (0.0 = silent, 1.0 = full).
const double kDefaultMusicVolume = 0.7;

/// Sound effects volume level (0.0 = silent, 1.0 = full).
const double kDefaultSfxVolume = 0.8;

/// Whether vibration is enabled by default.
const bool kDefaultVibrationEnabled = true;

/// Selected language code by default.
const String kDefaultLanguageCode = 'en';

/// Hive box name for persisting settings.
const String kSettingsBoxName = 'game_settings';

/// Hive key for the serialized settings map.
const String kSettingsBoxKey = 'settings';

/// Concrete implementation of [SettingsFeature] with persistence via Hive.
///
/// Settings are serialized as a JSON map inside a dedicated Hive box so they
/// survive application restarts independently of the player save.
class SettingsFeatureImpl implements PersistedSettingsFeature {
  SettingsFeatureImpl({HiveInterface? hive})
    : _hive = hive ?? const HiveAdapter();

  final HiveInterface _hive;

  double _musicVolume = kDefaultMusicVolume;
  double _sfxVolume = kDefaultSfxVolume;
  bool _isMuted = false;
  bool _vibrationEnabled = kDefaultVibrationEnabled;
  String _languageCode = kDefaultLanguageCode;

  bool _loaded = false;

  @override
  double get musicVolume => _musicVolume;

  @override
  double get sfxVolume => _sfxVolume;

  @override
  bool get isMuted => _isMuted;

  @override
  bool get vibrationEnabled => _vibrationEnabled;

  @override
  String get languageCode => _languageCode;

  /// Effective music volume after applying mute.
  double get effectiveMusicVolume => _isMuted ? 0.0 : _musicVolume;

  /// Effective SFX volume after applying mute.
  double get effectiveSfxVolume => _isMuted ? 0.0 : _sfxVolume;

  /// Loads settings from local storage. Safe to call multiple times.
  Future<void> load() async {
    if (_loaded) return;

    try {
      final box = await _hive.openBox<String>(kSettingsBoxName);
      final raw = box.get(kSettingsBoxKey);
      if (raw != null) {
        final decoded = jsonDecode(raw.toString()) as Map<String, dynamic>;
        _musicVolume = _readDouble(
          decoded,
          'musicVolume',
          kDefaultMusicVolume,
        ).clamp(0.0, 1.0);
        _sfxVolume = _readDouble(
          decoded,
          'sfxVolume',
          kDefaultSfxVolume,
        ).clamp(0.0, 1.0);
        _isMuted = _readBool(decoded, 'isMuted', false);
        _vibrationEnabled = _readBool(
          decoded,
          'vibrationEnabled',
          kDefaultVibrationEnabled,
        );
        _languageCode = _readString(
          decoded,
          'languageCode',
          kDefaultLanguageCode,
        );
      }
    } catch (_) {
      // Corrupt settings — use defaults.
      _musicVolume = kDefaultMusicVolume;
      _sfxVolume = kDefaultSfxVolume;
      _isMuted = false;
      _vibrationEnabled = kDefaultVibrationEnabled;
      _languageCode = kDefaultLanguageCode;
    }

    _loaded = true;
  }

  /// Persists current settings to local storage.
  Future<void> save() async {
    if (!_loaded) await load();

    final box = await _hive.openBox<String>(kSettingsBoxName);
    await box.put(
      kSettingsBoxKey,
      jsonEncode({
        'musicVolume': _musicVolume,
        'sfxVolume': _sfxVolume,
        'isMuted': _isMuted,
        'vibrationEnabled': _vibrationEnabled,
        'languageCode': _languageCode,
      }),
    );
  }

  @override
  void setMusicVolume(double volume) {
    _musicVolume = volume.clamp(0.0, 1.0);
  }

  @override
  void setSfxVolume(double volume) {
    _sfxVolume = volume.clamp(0.0, 1.0);
  }

  @override
  void setMuted(bool muted) {
    _isMuted = muted;
  }

  @override
  void setVibrationEnabled(bool enabled) {
    _vibrationEnabled = enabled;
  }

  @override
  void setLanguageCode(String code) {
    _languageCode = code;
  }

  double _readDouble(Map<String, dynamic> map, String key, double fallback) {
    final value = map[key];
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }

  bool _readBool(Map<String, dynamic> map, String key, bool fallback) {
    final value = map[key];
    if (value is bool) return value;
    return fallback;
  }

  String _readString(Map<String, dynamic> map, String key, String fallback) {
    final value = map[key];
    if (value is String) return value;
    return fallback;
  }
}

/// Hive interface abstraction for testability.
abstract class HiveInterface {
  Future<BoxInterface> openBox<T>(String name);
}

/// Box interface abstraction for testability.
abstract class BoxInterface {
  dynamic get(Object? key);
  Future<void> put(Object? key, dynamic value);
}

/// Adapts package:hive to the [HiveInterface]/[BoxInterface] abstractions.
class HiveAdapter implements HiveInterface {
  const HiveAdapter();

  @override
  Future<BoxInterface> openBox<T>(String name) async {
    final box = await Hive.openBox<T>(name);
    return _BoxAdapter(box);
  }
}

/// Adapts package:hive Box to [BoxInterface].
class _BoxAdapter implements BoxInterface {
  _BoxAdapter(this._box);

  final Box _box;

  @override
  dynamic get(Object? key) => _box.get(key);

  @override
  Future<void> put(Object? key, dynamic value) async {
    await _box.put(key, value);
  }
}

/// Extended contract of [SettingsFeature] with persistence operations.
abstract class PersistedSettingsFeature implements SettingsFeature {
  /// Loads settings from local storage.
  Future<void> load();

  /// Persists current settings to local storage.
  Future<void> save();
}
