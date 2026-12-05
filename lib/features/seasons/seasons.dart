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
  SeasonType get currentSeason;
  SeasonData get seasonData;
  int get secondsRemaining;
  double get cropGrowthMultiplier => seasonData.cropMultiplier;
  double get waterBonus => seasonData.waterBonus;

  void advance(double dt);
  void setSeason(SeasonType type);
  SeasonType nextSeason();
  Map<String, dynamic> toJson();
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
  double _dtAccumulator = 0.0;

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
    _dtAccumulator += dt;
    if (_dtAccumulator < 1.0) {
      return;
    }
    final wholeSeconds = _dtAccumulator.floor();
    _dtAccumulator -= wholeSeconds;
    _secondsRemaining = (_secondsRemaining - wholeSeconds).clamp(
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
    _dtAccumulator = 0.0;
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
    final idx = (json['currentSeason'] as int? ?? 0).clamp(
      0,
      SeasonType.values.length - 1,
    );
    _currentSeason = SeasonType.values[idx];
    _secondsRemaining = (json['secondsRemaining'] as int? ?? 3600).clamp(
      0,
      86400,
    );
    _dtAccumulator = 0.0;
  }
}
