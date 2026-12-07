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
import 'package:my_little_town/presentation/screens/bank_screen/bank_screen.dart';
import 'package:my_little_town/presentation/screens/character_customization_screen.dart';
import 'package:my_little_town/presentation/screens/cooking_screen/cooking_screen.dart';
import 'package:my_little_town/presentation/screens/crafting_screen/crafting_screen.dart';
import 'package:my_little_town/presentation/screens/hiring_screen/hiring_screen.dart';
import 'package:my_little_town/presentation/screens/hospital_screen/hospital_screen.dart';
import 'package:my_little_town/presentation/screens/market_screen/market_screen.dart';
import 'package:my_little_town/presentation/screens/police_station_screen/police_station_screen.dart';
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
          key: const ValueKey<String>('hud_exit_test'),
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

  testWidgets(
    'GameHUD contextual animal controls render and fire actions cleanly at 360x820',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2460);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      var fed = false;
      var petted = false;
      var collected = false;
      String? selectedFeed;

      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey<String>('hud_exit_test'),
          theme: AppTheme.light,
          home: Scaffold(
            body: GameHUD(
              coins: 100,
              day: 1,
              timeOfDay: '08:15',
              energy: 95,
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
              selectedTool: SelectedTool(type: ToolType.hoe),
              seedQuantities: const {},
              feedbackMessage: 'Hen is ready!',
              interactionLabel: 'Collect from Hen',
              interactionKind: InteractionKind.animal,
              animalCanCollect: true,
              animalFeedOptions: const [
                (itemId: 'feed_poultry', label: 'Poultry Feed', quantity: 3),
                (itemId: 'seed_turnip', label: 'Turnip Seeds', quantity: 5),
              ],
              selectedAnimalFeedId: 'feed_poultry',
              onSelectAnimalFeed: (id) => selectedFeed = id,
              onQuickFeedAnimal: () => fed = true,
              onQuickPetAnimal: () => petted = true,
              onQuickCollectAnimal: () => collected = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Poultry Feed (3)'), findsOneWidget);
      expect(find.text('Turnip Seeds (5)'), findsOneWidget);
      expect(find.text('Place Food'), findsOneWidget);
      expect(find.text('Pet'), findsOneWidget);
      expect(find.text('Collect'), findsOneWidget);

      await tester.ensureVisible(find.text('Turnip Seeds (5)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Turnip Seeds (5)'));
      await tester.tap(find.text('Place Food'));
      await tester.tap(find.text('Pet'));
      await tester.tap(find.text('Collect'));
      await tester.pumpAndSettle();

      expect(selectedFeed, 'seed_turnip');
      expect(fed, isTrue);
      expect(petted, isTrue);
      expect(collected, isTrue);
    },
  );

  testWidgets(
    'MarketScreen hides protected seeds/tools, shows product details, and shows empty-state prompt',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2460);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final reg = createDefaultItemRegistry();
      final inv = InventoryFeatureImpl();
      for (final item in reg.allItems) {
        inv.registerItem(item);
      }
      final econ = EconomyFeatureImpl(initialCoins: 100);
      econ.initialize();
      final selling = SellingFeatureImpl(
        economy: econ,
        inventory: inv,
        itemRegistry: reg,
      );

      inv.add('seed_turnip', 5);
      inv.add('tool_hoe', 1);
      inv.add('animal_product_egg', 2);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: MarketScreen(
            economy: econ,
            selling: selling,
            onSold: (_, _, _) {},
            onClose: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Turnip Seeds'), findsNothing);
      expect(find.text('Hoe'), findsNothing);
      expect(find.text('Fresh Egg'), findsOneWidget);
      expect(find.text('Available: 2 • 25 c each'), findsOneWidget);
      expect(find.text('Total: 25 c'), findsOneWidget);

      await tester.tap(find.text('Sell 1 (+25 c)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm Sale'));
      await tester.pumpAndSettle();

      expect(inv.quantityOf('animal_product_egg'), 1);
      expect(econ.coins, 125);

      await tester.tap(find.text('Sell 1 (+25 c)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm Sale'));
      await tester.pumpAndSettle();

      expect(inv.quantityOf('animal_product_egg'), 0);
      expect(inv.quantityOf('seed_turnip'), 5);
      expect(
        find.text(
          "You don't have any sellable products yet. Harvest crops or collect animal products first!",
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'GameHUD shows contextual orchard Harvest Fruit button only when near a ripe tree',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2460);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      var orchardActionTapped = false;
      String? selectedSapling;

      Widget buildHud({
        required InteractionKind? interactionKind,
        required bool orchardIsPlanted,
        required bool orchardCanWater,
        required bool orchardCanHarvest,
      }) {
        return MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: GameHUD(
              coins: 120,
              day: 2,
              timeOfDay: '09:30',
              energy: 90,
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
              selectedTool: SelectedTool(type: ToolType.harvest),
              seedQuantities: const {},
              feedbackMessage: 'Cherry Tree ripe!',
              interactionLabel: orchardCanHarvest
                  ? 'Harvest Cherries'
                  : 'Water Cherry Tree',
              interactionKind: interactionKind,
              orchardIsPlanted: orchardIsPlanted,
              orchardCanWater: orchardCanWater,
              orchardCanHarvest: orchardCanHarvest,
              orchardSaplingOptions: const [
                (
                  itemId: 'sapling_cherry',
                  label: 'Cherry Sapling',
                  quantity: 2,
                ),
              ],
              selectedOrchardSaplingId: 'sapling_cherry',
              onSelectOrchardSapling: (id) => selectedSapling = id,
              onQuickOrchardAction: () => orchardActionTapped = true,
            ),
          ),
        );
      }

      await tester.pumpWidget(
        buildHud(
          interactionKind: InteractionKind.orchardTree,
          orchardIsPlanted: true,
          orchardCanWater: false,
          orchardCanHarvest: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Harvest Fruit'), findsOneWidget);

      await tester.tap(find.text('Harvest Fruit'));
      await tester.pumpAndSettle();
      expect(orchardActionTapped, isTrue);

      await tester.pumpWidget(
        buildHud(
          interactionKind: InteractionKind.orchardTree,
          orchardIsPlanted: false,
          orchardCanWater: false,
          orchardCanHarvest: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Plant Sapling'), findsOneWidget);
      expect(find.text('Harvest Fruit'), findsNothing);
      await tester.ensureVisible(find.text('Cherry Sapling (2)'));
      await tester.tap(find.text('Cherry Sapling (2)'));
      expect(selectedSapling, 'sapling_cherry');

      await tester.pumpWidget(
        buildHud(
          interactionKind: InteractionKind.npc,
          orchardIsPlanted: true,
          orchardCanWater: false,
          orchardCanHarvest: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Harvest Fruit'), findsNothing);
      expect(find.text('Plant Sapling'), findsNothing);
    },
  );

  testWidgets(
    'Bank, Clinic, Police Station, Supermarket Tools, and GameHUD Exit render and function cleanly at 360x820',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2460);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      var exitTapped = false;
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey<String>('hud_exit_test'),
          theme: AppTheme.light,
          home: Scaffold(
            body: GameHUD(
              coins: 120,
              day: 2,
              timeOfDay: '10:00',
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
              selectedTool: SelectedTool(type: ToolType.hoe),
              seedQuantities: const {},
              feedbackMessage: 'Entered Town Bank.',
              interiorTitle: 'Town Bank',
              onExitBuilding: () => exitTapped = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Town Bank'), findsOneWidget);
      expect(find.text('Exit'), findsOneWidget);
      await tester.tap(find.text('Exit'));
      await tester.pumpAndSettle();
      expect(exitTapped, isTrue);

      final econ = EconomyFeatureImpl(initialCoins: 150)..initialize();
      var bankCoins = 0;
      final ledger = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey<String>('bank_screen_test'),
          theme: AppTheme.light,
          home: BankScreen(
            economy: econ,
            bankCoinsProvider: () => bankCoins,
            transactionsProvider: () => ledger,
            onDeposit: (amount) {
              if (amount <= 0 || !econ.canAfford(amount)) {
                return (success: false, message: 'Invalid deposit.');
              }
              econ.removeCoins(amount);
              bankCoins += amount;
              ledger.add('Deposited +$amount c');
              return (success: true, message: 'Deposited $amount c.');
            },
            onWithdraw: (amount) {
              if (amount <= 0 || bankCoins < amount) {
                return (success: false, message: 'Invalid withdrawal.');
              }
              bankCoins -= amount;
              econ.addCoins(amount);
              ledger.add('Withdrew -$amount c');
              return (success: true, message: 'Withdrew $amount c.');
            },
            onClose: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Deposit'));
      await tester.pumpAndSettle();
      expect(bankCoins, 50);
      expect(econ.coins, 100);

      var energy = 40;
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey<String>('hospital_screen_test'),
          theme: AppTheme.light,
          home: HospitalScreen(
            economy: econ,
            energyProvider: () => energy,
            onFirstAid: () {
              energy = 60;
              return (success: true, message: 'Restored to 60%!');
            },
            onCheckup: () {
              econ.removeCoins(15);
              energy = 100;
              return (success: true, message: 'Restored to 100%!');
            },
            onClose: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('First Aid (Free)'));
      await tester.tap(find.text('First Aid (Free)'));
      await tester.pumpAndSettle();
      expect(energy, 60);

      var lostToolChecked = false;
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey<String>('police_screen_test'),
          theme: AppTheme.light,
          home: PoliceStationScreen(
            safetyStatusProvider: () => (
              closedGates: 4,
              totalGates: 4,
              activeWorkers: 1,
              weatherSummary: 'Spring • Sunny',
            ),
            onCheckLostTools: () {
              lostToolChecked = true;
              return (
                success: false,
                message: 'Tools accounted for!',
                restoredItemId: null,
              );
            },
            onOpenQuests: () {},
            onClose: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Lost & Found'));
      await tester.pumpAndSettle();
      expect(lostToolChecked, isTrue);

      final reg = createDefaultItemRegistry();
      final inv = InventoryFeatureImpl();
      for (final item in reg.allItems) {
        inv.registerItem(item);
      }
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey<String>('supermarket_tools_test'),
          theme: AppTheme.light,
          home: SupermarketScreen(
            inventory: inv,
            itemRegistry: reg,
            economy: econ,
            unlockedPlotTier: 1,
            hoeTier: 1,
            wateringTier: 1,
            initialAisle: SupermarketAisle.toolsAndLand,
            onExpandFarmLand: () => (success: true, message: 'Expanded'),
            onUpgradeHoe: () => (success: true, message: 'Upgraded'),
            onUpgradeWateringCan: () => (success: true, message: 'Upgraded'),
            onPurchased: (_, _) {},
            onClose: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Tools & Farming Supplies'), findsOneWidget);
      expect(find.text('Hoe'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey<String>('restaurant_menu_test'),
          theme: AppTheme.light,
          home: RestaurantScreen(
            economy: econ,
            inventory: inv,
            itemRegistry: reg,
            energy: 60,
            onRestoreEnergy: (gain) => energy += gain,
            onChanged: () {},
            onClose: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Herb Cheese Toast'), findsOneWidget);
      expect(find.text('⚡ 60%'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey<String>('hud_needs_test'),
          theme: AppTheme.light,
          home: Scaffold(
            body: GameHUD(
              coins: 100,
              day: 4,
              timeOfDay: '13:45',
              energy: 72,
              hunger: 65,
              hygiene: 88,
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
              selectedTool: SelectedTool(type: ToolType.hoe),
              seedQuantities: const {},
              feedbackMessage: 'Home routines active!',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Hunger 65%'), findsOneWidget);
      expect(find.text('Hygiene 88%'), findsOneWidget);
    },
  );
}
