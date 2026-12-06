import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/core/services/service_locator.dart';
import 'package:my_little_town/features/character_customization/character_customization.dart';
import 'package:my_little_town/features/cooking/cooking.dart';
import 'package:my_little_town/features/crafting/crafting.dart';
import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/economy/selling.dart';
import 'package:my_little_town/features/farming/farming_system.dart';
import 'package:my_little_town/features/inventory/inventory.dart';
import 'package:my_little_town/features/player/player_model.dart';
import 'package:my_little_town/features/storage/storage.dart';
import 'package:my_little_town/features/workers/workers.dart';
import 'package:my_little_town/game/world/game_world.dart' show InteractionKind;
import 'package:my_little_town/presentation/screens/character_customization_screen.dart';
import 'package:my_little_town/presentation/screens/cooking_screen/cooking_screen.dart';
import 'package:my_little_town/presentation/screens/crafting_screen/crafting_screen.dart';
import 'package:my_little_town/presentation/screens/hiring_screen/hiring_screen.dart';
import 'package:my_little_town/presentation/screens/market_screen/market_screen.dart';
import 'package:my_little_town/presentation/screens/restaurant_screen/restaurant_screen.dart';
import 'package:my_little_town/presentation/screens/storage_screen/storage_screen.dart';
import 'package:my_little_town/presentation/screens/supermarket_screen/supermarket_screen.dart';
import 'package:my_little_town/presentation/screens/widgets/game_hud.dart';
import 'package:my_little_town/presentation/screens/widgets/virtual_joystick.dart';

void main() {
  testWidgets(
    'GameHUD fits 360x820 logical dp (1080x2460 @ 3x) without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2460);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: GameHUD(
              coins: 150,
              day: 3,
              timeOfDay: '14:25',
              energy: 80,
              onDirectionChanged: (_) {},
              onInteract: () {},
              onInventory: () {},
              onSettings: () {},
              onPause: () {},
              onQuests: () {},
              onCrafting: () {},
              onCooking: () {},
              onSelectHoe: () {},
              onSelectWateringCan: () {},
              onSelectHarvest: () {},
              onSelectSeed: (_) {},
              selectedTool: SelectedTool(
                type: ToolType.seeds,
                seedItemId: 'seed_turnip',
              ),
              seedQuantities: const {
                'seed_turnip': 5,
                'seed_carrot': 3,
                'seed_tomato': 2,
                'seed_potato': 1,
                'seed_strawberry': 4,
              },
              feedbackMessage: 'Turnip Seeds selected.',
              interactionLabel: 'Talk to Mara',
              interactionKind: InteractionKind.npc,
              objectiveLabel: 'First Harvest (1/3)',
              objectiveInstruction: 'Follow arrow to Mara & say hello.',
              objectiveReward: 'Reward: 60c +3 supplies',
              objectiveAngle: 0.75,
              isTargetOffScreen: true,
              onCustomize: () {},
              onHelp: () {},
              onSave: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('150'), findsOneWidget);
      expect(find.text('Interact'), findsOneWidget);
      expect(find.text('Talk to Mara'), findsOneWidget);
      expect(find.text('First Harvest (1/3)'), findsOneWidget);
      expect(find.text('Hoe'), findsNothing);
    },
  );

  testWidgets('VirtualJoystick outputs negative X/Y for UP and LEFT drags', (
    WidgetTester tester,
  ) async {
    MovementInput? lastInput;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: VirtualJoystick(
              onDirectionChanged: (input) => lastInput = input,
            ),
          ),
        ),
      ),
    );

    final center = tester.getCenter(find.byType(VirtualJoystick));
    await tester.dragFrom(center, const Offset(-30, -30));
    await tester.pump();

    expect(lastInput, isNotNull);
    // On pan end it resets to zero, so test drag start + move via gesture
    final gesture = await tester.startGesture(center);
    await gesture.moveBy(const Offset(-25, -25));
    await tester.pump();

    expect(lastInput!.direction!.x, lessThan(0));
    expect(lastInput!.direction!.y, lessThan(0));

    await gesture.up();
    await tester.pump();
    expect(lastInput!.isMoving, isFalse);
  });

  testWidgets(
    'CraftingScreen and CookingScreen lay out craftable/cookable buttons without crash',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2460);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final inventory = InventoryFeatureImpl();
      inventory.add('material_wood', 20);
      inventory.add('material_fiber', 20);
      inventory.add('turnip', 5);
      inventory.add('carrot', 5);

      final crafting = CraftingFeatureImpl(
        registry: createDefaultCraftingRegistry(),
        inventory: inventory,
      );
      final cooking = CookingFeatureImpl(
        registry: createDefaultCookingRecipeRegistry(),
        inventory: inventory,
        economy: EconomyFeatureImpl(),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: CraftingScreen(
            craftingFeature: crafting,
            inventory: inventory,
            onClose: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Craft'), findsWidgets);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: CookingScreen(
            cookingFeature: cooking,
            inventory: inventory,
            onClose: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Cook'), findsWidgets);
    },
  );

  testWidgets(
    'Supermarket, Market, Restaurant, Storage, and Hiring fit 360x820 without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2460);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final itemRegistry = createDefaultItemRegistry();
      final inventory = InventoryFeatureImpl();
      for (final item in itemRegistry.allItems) {
        inventory.registerItem(item);
      }
      inventory.add('turnip', 3);
      final economy = EconomyFeatureImpl(initialCoins: 500)..initialize();
      final selling = SellingFeatureImpl(
        economy: economy,
        inventory: inventory,
        itemRegistry: itemRegistry,
      );
      final storage = FarmStorageImpl()..depositDirect('animal_product_egg', 2);
      final workers = WorkersFeatureImpl();

      for (final screen in <Widget>[
        SupermarketScreen(
          inventory: inventory,
          itemRegistry: itemRegistry,
          economy: economy,
          unlockedPlotTier: 1,
          hoeTier: 1,
          wateringTier: 1,
          onExpandFarmLand: () => (success: true, message: 'ok'),
          onUpgradeHoe: () => (success: true, message: 'ok'),
          onUpgradeWateringCan: () => (success: true, message: 'ok'),
          onPurchased: (_, _) {},
          onClose: () {},
        ),
        MarketScreen(
          economy: economy,
          selling: selling,
          onSold: (_, _, _) {},
          onClose: () {},
        ),
        RestaurantScreen(
          economy: economy,
          inventory: inventory,
          itemRegistry: itemRegistry,
          energy: 60,
          onRestoreEnergy: (_) {},
          onChanged: () {},
          onClose: () {},
        ),
        StorageScreen(
          storage: storage,
          inventory: inventory,
          itemRegistry: itemRegistry,
          onChanged: () {},
          onClose: () {},
        ),
        HiringScreen(
          workersFeature: workers,
          economy: economy,
          farmStage: 2,
          onHireWorker: (entry) => workers.hireWorker(entry, economy, 2),
          onChanged: () {},
          onClose: () {},
        ),
      ]) {
        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.light, home: screen),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'CharacterCustomizationScreen fits 360x820 and female Random Name works',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2460);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final feature = CharacterCustomizationFeatureImpl();
      ServiceLocator.instance.registerSingleton<CharacterCustomizationFeature>(
        feature,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const CharacterCustomizationScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.text('Female'), findsOneWidget);
      expect(find.text('Male'), findsOneWidget);

      await tester.tap(find.text('Female'));
      await tester.pumpAndSettle();
      expect(feature.appearance.bodyPreset, BodyPreset.feminine);

      await tester.tap(find.byTooltip('Random Name'));
      await tester.pumpAndSettle();
      expect(
        CharacterCustomizationFeatureImpl.femaleRandomNames,
        contains(feature.appearance.name),
      );

      await tester.enterText(find.byType(TextField), 'Noor');
      await tester.pumpAndSettle();
      expect(feature.appearance.name, 'Noor');
    },
  );
}
