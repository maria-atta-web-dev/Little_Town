import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_town/features/animals/animals.dart';
import 'package:my_little_town/features/character_customization/character_customization.dart';
import 'package:my_little_town/features/farming/farm_plot.dart';
import 'package:my_little_town/features/seasons/seasons.dart';
import 'package:my_little_town/features/weather/weather.dart';
import 'package:my_little_town/game/world/game_world.dart';

void main() {
  group('60 FPS fractional dt accumulation', () {
    test('FarmPlotComponent matures crops over 60 FPS frames', () {
      const crop = CropData(
        id: 'turnip',
        name: 'Turnip',
        seedItemId: 'seed_turnip',
        harvestItemId: 'turnip',
        growthStages: 4,
        stageColors: [
          ui.Color(0xFF8BC34A),
          ui.Color(0xFF689F38),
          ui.Color(0xFF33691E),
          ui.Color(0xFFE57373),
        ],
        growTimeSeconds: 10,
        sellPrice: 15,
      );
      final plot = FarmPlotComponent(
        plotId: 'plot_0_0',
        gridX: 0,
        gridY: 0,
        plotSize: 36,
      );
      plot.till();
      plot.plant('turnip', crop);

      for (int i = 0; i < 600; i++) {
        plot.advanceGrowth(1 / 60, crop);
      }

      expect(plot.isReady, isTrue);
    });

    test('AnimalsFeatureImpl advances care over 60 FPS frames', () {
      final animals = AnimalsFeatureImpl(
        registry: createDefaultAnimalRegistry(),
      );
      animals.spawnDefaultAnimals();

      for (int i = 0; i < 120; i++) {
        animals.updateCare(1 / 60);
      }

      final chicken = animals.stateFor('animal_chicken_1')!;
      expect(chicken.secondsSinceFed, greaterThanOrEqualTo(1));
    });

    test('Weather and Season advance over 60 FPS frames', () {
      final weather = WeatherFeatureImpl();
      final season = SeasonFeatureImpl();
      final initialWeatherSec = weather.secondsRemaining;
      final initialSeasonSec = season.secondsRemaining;

      for (int i = 0; i < 120; i++) {
        weather.advance(1 / 60);
        season.advance(1 / 60);
      }

      expect(weather.secondsRemaining, lessThan(initialWeatherSec));
      expect(season.secondsRemaining, lessThan(initialSeasonSec));
    });
  });

  group('GameWorld save and character customization integration', () {
    test('CharacterAppearance serializes and applies to PlayerComponent', () {
      const custom = CharacterAppearance(
        name: 'Aria',
        bodyPreset: BodyPreset.feminine,
        skinTone: SkinTone.tan,
        hairStyle: HairStyle.long,
        hairColor: HairColor.auburn,
        faceShape: FaceShape.heart,
        eyeStyle: EyeStyle.bright,
        eyeColor: EyeColor.green,
        eyebrowStyle: EyebrowStyle.arched,
        outfit: Outfit.dress,
        accessory: Accessory.scarf,
      );

      final world = GameWorld();
      world.initialize();
      world.playerFeature.setAppearance(custom);
      world.economy.addCoins(75);
      world.consumeEnergy(15);

      final saved = world.toPlayerSave();

      final world2 = GameWorld();
      world2.applyPlayerSave(saved);

      expect(world2.economy.coins, 175);
      expect(world2.energy, 85);
      expect(world2.playerFeature.characterAppearance, custom);
      expect(world2.playerFeature.playerComponent.characterAppearance, custom);
    });
  });
}
