import 'dart:ui' as ui;

import 'package:flame/components.dart';

import '../../features/economy/economy.dart';
import '../../features/economy/selling.dart';
import '../../features/farming/crop_definitions.dart';
import '../../features/farming/farming.dart';
import '../../features/farming/farming_system.dart';
import '../../features/inventory/inventory.dart';
import '../../features/player/player.dart';
import '../../features/shop/shop.dart';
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
  ShopFeatureImpl? _shop;
  SellingFeatureImpl? _selling;
  FarmingSystem? _farmingSystem;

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
  }

  @override
  void update(double dt) {
    super.update(dt);
    _environmentManager.updateAnimation(dt);
    _cameraController.update(dt);
    farmingSystem.advanceGrowth(dt);
  }
}
