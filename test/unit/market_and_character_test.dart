import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:my_little_town/data/repositories/local_player_save_repository.dart';
import 'package:my_little_town/features/character_customization/character_customization.dart';
import 'package:my_little_town/features/economy/selling.dart';
import 'package:my_little_town/features/farming/farming_system.dart';
import 'package:my_little_town/features/inventory/inventory.dart';
import 'package:my_little_town/features/player/player.dart';
import 'package:my_little_town/features/shop/shop.dart';
import 'package:my_little_town/game/world/game_world.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  group('Market selling protection and farming progression', () {
    test('rejects selling seeds, saplings, tools, and special progression items across all services', () {
      final world = GameWorld();
      world.initialize();
      world.inventory.clear();

      const protectedIds = <String>[
        'seed_turnip',
        'seed_carrot',
        'seed_tomato',
        'seed_potato',
        'seed_strawberry',
        'sapling_apple',
        'sapling_cherry',
        'sapling_orange',
        'sapling_peach',
        'sapling_mango',
        'tool_hoe',
        'tool_watering_can',
        'tool_hoe_upgraded',
        'tool_watering_can_upgraded',
        'fishing_lure',
        'craft_seed_bag',
        'special_lucky_coin',
      ];

      for (final id in protectedIds) {
        world.inventory.setQuantity(id, 2);
        expect(
          world.selling.sellableFor(id),
          isNull,
          reason: '$id must not be sellable',
        );
        final sellRes = world.selling.sell(id, 1);
        expect(
          sellRes.result,
          SellResult.itemNotSellable,
          reason: 'SellingFeatureImpl must reject $id',
        );
        expect(world.inventory.quantityOf(id), 2);

        final shopRes = world.shop.sell(id, 1);
        expect(
          shopRes.result,
          ShopResult.itemNotFound,
          reason: 'ShopFeatureImpl must reject $id',
        );
        expect(world.inventory.quantityOf(id), 2);
      }
      expect(world.selling.sellableItems, isEmpty);
    });

    test('allows selling eggs, crops, fruits, milk, wool, and crafted goods with exact math', () {
      final world = GameWorld();
      world.initialize();
      world.inventory.clear();
      world.inventory.clear();
      world.economy.setCoins(100);

      const sellableIds = <String>[
        'animal_product_egg',
        'animal_product_duck_egg',
        'animal_product_milk',
        'animal_product_goat_milk',
        'animal_product_wool',
        'packaged_wool',
        'animal_product_rabbit_wool',
        'turnip',
        'carrot',
        'tomato',
        'potato',
        'strawberry',
        'food_apple',
        'fruit_cherry',
        'fruit_mango',
        'wooden_fence',
        'flower_pot',
      ];

      var expectedCoins = 100;
      for (final id in sellableIds) {
        final item = world.itemRegistry.itemById(id)!;
        expect(item.canSell, isTrue, reason: '$id should be sellable');
        world.inventory.add(id, 3, item);

        final sold = world.selling.sell(id, 2);
        expect(sold.result, SellResult.success);
        expect(sold.totalEarnings, item.sellValue! * 2);
        expectedCoins += item.sellValue! * 2;
        expect(world.economy.coins, expectedCoins);
        expect(world.inventory.quantityOf(id), 1);

        final tooMany = world.selling.sell(id, 5);
        expect(tooMany.result, SellResult.insufficientQuantity);
        expect(world.inventory.quantityOf(id), 1);

        final zeroSale = world.selling.sell(id, 0);
        expect(zeroSale.result, SellResult.invalidQuantity);
        final negativeSale = world.selling.sell(id, -1);
        expect(negativeSale.result, SellResult.invalidQuantity);
      }
    });

    test('complete farming progression preserves remaining seeds and saves selling rules cleanly', () async {
      final tempDir = Directory.systemTemp.createTempSync('market_hive_test');
      Hive.init(tempDir.path);
      addTearDown(() async {
        await Hive.deleteFromDisk();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final repo = LocalPlayerSaveRepository();
      final world = GameWorld();
      world.initialize();
      world.inventory.clear();
      world.inventory.clear();
      world.economy.setCoins(50);

      final buy = world.shop.buy('seed_turnip', 4);
      expect(buy.result, ShopResult.success);
      expect(world.inventory.quantityOf('seed_turnip'), 4);
      expect(world.economy.coins, 30);

      final plot = world.farmPlotGrid.plots.first;
      world.farmingSystem.selectTool(ToolType.hoe);
      expect(
        world.farmingSystem.tillAt(plot.position),
        FarmingActionResult.success,
      );
      world.farmingSystem.selectSeed('seed_turnip');
      expect(
        world.farmingSystem.plantAt(plot.position),
        FarmingActionResult.success,
      );
      expect(world.inventory.quantityOf('seed_turnip'), 3);

      world.farmingSystem.selectTool(ToolType.wateringCan);
      expect(
        world.farmingSystem.waterAt(plot.position),
        FarmingActionResult.success,
      );
      final crop = world.cropRegistry.cropById('turnip')!;
      plot.advanceGrowth(crop.growTimeSeconds + 5, crop);
      world.farmingSystem.selectTool(ToolType.harvest);
      expect(
        world.farmingSystem.harvestAt(plot.position),
        FarmingActionResult.success,
      );
      expect(world.inventory.quantityOf('turnip'), 1);

      final sellCrop = world.selling.sell('turnip', 1);
      expect(sellCrop.result, SellResult.success);
      expect(world.inventory.quantityOf('turnip'), 0);
      expect(world.inventory.quantityOf('seed_turnip'), 3);
      expect(
        world.selling.sell('seed_turnip', 1).result,
        SellResult.itemNotSellable,
      );

      await repo.save(world.toPlayerSave());
      final loaded = await repo.load();
      expect(loaded, isNotNull);

      final restored = GameWorld()..applyPlayerSave(loaded!);
      expect(restored.inventory.quantityOf('seed_turnip'), 3);
      expect(
        restored.selling.sell('seed_turnip', 1).result,
        SellResult.itemNotSellable,
      );
      expect(restored.shop.buy('seed_turnip', 2).result, ShopResult.success);
      expect(restored.inventory.quantityOf('seed_turnip'), 5);
    });

    test('supermarket seed relief rescues stranded save once without unlimited free supplies', () {
      final world = GameWorld();
      world.initialize();
      world.inventory.clear();
      world.inventory.clear();
      world.economy.setCoins(2);

      expect(world.canClaimSeedRelief, isTrue);
      final first = world.claimEmergencySeedRelief();
      expect(first.success, isTrue);
      expect(world.inventory.quantityOf('seed_turnip'), 3);
      expect(world.canClaimSeedRelief, isFalse);

      world.inventory.clear();
      final second = world.claimEmergencySeedRelief();
      expect(second.success, isFalse);
      expect(world.inventory.quantityOf('seed_turnip'), 0);
    });
  });

  group('Player character beautification, customization, and animations', () {
    test('renders all body presets, styles, directions, and gameplay actions cleanly', () {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);

      for (final preset in BodyPreset.values) {
        for (final style in HairStyle.values) {
          for (final outfit in Outfit.values) {
            for (final acc in Accessory.values) {
              final appearance = CharacterAppearance(
                name: 'Maria',
                bodyPreset: preset,
                skinTone: SkinTone.medium,
                hairStyle: style,
                hairColor: HairColor.brown,
                faceShape: FaceShape.oval,
                eyeStyle: EyeStyle.bright,
                eyeColor: EyeColor.hazel,
                eyebrowStyle: EyebrowStyle.arched,
                outfit: outfit,
                accessory: acc,
              );
              for (final dir in PlayerDirection.values) {
                for (final state in PlayerAnimationState.values) {
                  for (final action in PlayerActionType.values) {
                    StylizedCharacterRenderer.renderCharacter(
                      canvas: canvas,
                      cx: 13,
                      baseY: 31,
                      unit: 3.0,
                      appearance: appearance,
                      direction: dir,
                      state: state,
                      animationTimer: 1.2,
                      toolProgress: 0.5,
                      actionType: action,
                    );
                  }
                }
              }
            }
          }
        }
      }
      recorder.endRecording();
    });

    test('customization updates live PlayerComponent, randomizes, and persists across Hive restart', () async {
      final tempDir = Directory.systemTemp.createTempSync('char_hive_test');
      Hive.init(tempDir.path);
      addTearDown(() async {
        await Hive.deleteFromDisk();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final customization = CharacterCustomizationFeatureImpl();
      await customization.load();
      customization.randomize();
      customization.setAppearance(
        customization.appearance.copyWith(
          name: 'Noor',
          bodyPreset: BodyPreset.feminine,
          hairStyle: HairStyle.long,
          outfit: Outfit.dress,
        ),
      );
      await customization.save();

      final customization2 = CharacterCustomizationFeatureImpl();
      await customization2.load();
      expect(customization2.appearance.name, 'Noor');
      expect(customization2.appearance.bodyPreset, BodyPreset.feminine);
      expect(customization2.appearance.hairStyle, HairStyle.long);
      expect(customization2.appearance.outfit, Outfit.dress);

      final world1 = GameWorld()..initialize();
      world1.setPlayerAppearance(customization2.appearance);
      expect(
        world1.playerFeature.playerComponent.characterAppearance?.name,
        'Noor',
      );
      expect(
        world1.playerFeature.playerComponent.characterAppearance?.outfit,
        Outfit.dress,
      );

      final repo = LocalPlayerSaveRepository();
      await repo.save(world1.toPlayerSave());
      final loaded = await repo.load();
      final world2 = GameWorld()..applyPlayerSave(loaded!);
      expect(
        world2.playerFeature.playerComponent.characterAppearance?.name,
        'Noor',
      );
      expect(
        world2.playerFeature.playerComponent.characterAppearance?.hairStyle,
        HairStyle.long,
      );
    });

    test('player component supports idle, walking, running, and all action animations', () {
      final player = PlayerComponent(config: const PlayerConfig());
      expect(player.state, PlayerAnimationState.idle);

      player.updateFromInput(MovementInput(direction: Vector2(0.4, 0)));
      expect(player.state, PlayerAnimationState.walking);
      expect(player.direction, PlayerDirection.right);

      player.updateFromInput(
        MovementInput(direction: Vector2(0, -1), isRunning: true),
      );
      expect(player.state, PlayerAnimationState.running);
      expect(player.direction, PlayerDirection.up);

      for (final action in PlayerActionType.values) {
        player.useTool(action);
        expect(player.state, PlayerAnimationState.toolUse);
        expect(player.actionType, action);
        player.updateFromInput(const MovementInput());
        expect(player.state, PlayerAnimationState.toolUse);
        player.update(0.5);
        expect(player.state, PlayerAnimationState.idle);
      }
    });
  });
}
