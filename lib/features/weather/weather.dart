library;

import 'dart:math';
import 'dart:ui' as ui;

/// Type of weather in the game simulation.
enum WeatherType { sunny, cloudy, rainy, stormy }

/// Static data definition for a weather type.
class WeatherData {
  const WeatherData({
    required this.type,
    required this.name,
    required this.description,
    required this.color,
    this.waterCrops = false,
    this.chance = 0.0,
  });

  final WeatherType type;
  final String name;
  final String description;
  final ui.Color color;
  final bool waterCrops;
  final double chance;
}

/// Contract of the weather feature module.
abstract class WeatherFeature {
  /// Current weather type.
  WeatherType get currentWeather;

  /// Current weather data.
  WeatherData get weatherData;

  /// Seconds remaining in the current weather period.
  int get secondsRemaining;

  /// Whether it is currently raining or stormy.
  bool get isRaining =>
      currentWeather == WeatherType.rainy ||
      currentWeather == WeatherType.stormy;

  /// Whether weather should water crops automatically.
  bool get watersCrops => isRaining || currentWeather == WeatherType.stormy;

  /// Advances the weather simulation by [dt] seconds.
  void advance(double dt);

  /// Forces a specific [weatherType].
  void setWeather(WeatherType type, {int durationSeconds = 3600});

  /// Returns the next weather type based on season and current weather.
  WeatherType nextWeather(String seasonId);

  /// Serializes weather state to JSON.
  Map<String, dynamic> toJson();

  /// Restores weather state from JSON.
  void fromJson(Map<String, dynamic> json);
}

/// Concrete implementation of [WeatherFeature].
class WeatherFeatureImpl implements WeatherFeature {
  WeatherFeatureImpl();

  static const Map<WeatherType, WeatherData> _weatherData = {
    WeatherType.sunny: WeatherData(
      type: WeatherType.sunny,
      name: 'Sunny',
      description: 'Clear skies and warm weather.',
      color: ui.Color(0xFFFFD54F),
      waterCrops: false,
      chance: 0.5,
    ),
    WeatherType.cloudy: WeatherData(
      type: WeatherType.cloudy,
      name: 'Cloudy',
      description: 'Overcast skies with diffused light.',
      color: ui.Color(0xFF90A4AE),
      waterCrops: false,
      chance: 0.25,
    ),
    WeatherType.rainy: WeatherData(
      type: WeatherType.rainy,
      name: 'Rainy',
      description: 'Gentle rain waters crops automatically.',
      color: ui.Color(0xFF42A5F5),
      waterCrops: true,
      chance: 0.2,
    ),
    WeatherType.stormy: WeatherData(
      type: WeatherType.stormy,
      name: 'Stormy',
      description: 'Heavy rain with thunder and lightning.',
      color: ui.Color(0xFF455A64),
      waterCrops: true,
      chance: 0.05,
    ),
  };

  WeatherType _currentWeather = WeatherType.sunny;
  int _secondsRemaining = 3600;

  final Random _random = Random();

  @override
  WeatherType get currentWeather => _currentWeather;

  @override
  WeatherData get weatherData => _weatherData[_currentWeather]!;

  @override
  bool get isRaining =>
      _currentWeather == WeatherType.rainy ||
      _currentWeather == WeatherType.stormy;

  @override
  bool get watersCrops => isRaining || _currentWeather == WeatherType.stormy;

  @override
  int get secondsRemaining => _secondsRemaining;

  @override
  void advance(double dt) {
    _secondsRemaining = (_secondsRemaining - dt.toInt()).clamp(
      0,
      _secondsRemaining,
    );

    if (_secondsRemaining <= 0) {
      _rollNewWeather();
    }
  }

  void _rollNewWeather() {
    final season = 'spring';
    final next = nextWeather(season);
    setWeather(next, durationSeconds: _random.nextInt(3600) + 1800);
  }

  @override
  void setWeather(WeatherType type, {int durationSeconds = 3600}) {
    _currentWeather = type;
    _secondsRemaining = durationSeconds;
  }

  @override
  WeatherType nextWeather(String seasonId) {
    final types = WeatherType.values;
    final weights = <double>[];

    for (final type in types) {
      final data = _weatherData[type]!;
      var weight = data.chance;

      if (seasonId == 'summer') {
        if (type == WeatherType.sunny) weight *= 1.5;
        if (type == WeatherType.stormy) weight *= 1.3;
        if (type == WeatherType.rainy) weight *= 0.8;
      } else if (seasonId == 'winter') {
        if (type == WeatherType.sunny) weight *= 0.6;
        if (type == WeatherType.cloudy) weight *= 1.4;
        if (type == WeatherType.rainy) weight *= 0.9;
        if (type == WeatherType.stormy) weight *= 0.7;
      } else if (seasonId == 'spring') {
        if (type == WeatherType.rainy) weight *= 1.3;
        if (type == WeatherType.sunny) weight *= 1.1;
      } else if (seasonId == 'autumn') {
        if (type == WeatherType.cloudy) weight *= 1.3;
        if (type == WeatherType.rainy) weight *= 1.2;
      }
      weights.add(weight);
    }

    final totalWeight = weights.reduce((a, b) => a + b);
    final randomValue = _random.nextDouble() * totalWeight;
    var cumulative = 0.0;

    for (var i = 0; i < types.length; i++) {
      cumulative += weights[i];
      if (randomValue <= cumulative) {
        return types[i];
      }
    }

    return WeatherType.sunny;
  }

  @override
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'currentWeather': _currentWeather.index,
      'secondsRemaining': _secondsRemaining,
    };
  }

  @override
  void fromJson(Map<String, dynamic> json) {
    _currentWeather = WeatherType.values[json['currentWeather'] as int];
    _secondsRemaining = json['secondsRemaining'] as int;
  }
}
