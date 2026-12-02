import 'package:flutter_test/flutter_test.dart';

import 'package:my_little_town/features/weather/weather.dart';

void main() {
  group('WeatherFeatureImpl', () {
    late WeatherFeatureImpl weather;

    setUp(() {
      weather = WeatherFeatureImpl();
    });

    test('starts with sunny weather', () {
      expect(weather.currentWeather, WeatherType.sunny);
    });

    test('advance does not change weather before duration expires', () {
      weather.advance(100.0);
      expect(weather.currentWeather, WeatherType.sunny);
      expect(weather.secondsRemaining, 3500);
    });

    test('advance rolls new weather when duration expires', () {
      weather.advance(3601.0);
      // Weather should have changed (or stayed sunny - either is valid)
      expect(weather.secondsRemaining, greaterThan(0));
    });

    test('isRaining returns true for rainy/stormy', () {
      weather.setWeather(WeatherType.rainy);
      expect(weather.isRaining, isTrue);

      weather.setWeather(WeatherType.stormy);
      expect(weather.isRaining, isTrue);

      weather.setWeather(WeatherType.sunny);
      expect(weather.isRaining, isFalse);
    });

    test('watersCrops returns true for rainy/stormy', () {
      weather.setWeather(WeatherType.rainy);
      expect(weather.watersCrops, isTrue);

      weather.setWeather(WeatherType.sunny);
      expect(weather.watersCrops, isFalse);
    });

    test('setWeather changes weather and duration', () {
      weather.setWeather(WeatherType.rainy, durationSeconds: 600);
      expect(weather.currentWeather, WeatherType.rainy);
      expect(weather.secondsRemaining, 600);
    });

    test('nextWeather returns valid weather type', () {
      final next = weather.nextWeather('spring');
      expect(WeatherType.values, contains(next));
    });

    test('serializes and deserializes weather state', () {
      weather.setWeather(WeatherType.rainy, durationSeconds: 1200);
      weather.advance(300.0);

      final json = weather.toJson();
      expect(json['currentWeather'], WeatherType.rainy.index);
      expect(json['secondsRemaining'], 900);

      final weather2 = WeatherFeatureImpl();
      weather2.fromJson(json);
      expect(weather2.currentWeather, WeatherType.rainy);
      expect(weather2.secondsRemaining, 900);
    });
  });
}
