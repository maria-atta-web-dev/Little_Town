import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/foundation.dart';

import '../../core/services/service_locator.dart';
import '../../data/models/player_save.dart';
import '../../features/animals/animals.dart';
import '../../features/character_customization/character_customization.dart';
import '../../features/cooking/cooking.dart';
import '../../features/crafting/crafting.dart';
import '../../features/economy/economy.dart';
import '../../features/economy/selling.dart';
import '../../features/farming/building_interior.dart';
import '../../features/farming/crop_definitions.dart';
import '../../features/farming/farming.dart';
import '../../features/farming/farming_system.dart';
import '../../features/farming/orchard.dart';
import '../../features/fishing/fishing.dart';
import '../../features/inventory/inventory.dart';
import '../../features/npc/npc.dart';
import '../../features/player/player.dart';
import '../../features/quests/quests.dart';
import '../../features/seasons/seasons.dart';
import '../../features/shop/shop.dart';
import '../../features/storage/storage.dart';
import '../../features/weather/weather.dart';
import '../../features/workers/workers.dart';
import '../camera/camera_controller.dart';
import '../rendering/world_renderer.dart';
import '../systems/game_time_system.dart';

/// Describes the nearest contextual interaction available to the player.
class InteractionPrompt {
  const InteractionPrompt({
    required this.label,
    required this.kind,
    this.targetId,
    this.enabled = true,
    this.disabledReason,
  });

  final String label;
  final InteractionKind kind;
  final String? targetId;
  final bool enabled;
  final String? disabledReason;

  String get key => '${kind.name}:${targetId ?? ''}';
}

enum InteractionKind {
  npc,
  animal,
  feedingStation,
  gate,
  storageChest,
  woolPacking,
  orchardTree,
  marketStall,
  buildingDoor,
  parkBench,
  communityGarden,
  playground,
  pond,
  farmPlot,
  interiorStation,
}

/// Concise single-objective HUD tracker hint with optional world target.
class ActiveObjectiveHint {
  const ActiveObjectiveHint({
    required this.label,
    this.instruction = '',
    this.rewardText = '',
    this.targetPosition,
    this.isOffScreen = false,
  });

  final String label;
  final String instruction;
  final String rewardText;
  final Vector2? targetPosition;
  final bool isOffScreen;
}

/// Pulsing world-space beacon + arrow marking the active objective location.
class ObjectiveMarkerComponent extends PositionComponent {
  ObjectiveMarkerComponent({required this.targetProvider})
    : super(size: Vector2.all(28), anchor: Anchor.center, priority: 900);

  final Vector2? Function() targetProvider;
  double _timer = 0.0;

  static final ui.Paint _ringPaint = ui.Paint()
    ..color = const ui.Color(0xCCFFD54F)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 2.0;
  static final ui.Paint _arrowFill = ui.Paint()
    ..color = const ui.Color(0xFFFFD54F);
  static final ui.Paint _arrowStroke = ui.Paint()
    ..color = const ui.Color(0xFF4E342E)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.1;

  @override
  void update(double dt) {
    super.update(dt);
    _timer += dt;
  }

  @override
  void render(ui.Canvas canvas) {
    final target = targetProvider();
    if (target == null) return;
    position.setFrom(target);

    final pulse = 1.0 + math.sin(_timer * 4.5) * 0.16;
    final bob = math.sin(_timer * 4.5) * 3.0;
    final cx = size.x / 2;
    final cy = size.y / 2;

    canvas.drawOval(
      ui.Rect.fromCenter(
        center: ui.Offset(cx, cy + 8),
        width: 24 * pulse,
        height: 11 * pulse,
      ),
      _ringPaint,
    );

    final path = ui.Path()
      ..moveTo(cx, cy - 2 + bob)
      ..lineTo(cx - 6, cy - 11 + bob)
      ..lineTo(cx + 6, cy - 11 + bob)
      ..close();
    canvas.drawPath(path, _arrowFill);
    canvas.drawPath(path, _arrowStroke);
  }
}

/// Root world container of the game scene.
///
/// Owns all gameplay systems (player, farm, enclosures, town, NPCs, animals,
/// building interiors, inventory, economy, shop, quests, crafting, fishing,
/// cooking, weather, seasons, clock, and camera) and coordinates save/load.
class GameWorld extends World {
  GameWorld({GameTime? time}) : _clock = GameClock(time: time) {
    _npcFeature = NpcFeatureImpl(
      registry: createDefaultNPCRegistry(),
      timeProvider: () => _clock.current.secondsOfDay,
    );
    _dialogueSystem = DialogueSystem(npcFeature: _npcFeature);
    _animalsFeature = AnimalsFeatureImpl(
      registry: createDefaultAnimalRegistry(),
    );
    _weatherFeature = WeatherFeatureImpl();
    _seasonFeature = SeasonFeatureImpl();
    _environmentManager = EnvironmentManager(isNightProvider: _isNightOrDusk);
    add(
      WorldRenderer(
        timeProvider: () => _clock.current,
        weatherProvider: () => _weatherFeature.currentWeather,
        seasonProvider: () => _seasonFeature.currentSeason,
        worldWidth: exteriorWidth,
        worldHeight: exteriorHeight,
      ),
    );
    add(_environmentManager);
    add(_farmPlotGrid);
    add(_orchardManager);
    add(_playerFeature.playerComponent);
    add(
      ObjectiveMarkerComponent(
        targetProvider: () =>
            isInsideBuilding ? null : currentObjectiveHint()?.targetPosition,
      ),
    );
  }

  static const double exteriorWidth = 1480.0;
  static const double exteriorHeight = 1020.0;
  static const ui.Rect exteriorBounds = ui.Rect.fromLTWH(
    0,
    0,
    exteriorWidth,
    exteriorHeight,
  );
  static const double _inGameSecondsPerRealSecond = 12.0;

  GameClock _clock;
  double _clockAccumulator = 0.0;
  double _hudSyncAccumulator = 0.0;
  bool _initialized = false;
  int _energy = 100;
  int _hunger = 100;
  int _hygiene = 100;
  int _hungerSecondAccumulator = 0;
  int _lastBenchRestDay = 0;
  int _experience = 0;
  int _bankCoins = 0;
  final List<String> _bankTransactions = <String>[];
  int _farmStage = 1;
  int _unlockedPlotTier = 1;
  int _hoeTier = 1;
  int _wateringTier = 1;
  bool _tutorialCompleted = false;
  bool _seedRecoveryClaimed = false;
  MovementInput _activeInput = const MovementInput();

  BuildingInteriorDef? _activeInterior;
  InteriorSceneComponent? _interiorScene;
  Vector2? _exteriorReturnPosition;

  final ValueNotifier<int> hudRevision = ValueNotifier<int>(0);

  final DefaultCameraController _cameraController = DefaultCameraController();
  late final EnvironmentManager _environmentManager;
  final BuildingInteriorRegistry _buildingInteriors =
      BuildingInteriorRegistry();
  final FarmPlotGrid _farmPlotGrid = FarmPlotGrid(
    columns: 6,
    rows: 4,
    plotSize: 36.0,
    spacing: 8.0,
    includeExpansion: true,
  );
  final OrchardManager _orchardManager = OrchardManager();
  final PlayerFeatureImpl _playerFeature = PlayerFeatureImpl(
    config: const PlayerConfig(
      walkSpeed: 48.0,
      runSpeed: 74.0,
      pixelSize: 4.0,
      interactionRange: 48.0,
    ),
  );
  final InventoryFeatureImpl _inventory = InventoryFeatureImpl();
  final CropRegistry _cropRegistry = createDefaultCropRegistry();
  final SeedRegistry _seedRegistry = SeedRegistry();
  final ItemRegistry _itemRegistry = createDefaultItemRegistry();
  final FarmStorageImpl _farmStorage = FarmStorageImpl();
  final WorkersFeatureImpl _workersFeature = WorkersFeatureImpl();
  final EconomyFeatureImpl _economy = EconomyFeatureImpl(initialCoins: 100);
  final NPCRegistry _npcRegistry = createDefaultNPCRegistry();
  late final NpcFeatureImpl _npcFeature;
  late final DialogueSystem _dialogueSystem;
  final AnimalRegistry _animalRegistry = createDefaultAnimalRegistry();
  late final AnimalsFeatureImpl _animalsFeature;
  late final WeatherFeatureImpl _weatherFeature;
  late final SeasonFeatureImpl _seasonFeature;

  ShopFeatureImpl? _shop;
  SellingFeatureImpl? _selling;
  FarmingSystem? _farmingSystem;
  QuestFeatureImpl? _questFeature;
  CraftingFeatureImpl? _craftingFeature;
  FishingFeatureImpl? _fishingFeature;
  CookingFeatureImpl? _cookingFeature;

  GameTime get gameTime => _clock.current;
  int get energy => _energy;
  int get hunger => _hunger;
  int get hygiene => _hygiene;
  bool get isHungry => _hunger <= 35;
  bool get needsWash => _hygiene <= 40;
  int get experience => _experience;
  int get bankCoins => _bankCoins;
  List<String> get bankTransactions =>
      List<String>.unmodifiable(_bankTransactions);
  int get farmStage => _farmStage;
  int get unlockedPlotTier => _unlockedPlotTier;
  int get hoeTier => _hoeTier;
  int get wateringTier => _wateringTier;
  bool get tutorialCompleted => _tutorialCompleted;
  bool get seedRecoveryClaimed => _seedRecoveryClaimed;
  set tutorialCompleted(bool value) {
    _tutorialCompleted = value;
    notifyHud();
  }

  bool isPaused = false;
  String? _selectedInteractionKey;
  static const List<String> _storyQuestOrder = <String>[
    'story_day_1',
    'story_day_2',
    'story_day_3',
    'story_day_4',
    'story_day_5',
    'story_day_6',
  ];
  bool get isInsideBuilding => _activeInterior != null;
  BuildingInteriorDef? get activeInterior => _activeInterior;
  BuildingInteriorRegistry get buildingInteriors => _buildingInteriors;
  String get playerName {
    final name = _playerFeature.characterAppearance?.name.trim() ?? '';
    return name.isEmpty ? 'Farmer' : name;
  }

  String get farmhouseTitle => "$playerName's Farmhouse";
  String? get activeInteriorTitle => _activeInterior == null
      ? null
      : _buildingInteriors.titleFor(_activeInterior!, playerName: playerName);

  DefaultCameraController get cameraController => _cameraController;
  PlayerFeatureImpl get playerFeature => _playerFeature;
  EnvironmentManager get environmentManager => _environmentManager;
  FarmPlotGrid get farmPlotGrid => _farmPlotGrid;
  OrchardManager get orchardManager => _orchardManager;
  InventoryFeatureImpl get inventory => _inventory;
  CropRegistry get cropRegistry => _cropRegistry;
  SeedRegistry get seedRegistry => _seedRegistry;
  ItemRegistry get itemRegistry => _itemRegistry;
  FarmStorageImpl get farmStorage => _farmStorage;
  WorkersFeatureImpl get workersFeature => _workersFeature;
  EconomyFeatureImpl get economy => _economy;
  NPCRegistry get npcRegistry => _npcRegistry;
  NpcFeatureImpl get npcFeature => _npcFeature;
  DialogueSystem get dialogueSystem => _dialogueSystem;
  AnimalRegistry get animalRegistry => _animalRegistry;
  AnimalsFeatureImpl get animalsFeature => _animalsFeature;
  WeatherFeatureImpl get weatherFeature => _weatherFeature;
  SeasonFeatureImpl get seasonFeature => _seasonFeature;

  bool _isNightOrDusk() {
    final sec = _clock.current.secondsOfDay;
    return sec >= 18 * 3600 || sec < 6 * 3600;
  }

  QuestFeatureImpl get questFeature {
    if (_questFeature == null) {
      final registry = createDefaultQuestRegistry();
      registerCommunityQuests(registry);
      _questFeature = QuestFeatureImpl(
        registry: registry,
        inventory: _inventory,
        economy: _economy,
      );
    }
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
    if (_cookingFeature == null) {
      final reg = createDefaultCookingRecipeRegistry();
      reg.register(
        const CookingRecipeData(
          id: 'recipe_fruit_salad',
          name: 'Orchard Fruit Salad',
          description: 'Fresh orchard apple and orange medley.',
          ingredients: [
            CookingIngredient(itemId: 'food_apple', quantity: 1),
            CookingIngredient(itemId: 'fruit_orange', quantity: 1),
          ],
          outputItemId: 'fruit_salad',
          outputQuantity: 1,
          energyRestored: 42,
          cookDurationSeconds: 3,
        ),
      );
      reg.register(
        const CookingRecipeData(
          id: 'recipe_cherry_tart',
          name: 'Cherry Tart',
          description: 'Baked tart with orchard cherries and sweet sugar.',
          ingredients: [
            CookingIngredient(itemId: 'fruit_cherry', quantity: 1),
            CookingIngredient(itemId: 'wheat', quantity: 1),
          ],
          outputItemId: 'food_cherry_tart',
          outputQuantity: 1,
          energyRestored: 38,
          cookDurationSeconds: 4,
        ),
      );
      reg.register(
        const CookingRecipeData(
          id: 'recipe_peach_cobbler',
          name: 'Peach Cobbler',
          description: 'Golden baked peaches with flour and butter.',
          ingredients: [
            CookingIngredient(itemId: 'fruit_peach', quantity: 1),
            CookingIngredient(itemId: 'cooking_flour', quantity: 1),
          ],
          outputItemId: 'food_peach_cobbler',
          outputQuantity: 1,
          energyRestored: 40,
          cookDurationSeconds: 4,
        ),
      );
      reg.register(
        const CookingRecipeData(
          id: 'recipe_mango_smoothie',
          name: 'Mango Smoothie',
          description: 'Velvety orchard mango blended with fresh milk.',
          ingredients: [
            CookingIngredient(itemId: 'fruit_mango', quantity: 1),
            CookingIngredient(itemId: 'animal_product_milk', quantity: 1),
          ],
          outputItemId: 'food_mango_smoothie',
          outputQuantity: 1,
          energyRestored: 36,
          cookDurationSeconds: 2,
        ),
      );
      _cookingFeature = CookingFeatureImpl(
        registry: reg,
        inventory: _inventory,
        economy: _economy,
      );
    }
    return _cookingFeature!;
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

  /// Sets the active virtual joystick or directional pad input.
  void setMovementInput(MovementInput input) {
    _activeInput = input;
    if (!input.isMoving) {
      _playerFeature.movementController.velocity.setZero();
    }
    _playerFeature.playerComponent.updateFromInput(input);
  }

  /// Immediately clears movement input and zeroes player velocity.
  void stopMovement() {
    setMovementInput(const MovementInput());
  }

  /// Explicitly locks the active contextual interaction to [prompt].
  void selectInteractionTarget(InteractionPrompt prompt) {
    _selectedInteractionKey = prompt.key;
    notifyHud();
  }

  /// Consumes [amount] energy, clamping to 0..100, and gently updates hunger and hygiene.
  bool consumeEnergy(int amount) {
    if (_energy < amount) {
      return false;
    }
    _energy = (_energy - amount).clamp(0, 100);
    if (amount > 0) {
      final hungerCost = amount >= 5 ? 2 : 1;
      _hunger = (_hunger - hungerCost).clamp(10, 100);
      _hygiene = (_hygiene - 1).clamp(15, 100);
    }
    notifyHud();
    return true;
  }

  /// Restores [amount] energy, clamping to 0..100.
  void restoreEnergy(int amount) {
    _energy = (_energy + amount).clamp(0, 100);
    notifyHud();
  }

  /// Adjusts [hunger] by [delta], clamping to 10..100.
  void adjustHunger(int delta) {
    _hunger = (_hunger + delta).clamp(10, 100);
    notifyHud();
  }

  /// Adjusts [hygiene] by [delta], clamping to 15..100.
  void adjustHygiene(int delta) {
    _hygiene = (_hygiene + delta).clamp(15, 100);
    notifyHud();
  }

  /// Washes hands and face at the farmhouse sink to refresh hygiene.
  ({bool success, String message}) washAtSink() {
    if (_hygiene >= 100) {
      return (success: false, message: 'You are already clean and fresh!');
    }
    _hygiene = (_hygiene + 45).clamp(0, 100);
    _playerFeature.useTool(PlayerActionType.wash);
    notifyHud();
    return (
      success: true,
      message: 'Washed hands & face! Hygiene is now $_hygiene%.',
    );
  }

  /// Takes a warm relaxing shower inside the farmhouse bathroom.
  ({bool success, String message}) takeShower() {
    if (_hygiene >= 100 && _energy >= 100) {
      return (
        success: false,
        message: 'Already feeling squeaky clean and rested!',
      );
    }
    _hygiene = 100;
    _energy = (_energy + 5).clamp(0, 100);
    _playerFeature.useTool(PlayerActionType.wash);
    notifyHud();
    return (
      success: true,
      message: 'Took a warm shower! Hygiene 100% (+5% Energy).',
    );
  }

  /// Returns true when the player has lost all seeds, has no planted crops,
  /// cannot afford Turnip Seeds (5c), and has not yet claimed starter relief.
  bool get canClaimSeedRelief {
    if (_seedRecoveryClaimed || _economy.coins >= 5) {
      return false;
    }
    for (final seed in _seedRegistry.allSeeds) {
      if (_inventory.quantityOf(seed.id) > 0 ||
          _farmStorage.quantityOf(seed.id) > 0) {
        return false;
      }
    }
    for (final plot in _farmPlotGrid.plots) {
      if (plot.isPlanted) {
        return false;
      }
    }
    return true;
  }

  /// Grants a one-time starter pack of 3 Turnip Seeds at the Supermarket
  /// only when the player is stranded with zero seeds, zero planted crops,
  /// and fewer than 5 coins.
  ({bool success, String message}) claimEmergencySeedRelief() {
    if (_seedRecoveryClaimed) {
      return (
        success: false,
        message: 'Starter seed relief has already been claimed on this save.',
      );
    }
    if (!canClaimSeedRelief) {
      return (
        success: false,
        message: 'You already have seeds, growing crops, or enough coins to buy seeds.',
      );
    }
    final seedDef = _itemRegistry.itemById('seed_turnip');
    if (!_inventory.canFitAll('seed_turnip', 3, seedDef)) {
      return (
        success: false,
        message: 'Your Bag is full! Make space before claiming starter seeds.',
      );
    }
    _inventory.add('seed_turnip', 3, seedDef);
    _seedRecoveryClaimed = true;
    notifyHud();
    return (
      success: true,
      message: 'Received 3 Turnip Seeds from Town Farm Relief!',
    );
  }

  /// Eats 1 unit of [itemId] from inventory and restores energy if edible.
  ({bool success, String message, int energyRestored}) eatFood(String itemId) {
    final gain = energyRestoreForItem(itemId);
    if (gain <= 0) {
      return (
        success: false,
        message: 'That item cannot be eaten.',
        energyRestored: 0,
      );
    }
    if (!_inventory.has(itemId, 1)) {
      return (
        success: false,
        message: 'You do not have any left.',
        energyRestored: 0,
      );
    }
    _inventory.remove(itemId, 1);
    restoreEnergy(gain);
    final hungerGain = hungerRestoreForItem(itemId);
    if (hungerGain > 0) {
      _hunger = (_hunger + hungerGain).clamp(0, 100);
    }
    _playerFeature.useTool(PlayerActionType.eat);
    notifyHud();
    final name = _itemRegistry.itemById(itemId)?.name ?? itemId;
    return (
      success: true,
      message: 'Ate $name (+$gain Energy, +$hungerGain Hunger)!',
      energyRestored: gain,
    );
  }

  /// Unlocks the next farmland expansion tier (1 -> 2: 150c, 2 -> 3: 300c).
  ({bool success, String message}) expandFarmLand() {
    if (_unlockedPlotTier >= 3) {
      return (success: false, message: 'All farm land is already unlocked!');
    }
    final cost = _unlockedPlotTier == 1 ? 150 : 300;
    if (!_economy.canAfford(cost)) {
      return (success: false, message: 'Need $cost coins to expand farmland.');
    }
    _economy.removeCoins(cost);
    _unlockedPlotTier++;
    _farmPlotGrid.setUnlockedTier(_unlockedPlotTier);
    _recomputeFarmStage();
    notifyHud();
    return (
      success: true,
      message: 'Unlocked 6 more fertile plots (Tier $_unlockedPlotTier)!',
    );
  }

  /// Upgrades [tool] tier (1 -> 2: 100c, 2 -> 3: 220c).
  ({bool success, String message}) upgradeTool(ToolType tool) {
    if (tool != ToolType.hoe && tool != ToolType.wateringCan) {
      return (
        success: false,
        message: 'Only Hoe and Watering Can can be upgraded.',
      );
    }
    final currentTier = tool == ToolType.hoe ? _hoeTier : _wateringTier;
    if (currentTier >= 3) {
      return (success: false, message: 'Tool is already at maximum tier!');
    }
    final cost = currentTier == 1 ? 100 : 220;
    if (!_economy.canAfford(cost)) {
      return (success: false, message: 'Need $cost coins for this upgrade.');
    }
    _economy.removeCoins(cost);
    if (tool == ToolType.hoe) {
      _hoeTier++;
      farmingSystem.hoeTier = _hoeTier;
    } else {
      _wateringTier++;
      farmingSystem.wateringTier = _wateringTier;
    }
    _recomputeFarmStage();
    notifyHud();
    final label = tool == ToolType.hoe ? 'Hoe' : 'Watering Can';
    final tierNow = tool == ToolType.hoe ? _hoeTier : _wateringTier;
    return (success: true, message: '$label upgraded to Tier $tierNow!');
  }

  /// Deposits [amount] coins into the Town Bank safely.
  ({bool success, String message}) depositToBank(int amount) {
    if (amount <= 0) {
      return (success: false, message: 'Enter a positive amount.');
    }
    if (!_economy.canAfford(amount)) {
      return (success: false, message: 'Not enough coins in wallet.');
    }
    _economy.removeCoins(amount);
    _bankCoins += amount;
    _recordBankEntry('Deposited +$amount c (Savings: $_bankCoins c)');
    _recomputeFarmStage();
    notifyHud();
    return (success: true, message: 'Deposited $amount coins into Bank.');
  }

  /// Withdraws [amount] coins from the Town Bank safely.
  ({bool success, String message}) withdrawFromBank(int amount) {
    if (amount <= 0) {
      return (success: false, message: 'Enter a positive amount.');
    }
    if (_bankCoins < amount) {
      return (success: false, message: 'Not enough savings in Bank.');
    }
    _bankCoins -= amount;
    _economy.addCoins(amount);
    _recordBankEntry('Withdrew -$amount c (Savings: $_bankCoins c)');
    notifyHud();
    return (success: true, message: 'Withdrew $amount coins from Bank.');
  }

  void _recordBankEntry(String entry) {
    _bankTransactions.insert(0, entry);
    if (_bankTransactions.length > 15) {
      _bankTransactions.removeLast();
    }
  }

  /// Free clinic rest restoring player energy up to 60%.
  ({bool success, String message}) clinicFirstAid() {
    if (_energy >= 60) {
      return (
        success: false,
        message: 'You look well rested ($energy% Energy)!',
      );
    }
    restoreEnergy(60 - _energy);
    return (
      success: true,
      message: 'First-aid rest & warm tea restored energy to 60%!',
    );
  }

  /// Paid full wellness checkup (15 coins) restoring player energy to 100%.
  ({bool success, String message}) clinicCheckup() {
    const cost = 15;
    if (_energy >= 100) {
      return (success: false, message: 'Your energy is already 100%!');
    }
    if (!_economy.canAfford(cost)) {
      return (
        success: false,
        message: 'Need $cost coins for a full clinic checkup.',
      );
    }
    _economy.removeCoins(cost);
    restoreEnergy(100 - _energy);
    return (
      success: true,
      message: 'Full checkup complete! Energy restored to 100%.',
    );
  }

  /// Orders a meal from Cozy Bistro for immediate dining or packing.
  ({bool success, String message, int energyRestored}) orderRestaurantMeal(
    String itemId, {
    required bool eatNow,
  }) {
    final item = _itemRegistry.itemById(itemId);
    if (item == null) {
      return (
        success: false,
        message: 'That dish is not on the menu.',
        energyRestored: 0,
      );
    }
    final price = item.buyValue ?? 20;
    if (price <= 0 || !_economy.canAfford(price)) {
      return (
        success: false,
        message: 'Not enough coins ($price c needed).',
        energyRestored: 0,
      );
    }
    if (!eatNow) {
      if (!_inventory.canFitAll(itemId, 1, item)) {
        return (
          success: false,
          message: 'Your Bag is full!',
          energyRestored: 0,
        );
      }
      _economy.removeCoins(price);
      _inventory.add(itemId, 1, item);
      notifyHud();
      return (
        success: true,
        message: 'Packed ${item.name} into your Bag!',
        energyRestored: 0,
      );
    }
    final gain = energyRestoreForItem(itemId);
    if (_energy >= 100) {
      return (
        success: false,
        message: 'You are already full of energy (100%)! Pack it for later.',
        energyRestored: 0,
      );
    }
    _economy.removeCoins(price);
    restoreEnergy(gain);
    final hungerGain = hungerRestoreForItem(itemId);
    if (hungerGain > 0) {
      _hunger = (_hunger + hungerGain).clamp(0, 100);
    }
    _playerFeature.useTool(PlayerActionType.eat);
    notifyHud();
    return (
      success: true,
      message: 'Enjoyed ${item.name}! (+$gain% Energy, +$hungerGain% Hunger)',
      energyRestored: gain,
    );
  }

  /// Checks Police Lost & Found and returns a missing essential starter tool
  /// only if absent from both player inventory and farm storage.
  ({bool success, String message, String? restoredItemId})
  claimLostFoundToolAssistance() {
    for (final toolId in const <String>['tool_hoe', 'tool_watering_can']) {
      final totalOwned =
          _inventory.quantityOf(toolId) + _farmStorage.quantityOf(toolId);
      if (totalOwned == 0) {
        final itemDef = _itemRegistry.itemById(toolId);
        if (itemDef == null || !_inventory.canFitAll(toolId, 1, itemDef)) {
          return (
            success: false,
            message:
                'Found your missing ${itemDef?.name ?? toolId}, but your Bag is full!',
            restoredItemId: null,
          );
        }
        _inventory.add(toolId, 1, itemDef);
        notifyHud();
        return (
          success: true,
          message:
              'Officer Bilal returned your missing ${itemDef.name} from Lost & Found!',
          restoredItemId: toolId,
        );
      }
    }
    return (
      success: false,
      message: 'Your Hoe and Watering Can are both safely accounted for!',
      restoredItemId: null,
    );
  }

  /// Current town safety summary displayed at the Police Station.
  ({int closedGates, int totalGates, int activeWorkers, String weatherSummary})
  townSafetyStatus() {
    final gates = _animalsFeature.gates;
    final closed = gates.where((g) => !g.isOpen).length;
    final activeWorkers = _workersFeature.hiredWorkers
        .where((w) => !w.isPaused)
        .length;
    return (
      closedGates: closed,
      totalGates: gates.length,
      activeWorkers: activeWorkers,
      weatherSummary:
          '${_seasonFeature.seasonData.name} • ${_weatherFeature.weatherData.name}',
    );
  }

  /// Rests gently on a town park bench once per day for a calming +5% energy boost.
  ({bool success, String message}) restOnParkBench() {
    if (_lastBenchRestDay == _clock.current.day || _energy >= 80) {
      return (
        success: false,
        message: 'You take a peaceful look across the square from the bench.',
      );
    }
    _lastBenchRestDay = _clock.current.day;
    restoreEnergy(5);
    _playerFeature.useTool(PlayerActionType.interact);
    notifyHud();
    return (
      success: true,
      message: 'Rested on the park bench and enjoyed the breeze (+5% Energy).',
    );
  }

  /// Waters the neighborhood Community Garden bed alongside villagers.
  ({bool success, String message}) waterCommunityGarden() {
    final garden = _environmentManager.communityGarden;
    if (garden == null) {
      return (success: false, message: 'No community garden nearby.');
    }
    if (garden.isWatered) {
      return (
        success: false,
        message: 'The Community Garden is already freshly watered today!',
      );
    }
    if (!consumeEnergy(1)) {
      return (
        success: false,
        message: 'Too tired right now — rest or eat first.',
      );
    }
    garden.markWatered();
    _playerFeature.useTool(PlayerActionType.water);
    _npcFeature.friendshipFor('npc_gardener_elsa').friendshipPoints += 2;
    reportQuestProgress(ObjectiveType.waterCrop, 'community_garden', 1);
    reportQuestProgress(ObjectiveType.waterCrop, 'any', 1);
    notifyHud();
    return (
      success: true,
      message: 'Watered the Community Garden with Elsa! (+2 Friendship)',
    );
  }

  /// Friendly status check at the fenced neighborhood playground.
  ({bool success, String message}) inspectPlayground() {
    _playerFeature.useTool(PlayerActionType.interact);
    return (
      success: true,
      message: 'Safe Playground: Sara & Zayd stay safely inside the fenced play area.',
    );
  }

  void _recomputeFarmStage() {
    final totalWealth = _economy.coins + _bankCoins;
    if (_unlockedPlotTier >= 3 && totalWealth >= 600) {
      _farmStage = 4;
    } else if (_unlockedPlotTier >= 2 && totalWealth >= 300) {
      _farmStage = 3;
    } else if (totalWealth >= 120 || _hoeTier >= 2 || _wateringTier >= 2) {
      _farmStage = 2;
    } else {
      _farmStage = 1;
    }
  }

  /// Hires a worker from the Employment Board and adds them to the world.
  ({bool success, String message}) hireWorker(WorkerCatalogEntry entry) {
    final res = _workersFeature.hireWorker(entry, _economy, _farmStage);
    if (res.success) {
      for (final comp in _workersFeature.components) {
        if (comp.parent == null) {
          add(comp);
        }
      }
      _recomputeFarmStage();
      reportQuestProgress(ObjectiveType.hireWorker, entry.id);
      notifyHud();
    }
    return res;
  }

  /// Sleeps until next morning, restoring energy to 100%, refreshing needs,
  /// advancing daily world/NPC/mission progression, and paying salaries.
  List<String> sleepUntilMorning() {
    _energy = 100;
    if (_hunger < 75) {
      _hunger = 75;
    }
    _hygiene = (_hygiene + 15).clamp(0, 100);
    final nextDay = _clock.current.day + 1;
    _clock = GameClock(
      time: GameTime(day: nextDay, secondsOfDay: 6 * 3600),
    );
    _clockAccumulator = 0.0;
    _environmentManager.communityGarden?.resetDaily();
    _lastBenchRestDay = 0;

    farmingSystem.advanceGrowth(
      18.0,
      seasonMultiplier: _seasonFeature.cropGrowthMultiplier,
      autoWater: _weatherFeature.watersCrops,
    );
    _orchardManager.advanceAllGrowth(
      18.0,
      seasonMultiplier: _seasonFeature.cropGrowthMultiplier,
      autoWater: _weatherFeature.watersCrops,
      season: _seasonFeature.currentSeason,
    );
    for (final slot in _orchardManager.slots) {
      if (slot.isPlanted) {
        slot.syncGameTime(nextDay, 6 * 3600);
      }
    }
    _animalsFeature.updateCare(1800.0);
    _npcFeature.updateSchedules(_clock.current.secondsOfDay);
    reportQuestProgress(ObjectiveType.sleepDay, 'any');
    initializeQuests();

    final salaryNotes = _workersFeature.processDailySalaries(_economy);
    _recomputeFarmStage();
    notifyHud();
    return salaryNotes;
  }

  /// Signals HUD listeners to refresh displayed values.
  void notifyHud() {
    hudRevision.value++;
  }

  /// Reports progress for any active quest matching [type] and [targetId].
  /// Auto-claims completed mainStory quests so daily story progression flows seamlessly.
  List<String> reportQuestProgress(
    ObjectiveType type,
    String targetId, [
    int amount = 1,
  ]) {
    final completedStories = <String>[];
    for (final state in questFeature.questsByStatus(QuestStatus.active)) {
      final data = questFeature.dataFor(state.questId);
      if (data == null) continue;
      for (int i = 0; i < data.objectives.length; i++) {
        final obj = data.objectives[i];
        if (obj.type == type &&
            (obj.targetId == targetId || obj.targetId == 'any')) {
          questFeature.reportProgress(data.id, i, amount);
        }
      }
      final updated = questFeature.stateFor(data.id);
      if (data.type == QuestType.mainStory &&
          updated.status == QuestStatus.completed &&
          !updated.claimed) {
        final claim = questFeature.complete(data.id);
        if (claim.success) {
          _experience += data.reward.experience;
          completedStories.add(data.title);
          for (final nextId in data.unlockQuests) {
            questFeature.makeAvailable(nextId);
            questFeature.accept(nextId);
          }
        }
      }
    }
    return completedStories;
  }

  /// Ensures all registered quests exist in [questFeature] and unlocks starters
  /// sequentially without ever resetting or repeating completed missions.
  void initializeQuests() {
    for (final quest in questFeature.registry.allQuests) {
      questFeature.stateFor(quest.id);
    }
    final hasAnyStartedStory = _storyQuestOrder.any((id) {
      final s = questFeature.stateFor(id).status;
      return s == QuestStatus.active || s == QuestStatus.completed;
    });
    if (!hasAnyStartedStory) {
      questFeature.makeAvailable('story_day_1');
      questFeature.accept('story_day_1');
    } else {
      for (int i = 0; i < _storyQuestOrder.length - 1; i++) {
        final current = questFeature.stateFor(_storyQuestOrder[i]);
        final next = questFeature.stateFor(_storyQuestOrder[i + 1]);
        if (current.status == QuestStatus.completed &&
            (next.status == QuestStatus.locked ||
                next.status == QuestStatus.available)) {
          questFeature.makeAvailable(_storyQuestOrder[i + 1]);
          questFeature.accept(_storyQuestOrder[i + 1]);
        }
      }
    }
    for (final starterId in const [
      'quest_first_harvest',
      'quest_gift_for_mara',
      'quest_fish_for_leo',
      'quest_craft_fence',
      'quest_community_garden',
      'quest_community_delivery',
      'quest_community_park_timber',
      'quest_community_helpers_care',
    ]) {
      final st = questFeature.stateFor(starterId);
      if (st.status == QuestStatus.locked) {
        questFeature.makeAvailable(starterId);
      }
    }
  }

  /// Initializes the world content cleanly (idempotent).
  void initialize() {
    if (_initialized) return;
    _initialized = true;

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

    for (final item in _itemRegistry.allItems) {
      _inventory.registerItem(item);
    }

    _giveStartingItems();
    _economy.initialize();
    initializeQuests();

    _cameraController.setWorldBounds(exteriorBounds);
    _environmentManager.initializeStartingFarm();
    _environmentManager.initializeTown();

    _setupAnimalEnclosures();

    _farmPlotGrid.createGrid(const ui.Offset(58, 480));
    _orchardManager.initializeDefaultOrchard();
    farmingSystem;
    farmingSystem.selectTool(ToolType.hoe);

    _refreshExteriorSolids();
    _playerFeature.movementController.worldBounds = exteriorBounds;
    _playerFeature.movementController.setSize(16, 18);
    _playerFeature.movementController.position.setValues(258, 290);
    _playerFeature.syncPosition();

    _applyServiceAppearance();
    _cameraController.follow(_playerFeature.playerComponent);
    _cameraController.snapToTarget();

    _npcFeature.spawnAll();
    for (final comp in _npcFeature.components) {
      add(comp);
    }

    _animalsFeature.spawnDefaultAnimals();
    for (final comp in _animalsFeature.components) {
      add(comp);
    }
  }

  void _setupAnimalEnclosures() {
    final gates = <EnclosureGateComponent>[];
    final stations = <FeedingStationComponent>[];

    for (final enclosure in _animalsFeature.enclosures.all) {
      final fence = EnclosureFenceComponent(enclosure: enclosure);
      add(fence);

      final gate = EnclosureGateComponent(enclosure: enclosure);
      gates.add(gate);
      add(gate);

      final station = FeedingStationComponent(
        enclosureId: enclosure.id,
        animalType: enclosure.animalType,
        rect: enclosure.feedingStationRect,
      );
      stations.add(station);
      add(station);
    }

    _animalsFeature.attachEnvironment(feedingStations: stations, gates: gates);
  }

  void _refreshExteriorSolids() {
    final exteriorSolids = <ui.Rect>[
      ..._environmentManager.solidHitboxes,
      ..._animalsFeature.enclosureSolidHitboxes,
    ];
    if (!isInsideBuilding) {
      _playerFeature.movementController.solids
        ..clear()
        ..addAll(exteriorSolids);
    }

    final aiExclusionZones = <ui.Rect>[
      ...exteriorSolids,
      EnvironmentManager.farmPlotFenceRect,
      for (final enclosure in _animalsFeature.enclosures.all) enclosure.bounds,
    ];
    _npcFeature.setNavigationConstraints(
      solids: aiExclusionZones,
      worldBounds: exteriorBounds,
    );
    _animalsFeature.updateSolidObstacles(aiExclusionZones);
    _workersFeature.setNavigationConstraints(
      solids: aiExclusionZones,
      worldBounds: exteriorBounds,
    );
  }

  /// Toggles an animal enclosure gate and immediately refreshes solid collision.
  void toggleEnclosureGate(EnclosureGateComponent gate) {
    gate.toggle();
    if (!gate.isOpen) {
      final mc = _playerFeature.movementController;
      final gateZone = gate.hitbox.inflate(1.5);
      if (mc.hitbox.overlaps(gateZone)) {
        final halfW = mc.size.x / 2;
        if (mc.position.x <= gate.hitbox.center.dx) {
          mc.position.x = gate.hitbox.left - halfW - 2.0;
        } else {
          mc.position.x = gate.hitbox.right + halfW + 2.0;
        }
        mc.position.x = mc.position.x
            .clamp(exteriorBounds.left + halfW, exteriorBounds.right - halfW)
            .toDouble();
        _playerFeature.syncPosition();
      }
    }
    _refreshExteriorSolids();
    notifyHud();
  }

  /// Enters [def] interior if not already inside.
  void enterBuilding(BuildingInteriorDef def) {
    if (isInsideBuilding) return;
    _exteriorReturnPosition = def.exteriorReturnPosition.clone();
    _activeInterior = def;

    _interiorScene?.removeFromParent();
    _interiorScene = InteriorSceneComponent(def: def);
    add(_interiorScene!);

    _playerFeature.movementController.solids
      ..clear()
      ..addAll(def.furnitureSolids);
    _playerFeature.movementController.worldBounds = def.walkableBounds;
    _playerFeature.movementController.position.setFrom(def.spawnPosition);
    _playerFeature.syncPosition();

    _cameraController.setWorldBounds(def.roomBounds.inflate(80));
    _cameraController.snapToTarget();
    notifyHud();
  }

  /// Exits the current interior back to the exact exterior return position.
  void exitBuilding() {
    if (!isInsideBuilding) return;
    _interiorScene?.removeFromParent();
    _interiorScene = null;

    final returnPos = _exteriorReturnPosition ?? Vector2(258, 290);
    _activeInterior = null;
    _exteriorReturnPosition = null;

    _playerFeature.movementController.worldBounds = exteriorBounds;
    _refreshExteriorSolids();
    _playerFeature.movementController.position.setFrom(returnPos);
    _playerFeature.syncPosition();

    _cameraController.setWorldBounds(exteriorBounds);
    _cameraController.snapToTarget();
    notifyHud();
  }

  /// Places [feedItemId] inside the animal's enclosure, walks the animal to it,
  /// and starts its eating + production cycle after validating compatibility.
  FeedResult feedAnimalInteractive(String animalId, String feedItemId) {
    if (!_inventory.has(feedItemId, 1)) {
      return const FeedResult(
        success: false,
        message: 'You do not have that food in your Bag.',
        producedItemId: null,
      );
    }
    final comp = _animalsFeature.componentFor(animalId);
    if (comp == null) {
      return const FeedResult(
        success: false,
        message: 'Animal not found nearby.',
        producedItemId: null,
      );
    }
    final enc = comp.enclosure;
    final candidates = <Vector2>[
      comp.position + Vector2(20, 6),
      comp.position + Vector2(-20, 6),
      comp.position + Vector2(0, 18),
      comp.position + Vector2(0, -18),
      if (enc != null) enc.feedingSpot.clone(),
      if (enc != null)
        Vector2(enc.walkableBounds.center.dx, enc.walkableBounds.center.dy),
    ];
    var dropSpot = comp.position + Vector2(18, 6);
    var bestDist = -1.0;
    for (final raw in candidates) {
      final clamped = enc != null
          ? enc.clampToWalkable(raw, padding: 4.5)
          : raw;
      final dist = clamped.distanceTo(comp.position);
      if (dist > bestDist) {
        bestDist = dist;
        dropSpot = clamped;
      }
      if (dist >= 14.0) {
        dropSpot = clamped;
        break;
      }
    }
    final feedPile = PlacedFeedComponent(
      worldPosition: dropSpot,
      feedItemId: feedItemId,
    );
    final result = _animalsFeature.feedAnimal(
      animalId,
      feedItemId,
      walkToFoodSpot: dropSpot,
      onArrivedAtFood: () {
        feedPile.beginBeingEaten(duration: 3.2);
      },
    );
    if (result.success) {
      _inventory.remove(feedItemId, 1);
      add(feedPile);
      _playerFeature.useTool(PlayerActionType.feed);
      reportQuestProgress(ObjectiveType.feedAnimal, 'any');
      notifyHud();
    }
    return result;
  }

  /// Places [feedItemId] from inventory into an enclosure's feeding station.
  FeedResult feedEnclosureFromInventory(String enclosureId, String feedItemId) {
    final station = _animalsFeature.feedingStationFor(enclosureId);
    if (station == null) {
      return const FeedResult(
        success: false,
        message: 'Feeding station not found.',
        producedItemId: null,
      );
    }
    if (station.foodCharges >= 4) {
      return const FeedResult(
        success: false,
        message: 'Feeding trough is already full!',
        producedItemId: null,
      );
    }
    if (!_inventory.has(feedItemId, 1)) {
      return const FeedResult(
        success: false,
        message: 'You do not have that feed in your Bag.',
        producedItemId: null,
      );
    }
    final result = _animalsFeature.feedEnclosure(enclosureId, feedItemId);
    if (result.success) {
      _inventory.remove(feedItemId, 1);
      _playerFeature.useTool(PlayerActionType.feed);
      reportQuestProgress(ObjectiveType.feedAnimal, 'any');
      notifyHud();
    }
    return result;
  }

  /// Collects a ready product from [animalId] into inventory after verifying
  /// bag capacity so products are never lost when inventory is full.
  CollectResult collectAnimalProduct(String animalId) {
    final state = _animalsFeature.stateFor(animalId);
    final data = state != null ? _animalsFeature.dataFor(state.type) : null;
    if (state != null &&
        data != null &&
        data.produces &&
        state.productionState == AnimalProductionState.productReady) {
      final itemDef = _itemRegistry.itemById(data.produceItemId);
      if (!_inventory.canFitAll(data.produceItemId, 1, itemDef)) {
        return const CollectResult(
          success: false,
          itemId: '',
          quantity: 0,
          message: 'Your Bag is full! Store or sell items before collecting.',
        );
      }
    }
    final result = _animalsFeature.collectProduct(animalId);
    if (result.success) {
      _inventory.add(
        result.itemId,
        result.quantity,
        _itemRegistry.itemById(result.itemId),
      );
      _playerFeature.useTool(PlayerActionType.collect);
      reportQuestProgress(ObjectiveType.collectProduct, result.itemId);
      notifyHud();
    }
    return result;
  }

  /// Packs 1 Raw Wool into 1 Packaged Wool at the Wool Packing Table.
  ({bool success, String message}) packWool() {
    if (!_inventory.has('animal_product_wool', 1)) {
      return (
        success: false,
        message: 'Shear Raw Wool from a sheep before packing!',
      );
    }
    final def = _itemRegistry.itemById('packaged_wool');
    final rawWoolQty = _inventory.quantityOf('animal_product_wool');
    if (rawWoolQty > 1 && !_inventory.canFitAll('packaged_wool', 1, def)) {
      return (
        success: false,
        message: 'Your Bag is full! Make room before packing wool.',
      );
    }
    _inventory.remove('animal_product_wool', 1);
    _inventory.add('packaged_wool', 1, def);
    notifyHud();
    return (
      success: true,
      message: 'Packed Raw Wool into Packaged Wool (sell for 85c)!',
    );
  }

  /// Plants [saplingItemId] at [worldPosition] after validating orchard bounds
  /// and preventing overlapping trees.
  ({bool success, String message}) plantSaplingAt(
    Vector2 worldPosition,
    String saplingItemId,
  ) {
    if (!_orchardManager.isValidPlantingPosition(
      worldPosition,
      solidObstacles: _environmentManager.solidHitboxes,
    )) {
      return (
        success: false,
        message: 'Cannot plant here — plant inside an open South Orchard spot.',
      );
    }
    final slot = _orchardManager.nearestSlot(worldPosition, range: 36.0);
    if (slot == null) {
      return (
        success: false,
        message: 'Move closer to an empty South Orchard planting circle.',
      );
    }
    return plantOrchardSapling(slot, saplingItemId);
  }

  /// Plants [saplingItemId] in an empty [slot] in the South Orchard.
  ({bool success, String message}) plantOrchardSapling(
    OrchardTreeComponent slot,
    String saplingItemId,
  ) {
    if (slot.isPlanted) {
      return (success: false, message: 'This orchard spot already has a tree.');
    }
    if (!_orchardManager.isValidPlantingPosition(
      slot.position,
      ignoreSlotId: slot.slotId,
      solidObstacles: _environmentManager.solidHitboxes,
    )) {
      return (
        success: false,
        message: 'Cannot plant too close to another tree or obstacle.',
      );
    }
    final def = _orchardManager.registry.bySaplingId(saplingItemId);
    if (def == null) {
      return (success: false, message: 'Select a valid fruit sapling.');
    }
    if (!_inventory.has(saplingItemId, 1)) {
      return (success: false, message: 'You need a ${def.name} sapling.');
    }
    if (!slot.plant(
      def.type,
      gameDay: _clock.current.day,
      gameSeconds: _clock.current.secondsOfDay,
    )) {
      return (success: false, message: 'Could not plant sapling here.');
    }
    _inventory.remove(saplingItemId, 1);
    _playerFeature.useTool(PlayerActionType.plant);
    notifyHud();
    return (
      success: true,
      message: 'Planted ${def.name}! Water it to help it grow.',
    );
  }

  /// Waters a planted fruit tree [slot].
  ({bool success, String message}) waterOrchardTree(OrchardTreeComponent slot) {
    if (!slot.isPlanted) {
      return (success: false, message: 'Plant a fruit sapling first.');
    }
    if (slot.isRipe) {
      return (success: false, message: 'Fruit is ripe and ready to harvest!');
    }
    if (slot.isWatered) {
      return (success: false, message: 'This tree is already watered.');
    }
    slot.water();
    slot.syncGameTime(_clock.current.day, _clock.current.secondsOfDay);
    consumeEnergy(1);
    _playerFeature.useTool(PlayerActionType.water);
    notifyHud();
    return (
      success: true,
      message: 'Watered ${slot.treeDef?.name ?? 'fruit tree'}!',
    );
  }

  /// Harvests ripe fruit from [slot] into inventory after verifying capacity.
  ({bool success, String message}) harvestOrchardTree(
    OrchardTreeComponent slot,
  ) {
    if (!slot.isPlanted || !slot.isRipe || slot.treeDef == null) {
      return (
        success: false,
        message: 'No ripe fruit ready yet — water and wait for harvest!',
      );
    }
    final defPreview = slot.treeDef!;
    final itemDef = _itemRegistry.itemById(defPreview.fruitItemId);
    if (!_inventory.canFitAll(
      defPreview.fruitItemId,
      defPreview.harvestQuantity,
      itemDef,
    )) {
      return (
        success: false,
        message:
            'Your Bag is full! Make space before harvesting ${itemDef?.name ?? 'fruit'}.',
      );
    }
    final res = slot.harvest();
    if (res == null) {
      return (
        success: false,
        message: 'No ripe fruit ready yet — water and wait for harvest!',
      );
    }
    slot.syncGameTime(_clock.current.day, _clock.current.secondsOfDay);
    _inventory.add(res.itemId, res.quantity, itemDef);
    consumeEnergy(1);
    _playerFeature.useTool(PlayerActionType.harvest);
    reportQuestProgress(ObjectiveType.harvestCrop, res.itemId, res.quantity);
    notifyHud();
    return (
      success: true,
      message: 'Harvested ${res.quantity}x ${itemDef?.name ?? res.itemId}!',
    );
  }

  /// Finds the nearest enclosure gate within [range].
  EnclosureGateComponent? nearestGate(Vector2 worldPos, {double range = 40.0}) {
    EnclosureGateComponent? best;
    var bestDist = range;
    for (final gate in _animalsFeature.gates) {
      final c = gate.hitbox.center;
      final dist = worldPos.distanceTo(Vector2(c.dx, c.dy));
      if (dist <= bestDist) {
        bestDist = dist;
        best = gate;
      }
    }
    return best;
  }

  /// Finds the nearest enclosure feeding station within [range].
  FeedingStationComponent? nearestFeedingStation(
    Vector2 worldPos, {
    double range = 42.0,
  }) {
    FeedingStationComponent? best;
    var bestDist = range;
    for (final station in _animalsFeature.feedingStations) {
      final c = station.hitbox.center;
      final dist = worldPos.distanceTo(Vector2(c.dx, c.dy));
      if (dist <= bestDist) {
        bestDist = dist;
        best = station;
      }
    }
    return best;
  }

  /// Finds the nearest animal within [range].
  AnimalComponent? nearestAnimal(Vector2 worldPos, {double range = 46.0}) {
    AnimalComponent? best;
    var bestDist = range;
    for (final animal in _animalsFeature.components) {
      final dist = worldPos.distanceTo(animal.position);
      if (dist <= bestDist) {
        bestDist = dist;
        best = animal;
      }
    }
    return best;
  }

  /// Finds the nearest interactive station when inside a building.
  InteriorStation? nearestInteriorStation(Vector2 pos) {
    final interior = _activeInterior;
    if (interior == null) return null;
    final playerRect = ui.Rect.fromCenter(
      center: ui.Offset(pos.x, pos.y),
      width: 28,
      height: 28,
    );
    for (final station in interior.stations) {
      if (station.hitbox.inflate(6).overlaps(playerRect)) {
        return station;
      }
    }
    return null;
  }

  Vector2 _facingUnitVector() {
    return switch (_playerFeature.playerComponent.direction) {
      PlayerDirection.up => Vector2(0, -1),
      PlayerDirection.down => Vector2(0, 1),
      PlayerDirection.left => Vector2(-1, 0),
      PlayerDirection.right => Vector2(1, 0),
    };
  }

  double _targetScore(
    Vector2 playerPos,
    Vector2 facing,
    Vector2 targetPos, {
    double penalty = 0.0,
  }) {
    final diff = targetPos - playerPos;
    final dist = diff.length;
    final dot = dist > 4.0 ? diff.normalized().dot(facing) : 1.0;
    return dist - (dot * 24.0) + penalty;
  }

  /// Returns all valid nearby targets ranked by player facing direction & proximity.
  List<InteractionPrompt> nearbyInteractionPrompts() {
    final pos = _playerFeature.movementController.position;

    if (isInsideBuilding) {
      final station = nearestInteriorStation(pos);
      if (station != null) {
        return <InteractionPrompt>[
          InteractionPrompt(
            label: station.label,
            kind: InteractionKind.interiorStation,
            targetId: station.id,
          ),
        ];
      }
      return const <InteractionPrompt>[];
    }

    final facing = _facingUnitVector();
    final candidates = <({double score, InteractionPrompt prompt})>[];
    final playerRect = ui.Rect.fromCenter(
      center: ui.Offset(pos.x, pos.y),
      width: 26,
      height: 26,
    );

    final door = _buildingInteriors.doorNear(playerRect);
    if (door != null) {
      candidates.add((
        score: -18.0,
        prompt: InteractionPrompt(
          label:
              'Enter ${_buildingInteriors.titleFor(door, playerName: playerName)}',
          kind: InteractionKind.buildingDoor,
          targetId: door.buildingId,
        ),
      ));
    }

    final npc = _npcFeature.nearestNPC(
      pos,
      _playerFeature.config.interactionRange,
    );
    if (npc != null) {
      final npcComp = _npcFeature.componentFor(npc.id);
      final npcPos = npcComp?.position ?? pos;
      final diff = npcPos - pos;
      final dot = diff.length > 4.0 ? diff.normalized().dot(facing) : 1.0;
      final npcPenalty = dot < 0.25 ? 24.0 : 4.0;
      candidates.add((
        score: _targetScore(pos, facing, npcPos, penalty: npcPenalty),
        prompt: InteractionPrompt(
          label: 'Talk to ${npc.name}',
          kind: InteractionKind.npc,
          targetId: npc.id,
        ),
      ));
    }

    final animal = nearestAnimal(pos);
    final station = nearestFeedingStation(pos);
    if (animal != null) {
      final ready =
          animal.state.productionState == AnimalProductionState.productReady;
      final hungry = animal.state.careState == AnimalCareState.hungry;
      final promptLabel = ready
          ? (animal.type == AnimalType.sheep
                ? 'Shear ${animal.animalData.name}'
                : 'Collect from ${animal.animalData.name}')
          : (hungry
                ? 'Feed ${animal.animalData.name} (Hungry)'
                : 'Care: ${animal.animalData.name}');
      candidates.add((
        score: _targetScore(pos, facing, animal.position),
        prompt: InteractionPrompt(
          label: promptLabel,
          kind: InteractionKind.animal,
          targetId: animal.id,
        ),
      ));
    }

    if (station != null) {
      final enc = _animalsFeature.enclosures.byId(station.enclosureId);
      final stPos = Vector2(station.hitbox.center.dx, station.hitbox.center.dy);
      candidates.add((
        score: _targetScore(pos, facing, stPos),
        prompt: InteractionPrompt(
          label: station.hasFood
              ? '${enc?.name ?? 'Trough'} (Fed: ${station.foodCharges})'
              : 'Fill ${enc?.name ?? 'Feeding Trough'}',
          kind: InteractionKind.feedingStation,
          targetId: station.enclosureId,
        ),
      ));
    }

    final gate = nearestGate(pos);
    if (gate != null) {
      final gatePos = Vector2(gate.hitbox.center.dx, gate.hitbox.center.dy);
      candidates.add((
        score: _targetScore(pos, facing, gatePos),
        prompt: InteractionPrompt(
          label: gate.isOpen ? 'Close Gate' : 'Open Gate',
          kind: InteractionKind.gate,
          targetId: gate.enclosure.id,
        ),
      ));
    }

    final chestObj = _environmentManager.objectNear(pos, 38.0);
    if (chestObj != null && chestObj.id == 'farm_storage_chest') {
      final objPos = Vector2(
        chestObj.hitbox.center.dx,
        chestObj.hitbox.center.dy,
      );
      candidates.add((
        score: _targetScore(pos, facing, objPos),
        prompt: const InteractionPrompt(
          label: 'Open Farm Storage',
          kind: InteractionKind.storageChest,
          targetId: 'farm_storage_chest',
        ),
      ));
    }
    if (chestObj != null && chestObj.id == 'wool_packing_station') {
      final woolQty = _inventory.quantityOf('animal_product_wool');
      final hasWool = woolQty > 0;
      final objPos = Vector2(
        chestObj.hitbox.center.dx,
        chestObj.hitbox.center.dy,
      );
      candidates.add((
        score: _targetScore(pos, facing, objPos),
        prompt: InteractionPrompt(
          label: hasWool ? 'Pack Raw Wool ($woolQty)' : 'Wool Packing Table',
          kind: InteractionKind.woolPacking,
          targetId: 'wool_packing_station',
          enabled: hasWool,
          disabledReason: hasWool ? null : 'Shear Raw Wool from a sheep first.',
        ),
      ));
    }

    final orchardSlot = _orchardManager.nearestSlot(pos);
    if (orchardSlot != null) {
      late final InteractionPrompt orchardPrompt;
      if (!orchardSlot.isPlanted) {
        final hasSapling = _orchardManager.registry.all.any(
          (d) => _inventory.has(d.saplingItemId, 1),
        );
        orchardPrompt = InteractionPrompt(
          label: 'Plant Fruit Sapling',
          kind: InteractionKind.orchardTree,
          targetId: orchardSlot.slotId,
          enabled: hasSapling,
          disabledReason: hasSapling
              ? null
              : 'Buy saplings at the Supermarket.',
        );
      } else if (orchardSlot.isRipe) {
        final fruitName =
            _itemRegistry
                .itemById(orchardSlot.treeDef?.fruitItemId ?? '')
                ?.name ??
            'Fruit';
        orchardPrompt = InteractionPrompt(
          label: 'Harvest $fruitName',
          kind: InteractionKind.orchardTree,
          targetId: orchardSlot.slotId,
        );
      } else {
        orchardPrompt = InteractionPrompt(
          label: 'Water ${orchardSlot.treeDef?.name ?? 'Tree'}',
          kind: InteractionKind.orchardTree,
          targetId: orchardSlot.slotId,
          enabled: !orchardSlot.isWatered,
          disabledReason: orchardSlot.isWatered
              ? '${orchardSlot.stageLabel} — watered!'
              : '${orchardSlot.stageLabel} — tap to water',
        );
      }
      candidates.add((
        score: _targetScore(pos, facing, orchardSlot.position),
        prompt: orchardPrompt,
      ));
    }

    final marketObj = _environmentManager.objectOverlapping(
      playerRect,
      id: 'market_stall',
    );
    if (marketObj != null) {
      final objPos = Vector2(
        marketObj.hitbox.center.dx,
        marketObj.hitbox.center.dy,
      );
      candidates.add((
        score: _targetScore(pos, facing, objPos),
        prompt: const InteractionPrompt(
          label: 'Sell at Market Stall',
          kind: InteractionKind.marketStall,
          targetId: 'market_stall',
        ),
      ));
    }

    final gardenObj = _environmentManager.objectOverlapping(
      playerRect,
      id: 'community_garden',
    );
    if (gardenObj != null) {
      final watered = _environmentManager.communityGarden?.isWatered ?? false;
      final objPos = Vector2(
        gardenObj.hitbox.center.dx,
        gardenObj.hitbox.center.dy,
      );
      candidates.add((
        score: _targetScore(pos, facing, objPos),
        prompt: InteractionPrompt(
          label: watered
              ? 'Community Garden (Blooming)'
              : 'Water Community Garden',
          kind: InteractionKind.communityGarden,
          targetId: 'community_garden',
          enabled: !watered,
          disabledReason: watered ? 'Already watered cleanly today!' : null,
        ),
      ));
    }

    final benchObj = _environmentManager.objectOverlapping(
      playerRect,
      id: 'park_bench',
    );
    if (benchObj != null) {
      final objPos = Vector2(
        benchObj.hitbox.center.dx,
        benchObj.hitbox.center.dy,
      );
      candidates.add((
        score: _targetScore(pos, facing, objPos),
        prompt: const InteractionPrompt(
          label: 'Rest on Park Bench',
          kind: InteractionKind.parkBench,
          targetId: 'park_bench',
        ),
      ));
    }

    final parkObj = _environmentManager.objectOverlapping(
      playerRect,
      id: 'neighborhood_playground',
    );
    if (parkObj != null) {
      final objPos = Vector2(
        parkObj.hitbox.center.dx,
        parkObj.hitbox.center.dy,
      );
      candidates.add((
        score: _targetScore(pos, facing, objPos),
        prompt: const InteractionPrompt(
          label: 'Inspect Safe Playground',
          kind: InteractionKind.playground,
          targetId: 'neighborhood_playground',
        ),
      ));
    }

    if (EnvironmentManager.pondRect.inflate(18).overlaps(playerRect)) {
      final pondCenter = EnvironmentManager.pondRect.center;
      candidates.add((
        score: _targetScore(pos, facing, Vector2(pondCenter.dx, pondCenter.dy)),
        prompt: const InteractionPrompt(
          label: 'Fish at Pond',
          kind: InteractionKind.pond,
        ),
      ));
    }

    if (farmingSystem.isNearPlot(pos)) {
      final plot = farmingSystem.nearestPlot(pos);
      final tool = farmingSystem.selectedTool.type;
      var enabled = true;
      String? disabledReason;
      String toolLabel;
      switch (tool) {
        case ToolType.hoe:
          toolLabel = 'Till Soil';
          if (plot != null && (plot.isTilled || plot.isPlanted)) {
            enabled = false;
            disabledReason = 'Already tilled. Select Seeds!';
          }
        case ToolType.seeds:
          toolLabel = 'Plant Seeds';
          final seedId = farmingSystem.selectedTool.seedItemId;
          if (plot != null && !plot.isTilled) {
            enabled = false;
            disabledReason = 'Till soil with Hoe first.';
          } else if (plot != null && plot.isPlanted) {
            enabled = false;
            disabledReason = 'Plot already planted.';
          } else if (seedId == null || !_inventory.has(seedId, 1)) {
            enabled = false;
            disabledReason = 'No selected seeds in Bag.';
          }
        case ToolType.wateringCan:
          toolLabel = 'Water Crop';
          if (plot != null && !plot.isPlanted) {
            enabled = false;
            disabledReason = 'Plant seeds first.';
          } else if (plot != null && plot.isWatered) {
            enabled = false;
            disabledReason = 'Crop already watered!';
          }
        case ToolType.harvest:
        case ToolType.none:
          toolLabel = 'Harvest Crop';
          if (plot != null && !plot.isReady) {
            enabled = false;
            disabledReason = 'Crop is still growing.';
          }
      }
      final plotPos = plot != null
          ? Vector2(plot.hitbox.center.dx, plot.hitbox.center.dy)
          : pos;
      candidates.add((
        score: _targetScore(pos, facing, plotPos),
        prompt: InteractionPrompt(
          label: toolLabel,
          kind: InteractionKind.farmPlot,
          targetId: plot?.plotId,
          enabled: enabled,
          disabledReason: disabledReason,
        ),
      ));
    }

    candidates.sort((a, b) => a.score.compareTo(b.score));
    return candidates.map((c) => c.prompt).toList(growable: false);
  }

  /// Returns the selected or highest-priority contextual interaction prompt.
  InteractionPrompt? currentInteractionPrompt() {
    final nearby = nearbyInteractionPrompts();
    if (nearby.isEmpty) {
      _selectedInteractionKey = null;
      return null;
    }
    if (_selectedInteractionKey != null) {
      for (final prompt in nearby) {
        if (prompt.key == _selectedInteractionKey) {
          return prompt;
        }
      }
      _selectedInteractionKey = null;
    }
    return nearby.first;
  }

  /// Returns one concise active objective with optional world coordinates for
  /// directional guidance.
  ActiveObjectiveHint? currentObjectiveHint() {
    QuestState? targetState;
    for (final storyId in _storyQuestOrder) {
      final st = questFeature.stateFor(storyId);
      if (st.status == QuestStatus.active) {
        targetState = st;
        break;
      }
    }
    if (targetState == null) {
      final active = questFeature.questsByStatus(QuestStatus.active);
      if (active.isNotEmpty) {
        targetState = active.first;
      }
    }
    if (targetState == null) return null;

    final data = questFeature.dataFor(targetState.questId);
    if (data == null || data.objectives.isEmpty) return null;

    var objIndex = 0;
    for (int i = 0; i < data.objectives.length; i++) {
      final done = targetState.objectivesProgress['$i'] ?? 0;
      if (done < data.objectives[i].targetQuantity) {
        objIndex = i;
        break;
      }
    }
    final obj = data.objectives[objIndex];
    final progress = targetState.objectivesProgress['$objIndex'] ?? 0;

    if (targetState.status == QuestStatus.available) {
      final giver = data.questGiverId != null
          ? _npcFeature.componentFor(data.questGiverId!)
          : null;
      final tPos = giver?.position;
      return ActiveObjectiveHint(
        label: 'Quest: ${data.title}',
        instruction: data.description,
        rewardText: _formatRewardText(data.reward),
        targetPosition: tPos,
        isOffScreen: _isTargetOffScreen(tPos),
      );
    }

    Vector2? targetPos;
    String instruction;
    switch (obj.type) {
      case ObjectiveType.harvestCrop:
        targetPos = Vector2(180, 560);
        instruction = 'Use Harvest tool on a ripe farm crop.';
      case ObjectiveType.waterCrop:
        targetPos = Vector2(180, 560);
        instruction = 'Select Water & tap Interact on planted crops.';
      case ObjectiveType.catchFish:
        targetPos = Vector2(540, 448);
        instruction = 'Stand by the Pond & tap Interact to fish.';
      case ObjectiveType.talkToNpc:
        targetPos = _npcFeature.componentFor(obj.targetId)?.position;
        final npcName = _npcFeature.npcData(obj.targetId)?.name ?? 'neighbor';
        instruction = 'Follow arrow to $npcName & say hello.';
      case ObjectiveType.giveGift:
        targetPos = _npcFeature.componentFor(obj.targetId)?.position;
        final npcName = _npcFeature.npcData(obj.targetId)?.name ?? 'neighbor';
        instruction = 'Bring a gift to $npcName.';
      case ObjectiveType.feedAnimal:
        targetPos = Vector2(436, 466);
        instruction = 'Open enclosure gate, approach animal & place feed.';
      case ObjectiveType.collectProduct:
        targetPos = Vector2(436, 466);
        instruction = 'Collect ready eggs, milk, or wool from animals.';
      case ObjectiveType.sellItem:
        targetPos = Vector2(1181, 224);
        instruction = 'Follow arrow east to the Market Stall & sell.';
      case ObjectiveType.buyItem:
        targetPos = Vector2(1030, 224);
        instruction = 'Visit the Supermarket east of town & shop.';
      case ObjectiveType.enterBuilding:
        targetPos = _buildingInteriors
            .byId(obj.targetId)
            ?.exteriorReturnPosition;
        final bTitle =
            _buildingInteriors.byId(obj.targetId)?.title ?? 'building';
        instruction = 'Walk to $bTitle door & tap Enter.';
      case ObjectiveType.hireWorker:
        targetPos = Vector2(1020, 412);
        instruction = 'Enter the Hiring Office & hire a helper.';
      case ObjectiveType.sleepDay:
        targetPos = Vector2(255, 268);
        instruction = 'Rest in your Farmhouse bed.';
      case ObjectiveType.craftItem:
        targetPos = null;
        instruction = 'Open Craft from the menu to craft items.';
      case ObjectiveType.cookItem:
        targetPos = null;
        instruction = 'Use your Kitchen Stove or Cook menu.';
      case ObjectiveType.eatFood:
        targetPos = null;
        instruction = 'Open Bag & eat food to restore energy.';
      case ObjectiveType.earnCoins:
        targetPos = Vector2(1181, 224);
        instruction = 'Sell farm goods at the Market Stall.';
    }

    return ActiveObjectiveHint(
      label: '${data.title} ($progress/${obj.targetQuantity})',
      instruction: instruction,
      rewardText: _formatRewardText(data.reward),
      targetPosition: targetPos,
      isOffScreen: _isTargetOffScreen(targetPos),
    );
  }

  bool _isTargetOffScreen(Vector2? targetPos) {
    if (targetPos == null || isInsideBuilding) return false;
    final view = _cameraController.visibleWorldRect(
      _playerFeature.movementController.position,
    );
    return !view.inflate(-10).contains(ui.Offset(targetPos.x, targetPos.y));
  }

  String _formatRewardText(QuestReward reward) {
    final parts = <String>[];
    if (reward.coins > 0) parts.add('${reward.coins}c');
    if (reward.items.isNotEmpty) parts.add('+${reward.items.length} supplies');
    return parts.isEmpty ? '' : 'Reward: ${parts.join(' ')}';
  }

  void _giveStartingItems() {
    _inventory.clear();
    _inventory.add('tool_hoe', 1);
    _inventory.add('tool_watering_can', 1);
    _inventory.add('seed_turnip', 5);
    _inventory.add('seed_carrot', 5);
    _inventory.add('seed_tomato', 3);
    _inventory.add('seed_potato', 3);
    _inventory.add('seed_strawberry', 2);
    _inventory.add('material_wood', 20);
    _inventory.add('material_stone', 10);
    _inventory.add('material_fiber', 15);
    _inventory.add('feed_poultry', 3);
    _inventory.add('feed_hay', 2);
    _inventory.add('feed_cattle', 2);
    _inventory.add('sapling_apple', 1);
  }

  void _applyServiceAppearance() {
    try {
      final customization = ServiceLocator.instance
          .singleton<CharacterCustomizationFeature>();
      setPlayerAppearance(customization.appearance);
    } catch (_) {
      // ServiceLocator may not be populated in isolated unit tests.
    }
  }

  /// Updates the live player character appearance and farmhouse signboard.
  void setPlayerAppearance(CharacterAppearance? appearance) {
    _playerFeature.setAppearance(appearance);
    _environmentManager.setFarmhouseOwnerName(playerName);
  }

  /// Applies saved state from [save] into all live world systems.
  void applyPlayerSave(PlayerSave save) {
    initialize();
    if (isInsideBuilding) {
      exitBuilding();
    }

    _economy.setCoins(
      save.coins > 0 || save.lastSavedAt != null ? save.coins : 100,
    );
    _experience = save.experience;
    _energy = save.energy.clamp(0, 100);
    _hunger = save.hunger.clamp(0, 100);
    _hygiene = save.hygiene.clamp(0, 100);
    _bankCoins = save.bankCoins;
    _farmStage = save.farmStage;
    _unlockedPlotTier = save.unlockedPlotTier;
    _hoeTier = save.hoeTier;
    _wateringTier = save.wateringTier;
    _tutorialCompleted = save.tutorialCompleted;
    _seedRecoveryClaimed = save.seedRecoveryClaimed;
    _farmPlotGrid.setUnlockedTier(_unlockedPlotTier);
    farmingSystem.hoeTier = _hoeTier;
    farmingSystem.wateringTier = _wateringTier;
    _farmStorage.fromJson(save.farmStorage);
    _clock = GameClock(
      time: GameTime(
        day: save.gameTimeDay > 0 ? save.gameTimeDay : 1,
        secondsOfDay: save.gameTimeSeconds,
      ),
    );

    if (save.inventory.isNotEmpty) {
      _inventory.fromJson(save.inventory);
    }
    if (save.farmPlots.isNotEmpty) {
      _farmPlotGrid.fromJson(save.farmPlots);
    }
    if (save.orchardTrees.isNotEmpty) {
      _orchardManager.fromJson(save.orchardTrees);
    }
    if (save.npcFriendships.isNotEmpty) {
      _npcFeature.friendshipsFromJson(save.npcFriendships);
    }
    if (save.animalStates.isNotEmpty) {
      _animalsFeature.animalStatesFromJson(save.animalStates);
      _animalsFeature.ensureMissingSpeciesPopulated();
      for (final comp in _animalsFeature.components) {
        if (comp.parent == null) {
          add(comp);
        }
      }
    }
    if (save.feedingStationCharges.isNotEmpty) {
      _animalsFeature.feedingStationChargesFromJson(save.feedingStationCharges);
    }
    if (save.questStates.isNotEmpty) {
      questFeature.questStatesFromJson(save.questStates);
      initializeQuests();
    }
    if (save.recipeStates.isNotEmpty) {
      craftingFeature.recipeStatesFromJson(save.recipeStates);
    }
    if (save.cookingRecipeStates.isNotEmpty) {
      cookingFeature.recipeStatesFromJson(save.cookingRecipeStates);
    }
    if (save.fishingProgress.isNotEmpty) {
      fishingFeature.fishingProgressFromJson(save.fishingProgress);
    }
    if (save.weatherState.isNotEmpty) {
      _weatherFeature.fromJson(save.weatherState);
    }
    if (save.seasonState.isNotEmpty) {
      _seasonFeature.fromJson(save.seasonState);
    }
    if (save.workers.isNotEmpty) {
      _workersFeature.fromJson(save.workers);
      for (final comp in _workersFeature.components) {
        if (comp.parent == null) {
          add(comp);
        }
      }
    }
    _refreshExteriorSolids();

    final px = (save.playerPosition['x'] as num?)?.toDouble();
    final py = (save.playerPosition['y'] as num?)?.toDouble();
    if (px != null && py != null) {
      final safeX = px.clamp(20.0, exteriorWidth - 20.0).toDouble();
      final safeY = py.clamp(20.0, exteriorHeight - 20.0).toDouble();
      _playerFeature.movementController.position.setValues(safeX, safeY);
      _playerFeature.syncPosition();
    }

    if (save.characterAppearance != null) {
      setPlayerAppearance(save.characterAppearance);
    } else {
      _applyServiceAppearance();
    }

    _cameraController.snapToTarget();
    notifyHud();
  }

  /// Exports current live world state into a [PlayerSave] snapshot.
  PlayerSave toPlayerSave({String playerId = 'local_player'}) {
    final pos = isInsideBuilding && _exteriorReturnPosition != null
        ? _exteriorReturnPosition!
        : _playerFeature.movementController.position;
    for (final slot in _orchardManager.slots) {
      if (slot.isPlanted) {
        slot.syncGameTime(_clock.current.day, _clock.current.secondsOfDay);
      }
    }
    return PlayerSave(
      playerId: playerId,
      lastSavedAt: DateTime.now(),
      coins: _economy.coins,
      experience: _experience,
      energy: _energy,
      hunger: _hunger,
      hygiene: _hygiene,
      gameTimeDay: _clock.current.day,
      gameTimeSeconds: _clock.current.secondsOfDay,
      inventory: _inventory.toJson(),
      farmStorage: _farmStorage.toJson(),
      bankCoins: _bankCoins,
      farmStage: _farmStage,
      unlockedPlotTier: _unlockedPlotTier,
      hoeTier: _hoeTier,
      wateringTier: _wateringTier,
      tutorialCompleted: _tutorialCompleted,
      seedRecoveryClaimed: _seedRecoveryClaimed,
      workers: _workersFeature.toJson(),
      farmPlots: _farmPlotGrid.toJson(),
      orchardTrees: _orchardManager.toJson(),
      npcFriendships: _npcFeature.friendshipsToJson(),
      animalStates: _animalsFeature.animalStatesToJson(),
      feedingStationCharges: _animalsFeature.feedingStationChargesToJson(),
      questStates: questFeature.questStatesToJson(),
      recipeStates: craftingFeature.recipeStatesToJson(),
      cookingRecipeStates: cookingFeature.recipeStatesToJson(),
      fishingProgress: fishingFeature.fishingProgressToJson(),
      weatherState: _weatherFeature.toJson(),
      seasonState: _seasonFeature.toJson(),
      playerPosition: <String, dynamic>{'x': pos.x, 'y': pos.y},
      characterAppearance: _playerFeature.characterAppearance,
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isPaused) {
      return;
    }

    if (_activeInput.isMoving) {
      _playerFeature.applyInput(_activeInput, dt);
    } else {
      _playerFeature.movementController.velocity.setZero();
      _playerFeature.playerComponent.updateFromInput(const MovementInput());
    }

    _environmentManager.updateAnimation(dt);
    _cameraController.update(dt);

    _clockAccumulator += dt * _inGameSecondsPerRealSecond;
    var wholeGameSeconds = 0;
    if (_clockAccumulator >= 1.0) {
      wholeGameSeconds = _clockAccumulator.floor();
      _clockAccumulator -= wholeGameSeconds;
      final prevDay = _clock.current.day;
      _clock.advance(Duration(seconds: wholeGameSeconds));
      if (_clock.current.day > prevDay) {
        _environmentManager.communityGarden?.resetDaily();
        _lastBenchRestDay = 0;
        _workersFeature.processDailySalaries(_economy);
      }
      _hungerSecondAccumulator += wholeGameSeconds;
      if (_hungerSecondAccumulator >= 1200) {
        _hungerSecondAccumulator -= 1200;
        _hunger = (_hunger - 1).clamp(10, 100);
      }
      _npcFeature.updateSchedules(_clock.current.secondsOfDay);
      _npcFeature.updateSocialInteractions();
      if (_npcFeature.isGardenerWateringCommunityGarden) {
        _environmentManager.communityGarden?.markWatered();
      }
    }

    farmingSystem.advanceGrowth(
      dt,
      seasonMultiplier: _seasonFeature.cropGrowthMultiplier,
      autoWater: _weatherFeature.watersCrops,
    );
    _orchardManager.advanceAllGrowth(
      dt,
      seasonMultiplier: _seasonFeature.cropGrowthMultiplier,
      autoWater: _weatherFeature.watersCrops,
      season: _seasonFeature.currentSeason,
    );
    if (wholeGameSeconds > 0) {
      for (final slot in _orchardManager.slots) {
        if (slot.isPlanted) {
          slot.syncGameTime(_clock.current.day, _clock.current.secondsOfDay);
        }
      }
    }

    if (wholeGameSeconds > 0) {
      _animalsFeature.updateCare(wholeGameSeconds.toDouble());
    }
    _animalsFeature.updateWandering(dt);
    _workersFeature.updateWorkers(
      dt,
      farmPlotGrid: _farmPlotGrid,
      cropRegistry: _cropRegistry,
      animalsFeature: _animalsFeature,
      storage: _farmStorage,
      inventory: _inventory,
    );

    final playerPos = _playerFeature.movementController.position;
    if (!isInsideBuilding) {
      _animalsFeature.updatePlayerProximity(playerPos);
      for (final pet in _animalsFeature.pets) {
        if (pet.isFollowingPlayer) {
          pet.setFollowTarget(playerPos);
        }
      }
    }

    _weatherFeature.advance(dt);
    _seasonFeature.advance(dt);
    fishingFeature.update(dt);

    _hudSyncAccumulator += dt;
    if (_hudSyncAccumulator >= 0.25) {
      _hudSyncAccumulator = 0.0;
      notifyHud();
    }
  }
}
