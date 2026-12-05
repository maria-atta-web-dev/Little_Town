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

/// Describes the nearest contextual interaction available to the player.
class InteractionPrompt {
  const InteractionPrompt({
    required this.label,
    required this.kind,
    this.targetId,
  });

  final String label;
  final InteractionKind kind;
  final String? targetId;
}

enum InteractionKind {
  npc,
  animal,
  feedingStation,
  gate,
  buildingDoor,
  pond,
  farmPlot,
  interiorStation,
}

/// Concise single-objective HUD tracker hint with optional world target.
class ActiveObjectiveHint {
  const ActiveObjectiveHint({required this.label, this.targetPosition});

  final String label;
  final Vector2? targetPosition;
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
        worldWidth: exteriorWidth,
        worldHeight: exteriorHeight,
      ),
    );
    add(_environmentManager);
    add(_farmPlotGrid);
    add(_playerFeature.playerComponent);
  }

  static const double exteriorWidth = 1000.0;
  static const double exteriorHeight = 820.0;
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
  );
  final PlayerFeatureImpl _playerFeature = PlayerFeatureImpl(
    config: const PlayerConfig(pixelSize: 4.0, interactionRange: 52.0),
  );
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
  bool isPaused = false;
  bool get isInsideBuilding => _activeInterior != null;
  BuildingInteriorDef? get activeInterior => _activeInterior;
  BuildingInteriorRegistry get buildingInteriors => _buildingInteriors;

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
    _cookingFeature ??= CookingFeatureImpl(
      registry: createDefaultCookingRecipeRegistry(),
      inventory: _inventory,
      economy: _economy,
    );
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

  /// Sleeps until next morning, restoring energy to 100%.
  void sleepUntilMorning() {
    _energy = 100;
    final nextDay = _clock.current.day + 1;
    _clock = GameClock(
      time: GameTime(day: nextDay, secondsOfDay: 6 * 3600),
    );
    notifyHud();
  }

  /// Signals HUD listeners to refresh displayed values.
  void notifyHud() {
    hudRevision.value++;
  }

  /// Reports progress for any active quest matching [type] and [targetId].
  void reportQuestProgress(
    ObjectiveType type,
    String targetId, [
    int amount = 1,
  ]) {
    for (final state in questFeature.questsByStatus(QuestStatus.active)) {
      final data = questFeature.dataFor(state.questId);
      if (data == null) continue;
      for (int i = 0; i < data.objectives.length; i++) {
        final obj = data.objectives[i];
        if (obj.type == type && obj.targetId == targetId) {
          questFeature.reportProgress(data.id, i, amount);
        }
      }
    }
  }

  /// Ensures all registered quests exist in [questFeature] and unlocks starters.
  void initializeQuests() {
    for (final quest in questFeature.registry.allQuests) {
      questFeature.stateFor(quest.id);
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
    final door = _buildingInteriors.doorNear(playerRect);
    if (door != null) {
      return InteractionPrompt(
        label: 'Enter ${door.title}',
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
      final toolLabel = switch (farmingSystem.selectedTool.type) {
        ToolType.hoe => 'Till Soil',
        ToolType.seeds => 'Plant Seeds',
        ToolType.wateringCan => 'Water Crop',
        ToolType.harvest || ToolType.none => 'Harvest Crop',
      };
      return InteractionPrompt(
        label: toolLabel,
        kind: InteractionKind.farmPlot,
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

    final obj = data.objectives.first;
    final progress = targetState.objectivesProgress['0'] ?? 0;

    if (targetState.status == QuestStatus.available) {
      final giver = data.questGiverId != null
          ? _npcFeature.componentFor(data.questGiverId!)
          : null;
      return ActiveObjectiveHint(
        label: 'Quest: ${data.title}',
        targetPosition: giver?.position,
      );
    }

    Vector2? targetPos;
    switch (obj.type) {
      case ObjectiveType.harvestCrop:
        targetPos = Vector2(180, 560);
      case ObjectiveType.catchFish:
        targetPos = Vector2(540, 448);
      case ObjectiveType.talkToNpc:
      case ObjectiveType.giveGift:
        targetPos = _npcFeature.componentFor(obj.targetId)?.position;
      case ObjectiveType.craftItem:
      case ObjectiveType.cookItem:
      case ObjectiveType.earnCoins:
        targetPos = null;
    }

    return ActiveObjectiveHint(
      label: '${data.title} ($progress/${obj.targetQuantity})',
      targetPosition: targetPos,
    );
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
  }

  void _applyServiceAppearance() {
    try {
      final customization = ServiceLocator.instance
          .singleton<CharacterCustomizationFeature>();
      _playerFeature.setAppearance(customization.appearance);
    } catch (_) {
      // ServiceLocator may not be populated in isolated unit tests.
    }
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
    if (save.npcFriendships.isNotEmpty) {
      _npcFeature.friendshipsFromJson(save.npcFriendships);
    }
    if (save.animalStates.isNotEmpty) {
      _animalsFeature.animalStatesFromJson(save.animalStates);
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

    final px = (save.playerPosition['x'] as num?)?.toDouble();
    final py = (save.playerPosition['y'] as num?)?.toDouble();
    if (px != null && py != null) {
      final safeX = px.clamp(20.0, exteriorWidth - 20.0).toDouble();
      final safeY = py.clamp(20.0, exteriorHeight - 20.0).toDouble();
      _playerFeature.movementController.position.setValues(safeX, safeY);
      _playerFeature.syncPosition();
    }

    if (save.characterAppearance != null) {
      _playerFeature.setAppearance(save.characterAppearance);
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
      farmPlots: _farmPlotGrid.toJson(),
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
    }

    _environmentManager.updateAnimation(dt);
    _cameraController.update(dt);

    _clockAccumulator += dt * _inGameSecondsPerRealSecond;
    var wholeGameSeconds = 0;
    if (_clockAccumulator >= 1.0) {
      wholeGameSeconds = _clockAccumulator.floor();
      _clockAccumulator -= wholeGameSeconds;
      _clock.advance(Duration(seconds: wholeGameSeconds));
    }

    farmingSystem.advanceGrowth(
      dt,
      seasonMultiplier: _seasonFeature.cropGrowthMultiplier,
      autoWater: _weatherFeature.watersCrops,
    );

    _npcFeature.updateSchedules(_clock.current.secondsOfDay);
    if (wholeGameSeconds > 0) {
      _animalsFeature.updateCare(wholeGameSeconds.toDouble());
    }
    _animalsFeature.updateWandering(dt);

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
