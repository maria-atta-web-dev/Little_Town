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
  int _experience = 0;
  int _bankCoins = 0;
  int _farmStage = 1;
  int _unlockedPlotTier = 1;
  int _hoeTier = 1;
  int _wateringTier = 1;
  bool _tutorialCompleted = false;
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
      walkSpeed: 66.0,
      runSpeed: 110.0,
      pixelSize: 4.0,
      interactionRange: 52.0,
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
  int get experience => _experience;
  int get bankCoins => _bankCoins;
  int get farmStage => _farmStage;
  int get unlockedPlotTier => _unlockedPlotTier;
  int get hoeTier => _hoeTier;
  int get wateringTier => _wateringTier;
  bool get tutorialCompleted => _tutorialCompleted;
  set tutorialCompleted(bool value) {
    _tutorialCompleted = value;
    notifyHud();
  }

  bool isPaused = false;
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

  /// Sets the active virtual joystick movement input applied continuously.
  void setMovementInput(MovementInput input) {
    _activeInput = input;
    _playerFeature.playerComponent.updateFromInput(input);
  }

  /// Consumes [amount] energy, clamping to 0..100.
  bool consumeEnergy(int amount) {
    if (_energy < amount) {
      return false;
    }
    _energy = (_energy - amount).clamp(0, 100);
    notifyHud();
    return true;
  }

  /// Restores [amount] energy, clamping to 0..100.
  void restoreEnergy(int amount) {
    _energy = (_energy + amount).clamp(0, 100);
    notifyHud();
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
    final name = _itemRegistry.itemById(itemId)?.name ?? itemId;
    return (
      success: true,
      message: 'Ate $name (+$gain Energy)!',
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
    notifyHud();
    return (success: true, message: 'Withdrew $amount coins from Bank.');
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

  /// Sleeps until next morning, restoring energy to 100% and paying daily salaries.
  List<String> sleepUntilMorning() {
    _energy = 100;
    final nextDay = _clock.current.day + 1;
    _clock = GameClock(
      time: GameTime(day: nextDay, secondsOfDay: 6 * 3600),
    );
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

  /// Ensures all registered quests exist in [questFeature] and unlocks starters.
  void initializeQuests() {
    for (final quest in questFeature.registry.allQuests) {
      questFeature.stateFor(quest.id);
    }
    final story1 = questFeature.stateFor('story_day_1');
    if (story1.status == QuestStatus.locked ||
        story1.status == QuestStatus.available) {
      questFeature.makeAvailable('story_day_1');
      questFeature.accept('story_day_1');
    }
    for (final starterId in const [
      'quest_first_harvest',
      'quest_gift_for_mara',
      'quest_fish_for_leo',
      'quest_craft_fence',
    ]) {
      questFeature.makeAvailable(starterId);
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
    final rawSpot = comp.position + Vector2(18, 6);
    final dropSpot = enc != null
        ? enc.clampToWalkable(rawSpot, padding: 6.0)
        : rawSpot;
    final feedPile = PlacedFeedComponent(
      worldPosition: dropSpot,
      feedItemId: feedItemId,
    );
    final result = _animalsFeature.feedAnimal(
      animalId,
      feedItemId,
      walkToFoodSpot: dropSpot,
      onArrivedAtFood: () {
        if (feedPile.isMounted) {
          feedPile.removeFromParent();
        }
      },
    );
    if (result.success) {
      _inventory.remove(feedItemId, 1);
      add(feedPile);
      reportQuestProgress(ObjectiveType.feedAnimal, 'any');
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
    _inventory.remove('animal_product_wool', 1);
    final def = _itemRegistry.itemById('packaged_wool');
    _inventory.add('packaged_wool', 1, def);
    notifyHud();
    return (
      success: true,
      message: 'Packed Raw Wool into Packaged Wool (sell for 85c)!',
    );
  }

  /// Plants [saplingItemId] in an empty [slot] in the South Orchard.
  ({bool success, String message}) plantOrchardSapling(
    OrchardTreeComponent slot,
    String saplingItemId,
  ) {
    if (slot.isPlanted) {
      return (success: false, message: 'This orchard spot already has a tree.');
    }
    final def = _orchardManager.registry.bySaplingId(saplingItemId);
    if (def == null) {
      return (success: false, message: 'Select a valid fruit sapling.');
    }
    if (!_inventory.has(saplingItemId, 1)) {
      return (success: false, message: 'You need a ${def.name} sapling.');
    }
    if (!slot.plant(def.type)) {
      return (success: false, message: 'Could not plant sapling here.');
    }
    _inventory.remove(saplingItemId, 1);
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
    consumeEnergy(1);
    notifyHud();
    return (
      success: true,
      message: 'Watered ${slot.treeDef?.name ?? 'fruit tree'}!',
    );
  }

  /// Harvests ripe fruit from [slot] into inventory.
  ({bool success, String message}) harvestOrchardTree(
    OrchardTreeComponent slot,
  ) {
    final res = slot.harvest();
    if (res == null) {
      return (
        success: false,
        message: 'No ripe fruit ready yet — water and wait for harvest!',
      );
    }
    final def = _itemRegistry.itemById(res.itemId);
    _inventory.add(res.itemId, res.quantity, def);
    consumeEnergy(1);
    notifyHud();
    return (
      success: true,
      message: 'Harvested ${res.quantity}x ${def?.name ?? res.itemId}!',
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

  /// Returns the current contextual prompt for the player's location.
  InteractionPrompt? currentInteractionPrompt() {
    final pos = _playerFeature.movementController.position;

    if (isInsideBuilding) {
      final station = nearestInteriorStation(pos);
      if (station != null) {
        return InteractionPrompt(
          label: station.label,
          kind: InteractionKind.interiorStation,
          targetId: station.id,
        );
      }
      return null;
    }

    final npc = _npcFeature.nearestNPC(
      pos,
      _playerFeature.config.interactionRange,
    );
    if (npc != null) {
      return InteractionPrompt(
        label: 'Talk to ${npc.name}',
        kind: InteractionKind.npc,
        targetId: npc.id,
      );
    }

    final animal = nearestAnimal(pos);
    if (animal != null) {
      final ready =
          animal.state.productionState == AnimalProductionState.productReady;
      return InteractionPrompt(
        label: ready
            ? 'Collect from ${animal.animalData.name}'
            : 'Interact: ${animal.animalData.name}',
        kind: InteractionKind.animal,
        targetId: animal.id,
      );
    }

    final station = nearestFeedingStation(pos);
    if (station != null) {
      final enc = _animalsFeature.enclosures.byId(station.enclosureId);
      return InteractionPrompt(
        label: station.hasFood
            ? '${enc?.name ?? 'Trough'} (Fed)'
            : 'Fill ${enc?.name ?? 'Feeding Trough'}',
        kind: InteractionKind.feedingStation,
        targetId: station.enclosureId,
      );
    }

    final gate = nearestGate(pos);
    if (gate != null) {
      return InteractionPrompt(
        label: gate.isOpen ? 'Close Gate' : 'Open Gate',
        kind: InteractionKind.gate,
        targetId: gate.enclosure.id,
      );
    }

    final playerRect = ui.Rect.fromCenter(
      center: ui.Offset(pos.x, pos.y),
      width: 26,
      height: 26,
    );
    final chestObj = _environmentManager.objectNear(pos, 38.0);
    if (chestObj != null && chestObj.id == 'farm_storage_chest') {
      return const InteractionPrompt(
        label: 'Open Farm Storage',
        kind: InteractionKind.storageChest,
        targetId: 'farm_storage_chest',
      );
    }
    if (chestObj != null && chestObj.id == 'wool_packing_station') {
      final hasWool = _inventory.has('animal_product_wool', 1);
      return InteractionPrompt(
        label: hasWool ? 'Pack Raw Wool' : 'Wool Packing Table',
        kind: InteractionKind.woolPacking,
        targetId: 'wool_packing_station',
        enabled: hasWool,
        disabledReason: hasWool ? null : 'Shear Raw Wool from a sheep first.',
      );
    }
    final orchardSlot = _orchardManager.nearestSlot(pos);
    if (orchardSlot != null) {
      if (!orchardSlot.isPlanted) {
        final hasSapling = _orchardManager.registry.all.any(
          (d) => _inventory.has(d.saplingItemId, 1),
        );
        return InteractionPrompt(
          label: 'Plant Fruit Sapling',
          kind: InteractionKind.orchardTree,
          targetId: orchardSlot.slotId,
          enabled: hasSapling,
          disabledReason: hasSapling
              ? null
              : 'Buy saplings at the Supermarket.',
        );
      }
      if (orchardSlot.isRipe) {
        return InteractionPrompt(
          label: 'Harvest ${orchardSlot.treeDef?.name ?? 'Fruit'}',
          kind: InteractionKind.orchardTree,
          targetId: orchardSlot.slotId,
        );
      }
      return InteractionPrompt(
        label: 'Water ${orchardSlot.treeDef?.name ?? 'Tree'}',
        kind: InteractionKind.orchardTree,
        targetId: orchardSlot.slotId,
        enabled: !orchardSlot.isWatered,
        disabledReason: orchardSlot.isWatered
            ? 'Already watered! Growing...'
            : null,
      );
    }
    final marketObj = _environmentManager.objectOverlapping(
      playerRect,
      id: 'market_stall',
    );
    if (marketObj != null) {
      return const InteractionPrompt(
        label: 'Sell at Market Stall',
        kind: InteractionKind.marketStall,
        targetId: 'market_stall',
      );
    }
    final door = _buildingInteriors.doorNear(playerRect);
    if (door != null) {
      return InteractionPrompt(
        label:
            'Enter ${_buildingInteriors.titleFor(door, playerName: playerName)}',
        kind: InteractionKind.buildingDoor,
        targetId: door.buildingId,
      );
    }

    if (EnvironmentManager.pondRect.inflate(18).overlaps(playerRect)) {
      return const InteractionPrompt(
        label: 'Fish at Pond',
        kind: InteractionKind.pond,
      );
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
      return InteractionPrompt(
        label: toolLabel,
        kind: InteractionKind.farmPlot,
        enabled: enabled,
        disabledReason: disabledReason,
      );
    }

    return null;
  }

  /// Returns one concise active objective with optional world coordinates for
  /// directional guidance.
  ActiveObjectiveHint? currentObjectiveHint() {
    final active = questFeature.questsByStatus(QuestStatus.active);
    QuestState? targetState;
    if (active.isNotEmpty) {
      targetState = active.first;
    } else {
      final available = questFeature.questsByStatus(QuestStatus.available);
      if (available.isNotEmpty) {
        targetState = available.first;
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
    _bankCoins = save.bankCoins;
    _farmStage = save.farmStage;
    _unlockedPlotTier = save.unlockedPlotTier;
    _hoeTier = save.hoeTier;
    _wateringTier = save.wateringTier;
    _tutorialCompleted = save.tutorialCompleted;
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
    return PlayerSave(
      playerId: playerId,
      lastSavedAt: DateTime.now(),
      coins: _economy.coins,
      experience: _experience,
      energy: _energy,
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
      workers: _workersFeature.toJson(),
      farmPlots: _farmPlotGrid.toJson(),
      orchardTrees: _orchardManager.toJson(),
      npcFriendships: _npcFeature.friendshipsToJson(),
      animalStates: _animalsFeature.animalStatesToJson(),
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
      _playerFeature.decelerate(dt);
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
        _workersFeature.processDailySalaries(_economy);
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
    );

    _npcFeature.updateSchedules(_clock.current.secondsOfDay);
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
