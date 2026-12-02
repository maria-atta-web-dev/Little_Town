library;

import 'dart:ui' as ui;

/// Type of season in the game.
enum SeasonType { spring, summer, autumn, winter }

/// Static data definition for a season.
class SeasonData {
  const SeasonData({
    required this.type,
    required this.name,
    required this.description,
    required this.color,
    required this.grassColor,
    required this.treeColor,
    required this.durationSeconds,
    this.cropMultiplier = 1.0,
    this.waterBonus = 0.0,
  });

  final SeasonType type;
  final String name;
  final String description;
  final ui.Color color;
  final ui.Color grassColor;
  final ui.Color treeColor;
  final int durationSeconds;
  final double cropMultiplier;
  final double waterBonus;
}

/// Contract of the season feature module.
abstract class SeasonFeature {
  /// Current season type.
  SeasonType get currentSeason;

  /// Current season data.
  SeasonData get seasonData;

  /// Seconds remaining in the current season.
  int get secondsRemaining;

  /// Whether crops grow faster in this season.
  double get cropGrowthMultiplier => seasonData.cropMultiplier;

  /// Whether watering provides extra bonus in this season.
  double get waterBonus => seasonData.waterBonus;

  /// Advances the season simulation by [dt] seconds.
  void advance(double dt);

  /// Forces a specific [seasonType].
  void setSeason(SeasonType type);

  /// Returns the next season in the cycle.
  SeasonType nextSeason();

  /// Serializes season state to JSON.
  Map<String, dynamic> toJson();

  /// Restores season state from JSON.
  void fromJson(Map<String, dynamic> json);
}

/// Concrete implementation of [SeasonFeature].
class SeasonFeatureImpl implements SeasonFeature {
  SeasonFeatureImpl();

  static const Map<SeasonType, SeasonData> _seasonData = {
    SeasonType.spring: SeasonData(
      type: SeasonType.spring,
      name: 'Spring',
      description: 'A time of renewal and growth.',
      color: ui.Color(0xFF8BC34A),
      grassColor: ui.Color(0xFF689F38),
      treeColor: ui.Color(0xFF4CAF50),
      durationSeconds: 3600,
      cropMultiplier: 1.1,
      waterBonus: 0.1,
    ),
    SeasonType.summer: SeasonData(
      type: SeasonType.summer,
      name: 'Summer',
      description: 'Long sunny days and warm weather.',
      color: ui.Color(0xFFFFD54F),
      grassColor: ui.Color(0xFF689F38),
      treeColor: ui.Color(0xFF33691E),
      durationSeconds: 3600,
      cropMultiplier: 1.2,
      waterBonus: -0.1,
    ),
    SeasonType.autumn: SeasonData(
      type: SeasonType.autumn,
      name: 'Autumn',
      description: 'Cooler weather and falling leaves.',
      color: ui.Color(0xFFE53935),
      grassColor: ui.Color(0xFF8D6E63),
      treeColor: ui.Color(0xFF795548),
      durationSeconds: 3600,
      cropMultiplier: 0.9,
      waterBonus: 0.0,
    ),
    SeasonType.winter: SeasonData(
      type: SeasonType.winter,
      name: 'Winter',
      description: 'Cold days and dormant fields.',
      color: ui.Color(0xFF42A5F5),
      grassColor: ui.Color(0xFFB0BEC5),
      treeColor: ui.Color(0xFF90A4AE),
      durationSeconds: 3600,
      cropMultiplier: 0.7,
      waterBonus: 0.2,
    ),
  };

  SeasonType _currentSeason = SeasonType.spring;
  int _secondsRemaining = 3600;

  @override
  SeasonType get currentSeason => _currentSeason;

  @override
  SeasonData get seasonData => _seasonData[_currentSeason]!;

  @override
  double get cropGrowthMultiplier => seasonData.cropMultiplier;

  @override
  double get waterBonus => seasonData.waterBonus;

  @override
  int get secondsRemaining => _secondsRemaining;

  @override
  void advance(double dt) {
    _secondsRemaining = (_secondsRemaining - dt.toInt()).clamp(
      0,
      _secondsRemaining,
    );

    if (_secondsRemaining <= 0) {
      setSeason(nextSeason());
    }
  }

  @override
  void setSeason(SeasonType type) {
    _currentSeason = type;
    _secondsRemaining = seasonData.durationSeconds;
  }

  @override
  SeasonType nextSeason() {
    switch (_currentSeason) {
      case SeasonType.spring:
        return SeasonType.summer;
      case SeasonType.summer:
        return SeasonType.autumn;
      case SeasonType.autumn:
        return SeasonType.winter;
      case SeasonType.winter:
        return SeasonType.spring;
    }
  }

  @override
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'currentSeason': _currentSeason.index,
      'secondsRemaining': _secondsRemaining,
    };
  }

  @override
  void fromJson(Map<String, dynamic> json) {
    _currentSeason = SeasonType.values[json['currentSeason'] as int];
    _secondsRemaining = json['secondsRemaining'] as int;
  }
}
