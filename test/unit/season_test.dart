import 'package:flutter_test/flutter_test.dart';

import 'package:my_little_town/features/seasons/seasons.dart';

void main() {
  group('SeasonFeatureImpl', () {
    late SeasonFeatureImpl season;

    setUp(() {
      season = SeasonFeatureImpl();
    });

    test('starts with spring', () {
      expect(season.currentSeason, SeasonType.spring);
    });

    test('advance does not change season before duration expires', () {
      season.advance(100.0);
      expect(season.currentSeason, SeasonType.spring);
      expect(season.secondsRemaining, 3500);
    });

    test('advance changes season when duration expires', () {
      season.advance(3601.0);
      expect(season.currentSeason, SeasonType.summer);
    });

    test('nextSeason cycles correctly', () {
      expect(season.nextSeason(), SeasonType.summer);

      season.setSeason(SeasonType.summer);
      expect(season.nextSeason(), SeasonType.autumn);

      season.setSeason(SeasonType.autumn);
      expect(season.nextSeason(), SeasonType.winter);

      season.setSeason(SeasonType.winter);
      expect(season.nextSeason(), SeasonType.spring);
    });

    test('setSeason changes season and resets duration', () {
      season.setSeason(SeasonType.winter);
      expect(season.currentSeason, SeasonType.winter);
      expect(season.secondsRemaining, 3600);
    });

    test('cropGrowthMultiplier varies by season', () {
      season.setSeason(SeasonType.spring);
      expect(season.cropGrowthMultiplier, 1.1);

      season.setSeason(SeasonType.summer);
      expect(season.cropGrowthMultiplier, 1.2);

      season.setSeason(SeasonType.autumn);
      expect(season.cropGrowthMultiplier, 0.9);

      season.setSeason(SeasonType.winter);
      expect(season.cropGrowthMultiplier, 0.7);
    });

    test('waterBonus varies by season', () {
      season.setSeason(SeasonType.spring);
      expect(season.waterBonus, 0.1);

      season.setSeason(SeasonType.summer);
      expect(season.waterBonus, -0.1);
    });

    test('serializes and deserializes season state', () {
      season.setSeason(SeasonType.autumn);
      season.advance(500.0);

      final json = season.toJson();
      expect(json['currentSeason'], SeasonType.autumn.index);
      expect(json['secondsRemaining'], 3100);

      final season2 = SeasonFeatureImpl();
      season2.fromJson(json);
      expect(season2.currentSeason, SeasonType.autumn);
      expect(season2.secondsRemaining, 3100);
    });
  });
}
