import 'dart:ui' as ui;

import 'package:flame/components.dart';

import '../../features/animals/animals.dart';
import '../../features/crafting/crafting.dart';
import '../../features/cooking/cooking.dart';
import '../../features/economy/economy.dart';
import '../../features/economy/selling.dart';
import '../../features/farming/crop_definitions.dart';
import '../../features/farming/farming.dart';
import '../../features/farming/farming_system.dart';
import '../../features/fishing/fishing.dart';
import '../../features/inventory/inventory.dart';
import '../../features/npc/npc.dart';
import '../../features/player/player.dart';
import '../../features/quests/quests.dart';
import '../../features/seasons/seasons.dart';
import '../../features/shop/shop.dart';
import '../../features/weather/weather.dart';
import '../camera/camera_controller.dart';
import '../rendering/world_renderer.dart';
import '../systems/game_time_system.dart';

/// Root world container of the game scene.
///
/// Phase 4 owns the player character, farm environment, camera, time system,
/// inventory, economy, shop, selling, crop registry, and farming system.
/// Gameplay entities are added here and updated each frame.
class GameWorld extends World {
  GameWorld({GameTime? time}) : _time = time ?? const GameTime() {
    _npcFeature = NpcFeatureImpl(
      registry: createDefaultNPCRegistry(),
      timeProvider: () => _time.secondsOfDay,
    );
    _dialogueSystem = DialogueSystem(npcFeature: _npcFeature);
    _animalsFeature = AnimalsFeatureImpl(
      registry: createDefaultAnimalRegistry(),
    );
    add(WorldRenderer(timeProvider: () => _time));
    add(_environmentManager);
    add(_farmPlotGrid);
    add(_playerFeature.playerComponent);
  }

  final GameTime _time;
  final DefaultCameraController _cameraController = DefaultCameraController();
  final EnvironmentManager _environmentManager = EnvironmentManager();
  final FarmPlotGrid _farmPlotGrid = FarmPlotGrid(
    columns: 6,
    rows: 4,
    plotSize: 36.0,
    spacing: 8.0,
  );
  final PlayerFeatureImpl _playerFeature = PlayerFeatureImpl();
  final InventoryFeatureImpl _inventory = InventoryFeatureImpl();
  final CropRegistry _cropRegistry = createDefaultCropRegistry();
  final SeedRegistry _seedRegistry = SeedRegistry();
  final ItemRegistry _itemRegistry = createDefaultItemRegistry();
  final EconomyFeatureImpl _economy = EconomyFeatureImpl(initialCoins: 100);
  final NPCRegistry _npcRegistry = createDefaultNPCRegistry();
  late final NpcFeatureImpl _npcFeature;
  late final DialogueSystem _dialogueSystem;
  final AnimalRegistry _animalRegistry = createDefaultAnimalRegistry();
  late final AnimalsFeatureImpl _animalsFeature;
  ShopFeatureImpl? _shop;
  SellingFeatureImpl? _selling;
  FarmingSystem? _farmingSystem;
  QuestFeatureImpl? _questFeature;
  CraftingFeatureImpl? _craftingFeature;
  FishingFeatureImpl? _fishingFeature;
  CookingFeatureImpl? _cookingFeature;
  WeatherFeatureImpl? _weatherFeature;
  SeasonFeatureImpl? _seasonFeature;

  GameTime get gameTime => _time;

  DefaultCameraController get cameraController => _cameraController;

  PlayerFeatureImpl get playerFeature => _playerFeature;

  EnvironmentManager get environmentManager => _environmentManager;

  FarmPlotGrid get farmPlotGrid => _farmPlotGrid;

  InventoryFeatureImpl get inventory => _inventory;

  CropRegistry get cropRegistry => _cropRegistry;

  SeedRegistry get seedRegistry => _seedRegistry;

  ItemRegistry get itemRegistry => _itemRegistry;

  EconomyFeatureImpl get economy => _economy;

  NPCRegistry get npcRegistry => _npcRegistry;

  NpcFeatureImpl get npcFeature => _npcFeature;

  DialogueSystem get dialogueSystem => _dialogueSystem;

  AnimalRegistry get animalRegistry => _animalRegistry;

  AnimalsFeatureImpl get animalsFeature => _animalsFeature;

  QuestFeatureImpl get questFeature {
    _questFeature ??= QuestFeatureImpl(
      registry: createDefaultQuestRegistry(),
      inventory: _inventory,
      economy: _economy,
    );
    return _questFeature!;
  }

  CraftingFeatureImpl get craftingFeature {
    _craftingFeature ??= CraftingFeatureImpl(
      registry: createDefaultCraftingRegistry(),
      inventory: _inventory,
    );
    return _craftingFeature!;
  }

  FishingFeatureImpl get fishingFeature {
    _fishingFeature ??= FishingFeatureImpl(
      registry: createDefaultFishingRegistry(),
      inventory: _inventory,
      economy: _economy,
    );
    return _fishingFeature!;
  }

  CookingFeatureImpl get cookingFeature {
    _cookingFeature ??= CookingFeatureImpl(
      registry: createDefaultCookingRecipeRegistry(),
      inventory: _inventory,
      economy: _economy,
    );
    return _cookingFeature!;
  }

  WeatherFeatureImpl get weatherFeature {
    _weatherFeature ??= WeatherFeatureImpl();
    return _weatherFeature!;
  }

  SeasonFeatureImpl get seasonFeature {
    _seasonFeature ??= SeasonFeatureImpl();
    return _seasonFeature!;
  }

  SellingFeatureImpl get selling {
    _selling ??= SellingFeatureImpl(
      economy: _economy,
      inventory: _inventory,
      itemRegistry: _itemRegistry,
    );
    return _selling!;
  }

  ShopFeatureImpl get shop {
    _shop ??= createGeneralStore(
      economy: _economy,
      inventory: _inventory,
      itemRegistry: _itemRegistry,
    );
    return _shop!;
  }

  FarmingSystem get farmingSystem {
    _farmingSystem ??= FarmingSystem(
      grid: _farmPlotGrid,
      inventory: _inventory,
      cropRegistry: _cropRegistry,
      seedRegistry: _seedRegistry,
    );
    return _farmingSystem!;
  }

  /// Initializes the world content: camera, environment, farm plots, player,
  /// inventory, economy, shop, selling, and farming system.
  void initialize() {
    // Register seed items
    _seedRegistry.register(
      const SeedItem(id: 'seed_turnip', name: 'Turnip Seeds', cropId: 'turnip'),
    );
    _seedRegistry.register(
      const SeedItem(id: 'seed_carrot', name: 'Carrot Seeds', cropId: 'carrot'),
    );
    _seedRegistry.register(
      const SeedItem(id: 'seed_tomato', name: 'Tomato Seeds', cropId: 'tomato'),
    );
    _seedRegistry.register(
      const SeedItem(id: 'seed_potato', name: 'Potato Seeds', cropId: 'potato'),
    );
    _seedRegistry.register(
      const SeedItem(
        id: 'seed_strawberry',
        name: 'Strawberry Seeds',
        cropId: 'strawberry',
      ),
    );

    // Register item definitions in inventory
    for (final item in _itemRegistry.allItems) {
      _inventory.registerItem(item);
    }

    // Give starting seeds
    _inventory.add('seed_turnip', 5);
    _inventory.add('seed_carrot', 5);
    _inventory.add('seed_tomato', 3);
    _inventory.add('seed_potato', 3);
    _inventory.add('seed_strawberry', 2);

    // Give starting crafting materials
    _inventory.add('material_wood', 20);
    _inventory.add('material_stone', 10);
    _inventory.add('material_fiber', 15);

    _cameraController.setWorldBounds(const ui.Rect.fromLTWH(0, 0, 900, 700));
    _environmentManager.initializeStartingFarm();

    _farmPlotGrid.createGrid(const ui.Offset(60, 480));

    // Initialize farming system
    farmingSystem;

    // Initialize economy
    _economy.initialize();

    // Register plot solids with the movement controller
    final solids = <ui.Rect>[];
    solids.addAll(_environmentManager.solidHitboxes);
    solids.addAll(_farmPlotGrid.solidHitboxes);
    _playerFeature.movementController.solids
      ..clear()
      ..addAll(solids);
    _playerFeature.movementController.worldBounds = const ui.Rect.fromLTWH(
      0,
      0,
      900,
      700,
    );
    _playerFeature.movementController.setSize(16, 16);
    _playerFeature.movementController.position.setValues(300, 400);

    _cameraController.follow(_playerFeature.playerComponent);

    // Initialize town environment
    _environmentManager.initializeTown();

    // Spawn NPCs and add their components to the world
    _npcFeature.spawnAll();
    for (final comp in _npcFeature.components) {
      add(comp);
    }

    // Spawn default animals and add their components to the world
    _animalsFeature.spawnDefaultAnimals();
    for (final comp in _animalsFeature.components) {
      add(comp);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _environmentManager.updateAnimation(dt);
    _cameraController.update(dt);
    farmingSystem.advanceGrowth(dt);

    // Update NPC schedules based on game time
    final secondsOfDay = _time.secondsOfDay;
    _npcFeature.updateSchedules(secondsOfDay);

    // Update animal care and wandering
    _animalsFeature.updateCare(dt);
    _animalsFeature.updateWandering(dt);

    // Advance weather and seasons based on game time
    weatherFeature.advance(dt);
    seasonFeature.advance(dt);
  }
}
