import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_router.dart';
import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/core/constants/app_constants.dart';
import 'package:my_little_town/core/errors/error_handler.dart';
import 'package:my_little_town/core/services/service_locator.dart';
import 'package:my_little_town/data/repositories/player_save_repository.dart';
import 'package:my_little_town/data/synchronization/save_synchronizer.dart';
import 'package:my_little_town/features/animals/animals.dart';
import 'package:my_little_town/features/character_customization/character_customization.dart';
import 'package:my_little_town/features/cooking/cooking.dart';
import 'package:my_little_town/features/crafting/crafting.dart';
import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/economy/selling.dart';
import 'package:my_little_town/features/farming/building_interior.dart';
import 'package:my_little_town/features/farming/environment.dart';
import 'package:my_little_town/features/farming/farming_system.dart';
import 'package:my_little_town/features/farming/orchard.dart';
import 'package:my_little_town/features/fishing/fishing.dart';
import 'package:my_little_town/features/inventory/inventory.dart';
import 'package:my_little_town/features/npc/npc.dart';
import 'package:my_little_town/features/player/player_model.dart';
import 'package:my_little_town/features/quests/quests.dart';
import 'package:my_little_town/features/settings/settings.dart';
import 'package:my_little_town/features/shop/shop.dart';
import 'package:my_little_town/game/my_little_town_game.dart';
import 'package:my_little_town/game/world/game_world.dart';
import 'package:my_little_town/presentation/screens/settings_screen.dart';

import 'cooking_screen/cooking_screen.dart';
import 'crafting_screen/crafting_screen.dart';
import 'hiring_screen/hiring_screen.dart';
import 'inventory_screen/inventory_screen.dart';
import 'market_screen/market_screen.dart';
import 'quest_screen/quest_screen.dart';
import 'restaurant_screen/restaurant_screen.dart';
import 'shop_screen/shop_screen.dart';
import 'storage_screen/storage_screen.dart';
import 'supermarket_screen/supermarket_screen.dart';
import 'widgets/game_hud.dart';

/// Main gameplay screen hosting the Flame game world, responsive HUD,
/// interactions, and save/load lifecycle management.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.loadExistingSave = true});

  final bool loadExistingSave;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final MyLittleTownGame _game = MyLittleTownGame();
  String _feedbackMessage = 'Welcome to your farm!';
  bool _dialogOpen = false;
  bool _doorTransitioning = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restoreSaveIfRequested();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveGameState();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _saveGameState();
    }
  }

  Future<void> _restoreSaveIfRequested() async {
    _world.initialize();
    if (widget.loadExistingSave) {
      try {
        final repo = ServiceLocator.instance.singleton<PlayerSaveRepository>();
        final save = await repo.load();
        if (save != null && mounted) {
          _world.applyPlayerSave(save);
        }
      } catch (_) {
        // Continue with fresh initialized world if repository unavailable.
      }
    }
    if (mounted && !_world.tutorialCompleted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_world.tutorialCompleted) {
          _openBeginnerGuide(markCompleteOnClose: true);
        }
      });
    }
  }

  Future<void> _saveGameState({bool showFeedback = false}) async {
    try {
      final repo = ServiceLocator.instance.singleton<PlayerSaveRepository>();
      final save = _world.toPlayerSave(playerId: kDefaultPlayerId);
      await repo.save(save);
      try {
        final synchronizer = ServiceLocator.instance
            .singleton<SaveSynchronizer>();
        await synchronizer.synchronize(save);
      } catch (_) {
        // Offline or unconfigured cloud sync stays local safely.
      }
      if (showFeedback && mounted) {
        _setFeedback('Game saved!');
      }
    } catch (_) {
      // Non-fatal in isolated widget tests without registered repository.
    }
  }

  GameWorld get _world => _game.world as GameWorld;
  FarmingSystem get _farming => _world.farmingSystem;
  InventoryFeature get _inventory => _world.inventory;
  EconomyFeature get _economy => _world.economy;
  SellingFeature get _selling => _world.selling;
  ShopFeature get _shop => _world.shop;
  NpcFeatureImpl get _npcFeature => _world.npcFeature;
  DialogueSystem get _dialogue => _world.dialogueSystem;
  AnimalsFeatureImpl get _animals => _world.animalsFeature;
  QuestFeatureImpl get _questFeature => _world.questFeature;
  CraftingFeatureImpl get _craftingFeature => _world.craftingFeature;
  CookingFeatureImpl get _cookingFeature => _world.cookingFeature;
  FishingFeatureImpl get _fishingFeature => _world.fishingFeature;

  PersistedSettingsFeature? get _settingsOrNull {
    try {
      return ServiceLocator.instance.singleton<PersistedSettingsFeature>();
    } catch (_) {
      return null;
    }
  }

  String _formatTimeOfDay(int secondsOfDay) {
    final hours = (secondsOfDay ~/ 3600) % 24;
    final minutes = (secondsOfDay ~/ 60) % 60;
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}';
  }

  Map<String, int> _getSeedQuantities() {
    final result = <String, int>{};
    for (final seed in _world.seedRegistry.allSeeds) {
      result[seed.id] = _inventory.quantityOf(seed.id);
    }
    return result;
  }

  void _onDirectionChanged(MovementInput input) {
    _world.setMovementInput(input);
  }

  void _onInteract() {
    if (_dialogOpen) return;
    final worldPos = _world.playerFeature.movementController.position;

    if (_world.isInsideBuilding) {
      final station = _world.nearestInteriorStation(worldPos);
      if (station == null) {
        _setFeedback('Walk to the bed, counter, or exit mat.');
        return;
      }
      switch (station.type) {
        case InteriorStationType.exitDoor:
          _runDoorTransition(() {
            _world.exitBuilding();
            _setFeedback('Stepped back outside.');
          });
        case InteriorStationType.bed:
          _openFarmhouseSleep();
        case InteriorStationType.wardrobe:
          _openCustomization();
        case InteriorStationType.stove:
          _openCooking();
        case InteriorStationType.storage:
          _openStorage();
        case InteriorStationType.shopCounter:
          _openShop();
        case InteriorStationType.supermarketShelf:
        case InteriorStationType.supermarketCheckout:
          _openSupermarket();
        case InteriorStationType.restaurantCounter:
          _openRestaurant();
        case InteriorStationType.hiringDesk:
          _openHiringOffice();
        case InteriorStationType.bankCounter:
          _openBankDialog();
        case InteriorStationType.hospitalBed:
          _openClinicDialog();
        case InteriorStationType.policeDesk:
          _openPoliceDialog();
        case InteriorStationType.attendant:
          final interior = _world.activeInterior;
          if (interior != null && interior.attendants.isNotEmpty) {
            final staff = interior.attendants.first;
            _setFeedback('${staff.name}: "${staff.greeting}"');
          }
          if (station.message == 'hospitalBed') {
            _openClinicDialog();
          }
        case InteriorStationType.inspectProp:
          _setFeedback(station.message);
      }
      return;
    }

    final nearestNPC = _npcFeature.nearestNPC(
      worldPos,
      _world.playerFeature.config.interactionRange,
    );
    if (nearestNPC != null) {
      _openNPCInteraction(nearestNPC.id);
      return;
    }

    final nearestAnimal = _world.nearestAnimal(worldPos);
    if (nearestAnimal != null) {
      _openAnimalInteraction(nearestAnimal.id);
      return;
    }

    final nearestStation = _world.nearestFeedingStation(worldPos);
    if (nearestStation != null) {
      _openFeedingStation(nearestStation);
      return;
    }

    final nearestGate = _world.nearestGate(worldPos);
    if (nearestGate != null) {
      _world.toggleEnclosureGate(nearestGate);
      _setFeedback(
        nearestGate.isOpen
            ? 'Opened ${nearestGate.enclosure.name} gate.'
            : 'Closed ${nearestGate.enclosure.name} gate.',
      );
      return;
    }

    final playerRect = ui.Rect.fromCenter(
      center: ui.Offset(worldPos.x, worldPos.y),
      width: 26,
      height: 26,
    );
    final chestObj = _world.environmentManager.objectNear(worldPos, 38.0);
    if (chestObj != null && chestObj.id == 'farm_storage_chest') {
      _openStorage();
      return;
    }
    if (chestObj != null && chestObj.id == 'wool_packing_station') {
      final res = _world.packWool();
      if (res.success) {
        _saveGameState();
      }
      _setFeedback(res.message);
      return;
    }
    final orchardSlot = _world.orchardManager.nearestSlot(worldPos);
    if (orchardSlot != null) {
      _openOrchardInteraction(orchardSlot);
      return;
    }

    final marketObj = _world.environmentManager.objectOverlapping(
      playerRect,
      id: 'market_stall',
    );
    if (marketObj != null) {
      _openMarketStall();
      return;
    }

    final door = _world.buildingInteriors.doorNear(playerRect);
    if (door != null) {
      final doorTitle = _world.buildingInteriors.titleFor(
        door,
        playerName: _world.playerName,
      );
      _runDoorTransition(() {
        _world.enterBuilding(door);
        _world.reportQuestProgress(
          ObjectiveType.enterBuilding,
          door.buildingId,
        );
        _setFeedback('Entered $doorTitle.');
      });
      return;
    }

    if (EnvironmentManager.pondRect.inflate(18).overlaps(playerRect)) {
      _openFishingDialog();
      return;
    }

    if (_farming.isNearPlot(worldPos)) {
      _performFarmingAction(worldPos);
      return;
    }

    _setFeedback('Move near a door, neighbor, animal, or pond.');
  }

  void _runDoorTransition(VoidCallback action) {
    if (_doorTransitioning) return;
    setState(() => _doorTransitioning = true);
    Future<void>.delayed(const Duration(milliseconds: 110), () {
      if (!mounted) return;
      action();
      Future<void>.delayed(const Duration(milliseconds: 130), () {
        if (mounted) {
          setState(() => _doorTransitioning = false);
        }
      });
    });
  }

  void _performFarmingAction(Vector2 worldPos) {
    final tool = _farming.selectedTool.type;
    final plotBefore = _farming.nearestPlot(worldPos);
    final harvestedCropId = plotBefore?.cropId;

    late final FarmingActionResult result;
    switch (tool) {
      case ToolType.hoe:
        result = _farming.tillAt(worldPos);
      case ToolType.seeds:
        result = _farming.plantAt(worldPos);
      case ToolType.wateringCan:
        result = _farming.waterAt(worldPos);
      case ToolType.harvest:
      case ToolType.none:
        _farming.selectTool(ToolType.harvest);
        result = _farming.harvestAt(worldPos);
    }

    if (result == FarmingActionResult.success) {
      _world.playerFeature.useTool();
      _world.consumeEnergy(2);
      if (tool == ToolType.harvest && harvestedCropId != null) {
        _world.reportQuestProgress(ObjectiveType.harvestCrop, harvestedCropId);
      } else if (tool == ToolType.wateringCan) {
        _world.reportQuestProgress(ObjectiveType.waterCrop, 'any');
      }
      _world.notifyHud();
      _saveGameState();
      _setFeedback(_farmingActionMessage(tool));
    } else {
      _setFeedback(_farming.messageFor(result));
    }
  }

  String _farmingActionMessage(ToolType tool) {
    switch (tool) {
      case ToolType.hoe:
        return 'Soil tilled! Select Seeds to plant.';
      case ToolType.seeds:
        return 'Seeds planted! Water them to grow faster.';
      case ToolType.wateringCan:
        return 'Crop watered!';
      case ToolType.harvest:
      case ToolType.none:
        return 'Crop harvested into your inventory!';
    }
  }

  void _openFarmhouseSleep() {
    if (_dialogOpen) return;
    _dialogOpen = true;
    _world.setMovementInput(const MovementInput());
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.bedtime_rounded, color: CozyPalette.honeyGold),
            const SizedBox(width: 8),
            Expanded(child: Text(_world.farmhouseTitle)),
          ],
        ),
        content: const Text(
          'Rest until morning? Your energy will be restored to 100% and your progress will be saved.',
          style: TextStyle(color: CozyPalette.inkMuted, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Stay Awake'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              final salaryNotes = _world.sleepUntilMorning();
              await _saveGameState();
              if (mounted) {
                final salaryText = salaryNotes.isEmpty
                    ? ''
                    : ' (${salaryNotes.join(', ')})';
                _setFeedback('Good morning! Energy 100%$salaryText');
              }
            },
            child: const Text('Sleep & Save'),
          ),
        ],
      ),
    ).whenComplete(() => _dialogOpen = false);
  }

  void _openFishingDialog() {
    if (_dialogOpen) return;
    _dialogOpen = true;
    _world.setMovementInput(const MovementInput());
    _fishingFeature.selectLocation('fishing_pond');
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return StreamBuilder<int>(
            stream: Stream<int>.periodic(
              const Duration(milliseconds: 250),
              (i) => i,
            ),
            builder: (context, _) {
              final state = _fishingFeature.state;
              String statusText;
              switch (state) {
                case FishingState.idle:
                  statusText = 'Ready to cast your line at the pond.';
                case FishingState.casting:
                  statusText = 'Casting line...';
                case FishingState.waiting:
                  statusText = 'Waiting for a nibble...';
                case FishingState.bite:
                  statusText = 'A fish is biting! Tap Reel Now!';
                case FishingState.catching:
                  statusText = 'Reeling in...';
              }

              return AlertDialog(
                title: const Row(
                  children: [
                    Icon(Icons.phishing_rounded, color: Color(0xFF3976A8)),
                    SizedBox(width: 8),
                    Text('Pond Fishing'),
                  ],
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: AppTheme.cozyCard(
                        selected: state == FishingState.bite,
                        radius: 12,
                      ),
                      child: Text(
                        statusText,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: state == FishingState.bite
                              ? CozyPalette.forestGreen
                              : CozyPalette.inkDark,
                          fontWeight: state == FishingState.bite
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Fish caught: ${_fishingFeature.fishCaughtCount}',
                      style: const TextStyle(
                        color: CozyPalette.inkMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                actions: [
                  if (state == FishingState.idle)
                    ElevatedButton(
                      onPressed: () {
                        _fishingFeature.cast();
                        setDialogState(() {});
                      },
                      child: const Text('Cast Line'),
                    ),
                  if (state == FishingState.bite)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CozyPalette.honeyGold,
                      ),
                      onPressed: () {
                        final catchResult = _fishingFeature.attemptCatch();
                        if (catchResult.success &&
                            catchResult.fishData != null) {
                          _world.reportQuestProgress(
                            ObjectiveType.catchFish,
                            catchResult.fishData!.id,
                          );
                          _world.consumeEnergy(3);
                        }
                        _world.notifyHud();
                        _setFeedback(catchResult.message);
                        Navigator.pop(dialogContext);
                      },
                      child: const Text('Reel Now!'),
                    ),
                  TextButton(
                    onPressed: () {
                      _fishingFeature.cancel();
                      Navigator.pop(dialogContext);
                    },
                    child: const Text('Close'),
                  ),
                ],
              );
            },
          );
        },
      ),
    ).whenComplete(() {
      _fishingFeature.cancel();
      _dialogOpen = false;
    });
  }

  void _openNPCInteraction(String npcId) {
    if (_dialogOpen) return;
    try {
      final data = _npcFeature.npcData(npcId);
      if (data == null) {
        _setFeedback('Neighbor is busy right now.');
        return;
      }

      _dialogOpen = true;
      _world.setMovementInput(const MovementInput());
      final playerPos = _world.playerFeature.movementController.position;
      _dialogue.start(npcId);
      _npcFeature.startConversation(npcId, playerPosition: playerPos);
      _world.reportQuestProgress(ObjectiveType.talkToNpc, npcId);
      _world.notifyHud();

      showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (dialogContext) => _NPCInteractionDialog(
          npc: data,
          dialogue: _dialogue,
          npcFeature: _npcFeature,
          questFeature: _questFeature,
          inventory: _inventory,
          onQuestChanged: (message) {
            _world.notifyHud();
            _setFeedback(message);
            _saveGameState();
          },
          onGiftSelected: (itemId) => _giveGift(npcId, itemId),
          onClose: () {
            if (dialogContext.mounted && Navigator.of(dialogContext).canPop()) {
              Navigator.of(dialogContext).pop();
            }
          },
        ),
      ).whenComplete(() {
        _dialogue.end();
        _dialogOpen = false;
        _world.notifyHud();
      });
    } catch (error, stackTrace) {
      _dialogue.end();
      _dialogOpen = false;
      AppErrorHandler.instance.handle(
        error,
        code: 'NPC_INTERACTION_ERROR',
        stackTrace: stackTrace,
      );
      _setFeedback('Could not start conversation cleanly.');
    }
  }

  void _giveGift(String npcId, String itemId) {
    final result = _npcFeature.giveGift(npcId, itemId);
    if (result.success) {
      _inventory.remove(itemId, 1);
      _world.reportQuestProgress(ObjectiveType.giveGift, npcId);
      _world.notifyHud();
      _saveGameState();
    }
    _setFeedback(result.message);
  }

  void _openAnimalInteraction(String animalId) {
    if (_dialogOpen) return;
    final state = _animals.stateFor(animalId);
    if (state == null) return;
    final data = _animals.dataFor(state.type);
    if (data == null) return;

    _dialogOpen = true;
    _world.setMovementInput(const MovementInput());
    _animals.componentFor(animalId)?.triggerHappyReaction();

    final compatibleIds = _animals.compatibleFeedsFor(state.type);
    final ownedFeedIds = compatibleIds
        .where((id) => _inventory.has(id, 1))
        .toList();
    final incompatibleFeedIds = _inventory.slots
        .map((s) => s.itemId)
        .where(
          (id) =>
              !compatibleIds.contains(id) &&
              (id.startsWith('feed_') ||
                  id.startsWith('seed_') ||
                  id == 'carrot' ||
                  id == 'turnip' ||
                  id == 'food_bread'),
        )
        .toSet()
        .toList();

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => _AnimalInteractionDialog(
        animal: data,
        state: state,
        itemRegistry: _world.itemRegistry,
        ownedFeedIds: ownedFeedIds,
        otherFoodIds: incompatibleFeedIds,
        onPet: () {
          _animals.componentFor(animalId)?.triggerHappyReaction();
          _setFeedback('${data.name} is happy to see you!');
        },
        onFeedWithItem: (feedId) => _feedAnimalWithItem(animalId, feedId),
        onCollect: () => _collectProduct(animalId),
        onToggleFollow: () => _togglePetFollow(animalId),
        onClose: () {
          if (dialogContext.mounted && Navigator.of(dialogContext).canPop()) {
            Navigator.of(dialogContext).pop();
          }
        },
      ),
    ).whenComplete(() => _dialogOpen = false);
  }

  void _openFeedingStation(FeedingStationComponent station) {
    final enclosure = _animals.enclosures.byId(station.enclosureId);
    final data = _animals.dataFor(station.animalType);
    if (enclosure == null || data == null) return;

    if (station.foodCharges >= 4) {
      _setFeedback('${enclosure.name} trough is already full!');
      return;
    }

    final feedId = _inventory.has('animal_feed', 1)
        ? 'animal_feed'
        : data.feedItemId;
    if (!_inventory.has(feedId, 1)) {
      _setFeedback(
        'You need Animal Feed or ${AppTheme.formatDisplayId(data.feedItemId)} for ${enclosure.name}.',
      );
      return;
    }

    final result = _animals.feedEnclosure(station.enclosureId, feedId);
    if (result.success) {
      _inventory.remove(feedId, 1);
      _world.reportQuestProgress(ObjectiveType.feedAnimal, 'any');
      _world.notifyHud();
      _saveGameState();
    }
    _setFeedback(result.message);
  }

  void _feedAnimalWithItem(String animalId, String feedId) {
    final result = _world.feedAnimalInteractive(animalId, feedId);
    if (result.success) {
      _saveGameState();
    }
    _setFeedback(result.message);
  }

  void _collectProduct(String animalId) {
    final result = _animals.collectProduct(animalId);
    if (result.success) {
      _inventory.add(
        result.itemId,
        result.quantity,
        _world.itemRegistry.itemById(result.itemId),
      );
      _world.reportQuestProgress(ObjectiveType.collectProduct, result.itemId);
      _world.notifyHud();
      _saveGameState();
    }
    _setFeedback(result.message);
  }

  void _openOrchardInteraction(OrchardTreeComponent slot) {
    if (!slot.isPlanted) {
      final ownedSaplings = _world.orchardManager.registry.all
          .where((def) => _inventory.has(def.saplingItemId, 1))
          .toList();
      if (ownedSaplings.isEmpty) {
        _setFeedback('Buy fruit saplings at the Supermarket first!');
        return;
      }
      if (ownedSaplings.length == 1) {
        final res = _world.plantOrchardSapling(
          slot,
          ownedSaplings.first.saplingItemId,
        );
        if (res.success) _saveGameState();
        _setFeedback(res.message);
        return;
      }
      if (_dialogOpen) return;
      _dialogOpen = true;
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Plant Fruit Sapling'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final def in ownedSaplings)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      final res = _world.plantOrchardSapling(
                        slot,
                        def.saplingItemId,
                      );
                      if (res.success) _saveGameState();
                      _setFeedback(res.message);
                    },
                    child: Text(
                      '${def.name} (${_inventory.quantityOf(def.saplingItemId)})',
                    ),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ).whenComplete(() => _dialogOpen = false);
      return;
    }

    if (slot.isRipe) {
      final res = _world.harvestOrchardTree(slot);
      if (res.success) _saveGameState();
      _setFeedback(res.message);
      return;
    }

    final res = _world.waterOrchardTree(slot);
    if (res.success) _saveGameState();
    _setFeedback(res.message);
  }

  void _togglePetFollow(String animalId) {
    final state = _animals.stateFor(animalId);
    if (state == null) return;
    final worldPos = _world.playerFeature.movementController.position;
    _animals.togglePetFollow(animalId, worldPos);
    final isFollowing = _animals.stateFor(animalId)?.isFollowingPlayer ?? false;
    _setFeedback(isFollowing ? 'Pet is now following you.' : 'Pet stays put.');
  }

  PageRoute<T> _cozyRoute<T>(WidgetBuilder builder) {
    return PageRouteBuilder<T>(
      pageBuilder: (context, animation, secondaryAnimation) => builder(context),
      transitionDuration: const Duration(milliseconds: 190),
      reverseTransitionDuration: const Duration(milliseconds: 160),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.03),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  Future<void> _openShop() async {
    await Navigator.push<void>(
      context,
      _cozyRoute(
        (context) => ShopScreen(
          shop: _shop,
          inventory: _inventory,
          itemRegistry: _world.itemRegistry,
          economy: _economy,
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
    _world.notifyHud();
    _saveGameState();
  }

  Future<void> _openInventory() async {
    await Navigator.push<void>(
      context,
      _cozyRoute(
        (context) => InventoryScreen(
          inventory: _inventory,
          itemRegistry: _world.itemRegistry,
          economy: _economy,
          selling: _selling,
          onEatFood: (itemId) {
            final res = _world.eatFood(itemId);
            if (res.success) {
              _world.reportQuestProgress(ObjectiveType.eatFood, itemId);
              _saveGameState();
            }
            return res.message;
          },
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
    _world.notifyHud();
    _saveGameState();
  }

  Future<void> _openStorage() async {
    await Navigator.push<void>(
      context,
      _cozyRoute(
        (context) => StorageScreen(
          storage: _world.farmStorage,
          inventory: _inventory,
          itemRegistry: _world.itemRegistry,
          onChanged: () {
            _world.notifyHud();
            _saveGameState();
          },
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
    _world.notifyHud();
    _saveGameState();
  }

  Future<void> _openSupermarket() async {
    await Navigator.push<void>(
      context,
      _cozyRoute(
        (context) => SupermarketScreen(
          inventory: _inventory,
          itemRegistry: _world.itemRegistry,
          economy: _economy,
          unlockedPlotTier: _world.unlockedPlotTier,
          hoeTier: _world.hoeTier,
          wateringTier: _world.wateringTier,
          onExpandFarmLand: _world.expandFarmLand,
          onUpgradeHoe: () => _world.upgradeTool(ToolType.hoe),
          onUpgradeWateringCan: () => _world.upgradeTool(ToolType.wateringCan),
          onPurchased: (itemId, qty) {
            _world.reportQuestProgress(ObjectiveType.buyItem, itemId, qty);
            _world.notifyHud();
          },
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
    _world.notifyHud();
    _saveGameState();
  }

  Future<void> _openMarketStall() async {
    await Navigator.push<void>(
      context,
      _cozyRoute(
        (context) => MarketScreen(
          economy: _economy,
          selling: _selling,
          onSold: (itemId, qty, earnings) {
            _world.reportQuestProgress(ObjectiveType.sellItem, itemId, qty);
            _world.reportQuestProgress(
              ObjectiveType.earnCoins,
              'coins',
              earnings,
            );
            _world.notifyHud();
            _saveGameState();
          },
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
    _world.notifyHud();
    _saveGameState();
  }

  Future<void> _openHiringOffice() async {
    await Navigator.push<void>(
      context,
      _cozyRoute(
        (context) => HiringScreen(
          workersFeature: _world.workersFeature,
          economy: _economy,
          farmStage: _world.farmStage,
          onHireWorker: _world.hireWorker,
          onChanged: () {
            _world.notifyHud();
            _saveGameState();
          },
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
    _world.notifyHud();
    _saveGameState();
  }

  Future<void> _openRestaurant() async {
    await Navigator.push<void>(
      context,
      _cozyRoute(
        (context) => RestaurantScreen(
          economy: _economy,
          inventory: _inventory,
          itemRegistry: _world.itemRegistry,
          energy: _world.energy,
          onRestoreEnergy: _world.restoreEnergy,
          onChanged: () {
            _world.notifyHud();
            _saveGameState();
          },
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
    _world.notifyHud();
    _saveGameState();
  }

  void _openBankDialog() {
    if (_dialogOpen) return;
    _dialogOpen = true;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.account_balance, color: CozyPalette.honeyGold),
              SizedBox(width: 8),
              Text('Town Bank'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Wallet: ${_economy.coins} coins'),
              Text(
                'Bank Savings: ${_world.bankCoins} coins',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: CozyPalette.forestGreen,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: _economy.coins >= 50
                        ? () {
                            final r = _world.depositToBank(50);
                            setDlgState(() {});
                            _setFeedback(r.message);
                            _saveGameState();
                          }
                        : null,
                    child: const Text('Deposit 50'),
                  ),
                  OutlinedButton(
                    onPressed: _world.bankCoins >= 50
                        ? () {
                            final r = _world.withdrawFromBank(50);
                            setDlgState(() {});
                            _setFeedback(r.message);
                            _saveGameState();
                          }
                        : null,
                    child: const Text('Withdraw 50'),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    ).whenComplete(() => _dialogOpen = false);
  }

  void _openClinicDialog() {
    if (_dialogOpen) return;
    _dialogOpen = true;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.local_hospital, color: CozyPalette.terracotta),
            SizedBox(width: 8),
            Text('Town Clinic'),
          ],
        ),
        content: Text(
          'Current Energy: ${_world.energy}%\nTake a quick first-aid rest (free up to 50%) or a full tonic checkup (15 coins, 100%).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          OutlinedButton(
            onPressed: _world.energy < 50
                ? () {
                    _world.restoreEnergy(50 - _world.energy);
                    Navigator.pop(ctx);
                    _setFeedback('Clinic first-aid restored energy to 50%!');
                    _saveGameState();
                  }
                : null,
            child: const Text('First Aid (Free)'),
          ),
          ElevatedButton(
            onPressed: _economy.canAfford(15) && _world.energy < 100
                ? () {
                    _economy.removeCoins(15);
                    _world.restoreEnergy(100);
                    Navigator.pop(ctx);
                    _setFeedback('Full clinic checkup! Energy 100%.');
                    _saveGameState();
                  }
                : null,
            child: const Text('Checkup (15c)'),
          ),
        ],
      ),
    ).whenComplete(() => _dialogOpen = false);
  }

  void _openPoliceDialog() {
    if (_dialogOpen) return;
    _dialogOpen = true;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.local_police, color: Color(0xFF335C81)),
            SizedBox(width: 8),
            Text('Police Station'),
          ],
        ),
        content: const Text(
          'Town Safety Report: All neighborhoods, farms, and shops are peaceful today.\n\nTip: Keep enclosure gates closed when not inside so pets and livestock stay tidy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    ).whenComplete(() => _dialogOpen = false);
  }

  Future<void> _openQuests() async {
    _world.initializeQuests();
    await Navigator.push<void>(
      context,
      _cozyRoute(
        (context) => QuestScreen(
          questFeature: _questFeature,
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
    _world.notifyHud();
    _saveGameState();
  }

  Future<void> _openCrafting() async {
    await Navigator.push<void>(
      context,
      _cozyRoute(
        (context) => CraftingScreen(
          craftingFeature: _craftingFeature,
          inventory: _inventory,
          onClose: () => Navigator.pop(context),
          onItemCrafted: (itemId, qty) {
            _world.reportQuestProgress(ObjectiveType.craftItem, itemId, qty);
          },
        ),
      ),
    );
    _world.notifyHud();
    _saveGameState();
  }

  Future<void> _openCooking() async {
    await Navigator.push<void>(
      context,
      _cozyRoute(
        (context) => CookingScreen(
          cookingFeature: _cookingFeature,
          inventory: _inventory,
          onClose: () => Navigator.pop(context),
          onDishCooked: (energyRestored) {
            _world.restoreEnergy(energyRestored);
          },
        ),
      ),
    );
    _world.notifyHud();
    _saveGameState();
  }

  Future<void> _openCustomization() async {
    final result = await Navigator.of(context).pushNamed(
      AppRouter.characterCustomizationRoute,
      arguments: const {'startGameOnSave': false},
    );
    if (result == true) {
      try {
        final customization = ServiceLocator.instance
            .singleton<CharacterCustomizationFeature>();
        _world.setPlayerAppearance(customization.appearance);
        _saveGameState();
        _setFeedback('Character look updated!');
      } catch (_) {}
    }
  }

  void _onSettings() {
    final settings = _settingsOrNull;
    if (settings == null) return;
    Navigator.push<void>(
      context,
      _cozyRoute(
        (context) => SettingsScreen(
          settings: settings,
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
  }

  void _onPause() {
    _world.isPaused = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.pause_circle_outline, color: CozyPalette.forestGreen),
            SizedBox(width: 8),
            Text('Paused'),
          ],
        ),
        content: const Text(
          'Take a breather or save your progress before returning to the menu.',
          style: TextStyle(color: CozyPalette.inkMuted, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _world.isPaused = false;
              _openBeginnerGuide(markCompleteOnClose: false);
            },
            child: const Text('Guide & Tips'),
          ),
          TextButton(
            onPressed: () async {
              await _saveGameState(showFeedback: true);
              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
              }
              _world.isPaused = false;
            },
            child: const Text('Save & Resume'),
          ),
          TextButton(
            onPressed: () async {
              await _saveGameState();
              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              if (mounted) {
                Navigator.of(context).pop();
              }
            },
            child: const Text('Main Menu'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _world.isPaused = false;
            },
            child: const Text('Resume'),
          ),
        ],
      ),
    );
  }

  void _openBeginnerGuide({required bool markCompleteOnClose}) {
    if (_dialogOpen) return;
    _dialogOpen = true;
    _world.isPaused = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.explore_rounded, color: CozyPalette.meadowGreen),
            const SizedBox(width: 8),
            Expanded(child: Text("Welcome, ${_world.playerName}!")),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 320),
          child: const SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '1. Move & Interact: Use the bottom-left joystick to walk and tap Interact when a golden prompt appears.',
                  style: TextStyle(fontSize: 13, height: 1.35),
                ),
                SizedBox(height: 8),
                Text(
                  '2. Farmhouse & Storage: Enter your farmhouse to sleep (advance day & save), cook meals, or check Farm Storage.',
                  style: TextStyle(fontSize: 13, height: 1.35),
                ),
                SizedBox(height: 8),
                Text(
                  '3. Farm & Animals: Till soil, plant seeds, water crops, and feed hens, cows, sheep, goats, ducks, and rabbits.',
                  style: TextStyle(fontSize: 13, height: 1.35),
                ),
                SizedBox(height: 8),
                Text(
                  '4. Town & Workers: Walk east to visit neighbors, fish at the pond, sell at the Market Stall, shop at the Supermarket, and hire workers!',
                  style: TextStyle(fontSize: 13, height: 1.35),
                ),
              ],
            ),
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              if (markCompleteOnClose) {
                _world.tutorialCompleted = true;
                _saveGameState();
              }
              Navigator.pop(ctx);
            },
            child: const Text("Let's Play!"),
          ),
        ],
      ),
    ).whenComplete(() {
      _dialogOpen = false;
      _world.isPaused = false;
    });
  }

  void _onSelectHoe() {
    _farming.selectTool(ToolType.hoe);
    _world.notifyHud();
    _setFeedback('Hoe ready. Tap Interact on soil.');
  }

  void _onSelectWateringCan() {
    _farming.selectTool(ToolType.wateringCan);
    _world.notifyHud();
    _setFeedback('Watering can ready. Tap Interact on crops.');
  }

  void _onSelectHarvest() {
    _farming.selectTool(ToolType.harvest);
    _world.notifyHud();
    _setFeedback('Harvest ready. Tap Interact on ripe crops.');
  }

  void _onSelectSeed(String seedItemId) {
    _farming.selectSeed(seedItemId);
    final seed = _world.seedRegistry.seedById(seedItemId);
    _world.notifyHud();
    _setFeedback(
      '${seed?.name ?? 'Seeds'} selected. Tap Interact on tilled soil.',
    );
  }

  void _setFeedback(String message) {
    if (!mounted) return;
    setState(() {
      _feedbackMessage = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final world = _world;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: GameWidget(game: _game)),
          ValueListenableBuilder<int>(
            valueListenable: world.hudRevision,
            builder: (context, _, _) {
              final timeOfDay = _formatTimeOfDay(world.gameTime.secondsOfDay);
              final seedQuantities = _getSeedQuantities();
              final prompt = _dialogOpen
                  ? null
                  : world.currentInteractionPrompt();
              final objective = world.isInsideBuilding
                  ? null
                  : world.currentObjectiveHint();
              double? objectiveAngle;
              if (objective?.targetPosition != null) {
                final playerPos =
                    world.playerFeature.movementController.position;
                final diff = objective!.targetPosition! - playerPos;
                if (diff.length > 24.0) {
                  objectiveAngle = math.atan2(diff.y, diff.x);
                }
              }
              return GameHUD(
                coins: _economy.coins,
                day: world.gameTime.day,
                timeOfDay: timeOfDay,
                energy: world.energy,
                seasonLabel: world.seasonFeature.seasonData.name,
                weatherLabel: world.weatherFeature.weatherData.name,
                interactionLabel: prompt?.label,
                interactionKind: prompt?.kind,
                interactionEnabled: prompt?.enabled ?? true,
                interactionDisabledReason: prompt?.disabledReason,
                objectiveLabel: objective?.label,
                objectiveInstruction: objective?.instruction,
                objectiveReward: objective?.rewardText,
                objectiveAngle: objectiveAngle,
                isTargetOffScreen: objective?.isOffScreen ?? false,
                interiorTitle: world.activeInteriorTitle,
                onDirectionChanged: _onDirectionChanged,
                onInteract: _onInteract,
                onInventory: _openInventory,
                onSettings: _onSettings,
                onPause: _onPause,
                onSelectHoe: _onSelectHoe,
                onSelectWateringCan: _onSelectWateringCan,
                onSelectHarvest: _onSelectHarvest,
                onSelectSeed: _onSelectSeed,
                selectedTool: _farming.selectedTool,
                seedQuantities: seedQuantities,
                feedbackMessage: _feedbackMessage,
                onQuests: _openQuests,
                onCrafting: _openCrafting,
                onCooking: _openCooking,
                onCustomize: _openCustomization,
                onHelp: () => _openBeginnerGuide(markCompleteOnClose: false),
                onSave: () => _saveGameState(showFeedback: true),
              );
            },
          ),
          IgnorePointer(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 140),
              opacity: _doorTransitioning ? 1.0 : 0.0,
              child: Container(color: const Color(0xFF1A1410)),
            ),
          ),
        ],
      ),
    );
  }
}

class _NPCInteractionDialog extends StatefulWidget {
  const _NPCInteractionDialog({
    required this.npc,
    required this.dialogue,
    required this.npcFeature,
    required this.questFeature,
    required this.inventory,
    required this.onQuestChanged,
    required this.onGiftSelected,
    required this.onClose,
  });

  final NPCData npc;
  final DialogueSystem dialogue;
  final NpcFeatureImpl npcFeature;
  final QuestFeatureImpl questFeature;
  final InventoryFeature inventory;
  final ValueChanged<String> onQuestChanged;
  final ValueChanged<String> onGiftSelected;
  final VoidCallback onClose;

  @override
  State<_NPCInteractionDialog> createState() => _NPCInteractionDialogState();
}

class _NPCInteractionDialogState extends State<_NPCInteractionDialog> {
  String? _selectedGiftItemId;

  (QuestData, QuestState)? _npcMission() {
    for (final q in widget.questFeature.registry.allQuests) {
      if (q.questGiverId != widget.npc.id) continue;
      final s = widget.questFeature.stateFor(q.id);
      if (s.status == QuestStatus.available ||
          s.status == QuestStatus.active ||
          (s.status == QuestStatus.completed && !s.claimed)) {
        return (q, s);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final friendship = widget.npcFeature.friendshipFor(widget.npc.id);
    final level = friendship.level;
    final mission = _npcMission();
    final giftChips = _buildGiftOptions();

    return SafeArea(
      child: AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
        contentPadding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
        title: Row(
          children: [
            const CircleAvatar(
              radius: 16,
              backgroundColor: CozyPalette.warmSand,
              child: Icon(
                Icons.person,
                color: CozyPalette.forestGreen,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${widget.npc.name} (Lv $level)',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 17),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320, maxHeight: 360),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: AppTheme.cozyCard(radius: 12),
                  child: Text(
                    widget.dialogue.currentLine ??
                        'Hello! Welcome to our little town!',
                    style: const TextStyle(
                      color: CozyPalette.inkDark,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _topicButton('Hello!', 'greeting'),
                    _topicButton('How are you?', 'how_are_you'),
                    _topicButton('Do you need help?', 'help'),
                  ],
                ),
                if (mission != null) ...[
                  const SizedBox(height: 12),
                  _buildMissionCard(mission.$1, mission.$2),
                ],
                if (giftChips.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Give a gift:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: CozyPalette.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 6, children: giftChips),
                  if (_selectedGiftItemId != null &&
                      widget.inventory.has(_selectedGiftItemId!, 1)) ...[
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.card_giftcard, size: 16),
                      onPressed: () {
                        final giftId = _selectedGiftItemId!;
                        widget.onGiftSelected(giftId);
                        setState(() {
                          _selectedGiftItemId = null;
                          widget.dialogue.selectTopic('gift_response');
                        });
                      },
                      label: const Text('Give Gift'),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
        actions: [
          if (widget.dialogue.hasMoreLines)
            ElevatedButton(
              onPressed: () {
                setState(() {
                  if (!widget.dialogue.advance()) {
                    widget.onClose();
                  }
                });
              },
              child: const Text('Next'),
            ),
          TextButton(onPressed: widget.onClose, child: const Text('Goodbye')),
        ],
      ),
    );
  }

  Widget _topicButton(String label, String contextKey) {
    final selected = widget.dialogue.currentContext == contextKey;
    return ActionChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : CozyPalette.inkDark,
        ),
      ),
      backgroundColor: selected
          ? CozyPalette.meadowGreen
          : CozyPalette.warmSand,
      onPressed: () {
        setState(() {
          widget.dialogue.selectTopic(contextKey);
        });
      },
    );
  }

  Widget _buildMissionCard(QuestData data, QuestState state) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: AppTheme.cozyCard(
        selected: state.status == QuestStatus.completed && !state.claimed,
        radius: 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.assignment_rounded,
                size: 15,
                color: CozyPalette.honeyGold,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Mission: ${data.title}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: CozyPalette.inkDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            data.description,
            style: const TextStyle(fontSize: 11.5, color: CozyPalette.inkMuted),
          ),
          const SizedBox(height: 8),
          if (state.status == QuestStatus.available)
            ElevatedButton(
              onPressed: () {
                final res = widget.questFeature.accept(data.id);
                if (res.success) {
                  setState(() {});
                  widget.onQuestChanged(res.message);
                }
              },
              child: const Text('Accept Mission'),
            )
          else if (state.status == QuestStatus.completed && !state.claimed)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: CozyPalette.honeyGold,
              ),
              onPressed: () {
                final res = widget.questFeature.claimReward(data.id);
                if (res.success) {
                  setState(() {});
                  widget.onQuestChanged('Mission completed! ${res.message}');
                }
              },
              child: const Text('Claim Reward'),
            )
          else
            const Text(
              'Mission in progress — check your Quest Journal!',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: CozyPalette.forestGreen,
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildGiftOptions() {
    final prefs = widget.npc.giftPreferences;
    final result = <Widget>[];

    for (final entry in prefs.entries) {
      final itemId = entry.key;
      final change = entry.value;
      if (!widget.inventory.has(itemId, 1)) continue;

      result.add(
        ChoiceChip(
          label: Text('${AppTheme.formatDisplayId(itemId)} (+$change)'),
          selected: _selectedGiftItemId == itemId,
          selectedColor: CozyPalette.meadowGreen,
          labelStyle: TextStyle(
            color: _selectedGiftItemId == itemId
                ? Colors.white
                : CozyPalette.inkDark,
            fontSize: 12,
          ),
          onSelected: (_) => setState(() => _selectedGiftItemId = itemId),
        ),
      );
    }

    if (result.isEmpty) return result;
    return result;
  }
}

class _AnimalInteractionDialog extends StatefulWidget {
  const _AnimalInteractionDialog({
    required this.animal,
    required this.state,
    required this.itemRegistry,
    required this.ownedFeedIds,
    required this.otherFoodIds,
    required this.onPet,
    required this.onFeedWithItem,
    required this.onCollect,
    required this.onToggleFollow,
    required this.onClose,
  });

  final AnimalData animal;
  final AnimalState state;
  final ItemRegistry itemRegistry;
  final List<String> ownedFeedIds;
  final List<String> otherFoodIds;
  final VoidCallback onPet;
  final ValueChanged<String> onFeedWithItem;
  final VoidCallback onCollect;
  final VoidCallback onToggleFollow;
  final VoidCallback onClose;

  @override
  State<_AnimalInteractionDialog> createState() =>
      _AnimalInteractionDialogState();
}

class _AnimalInteractionDialogState extends State<_AnimalInteractionDialog> {
  String? _selectedFeedId;

  @override
  void initState() {
    super.initState();
    if (widget.ownedFeedIds.isNotEmpty) {
      _selectedFeedId = widget.ownedFeedIds.first;
    } else if (widget.otherFoodIds.isNotEmpty) {
      _selectedFeedId = widget.otherFoodIds.first;
    }
  }

  String _itemName(String itemId) {
    return widget.itemRegistry.itemById(itemId)?.name ??
        AppTheme.formatDisplayId(itemId);
  }

  @override
  Widget build(BuildContext context) {
    final animal = widget.animal;
    final state = widget.state;
    final isPet = animal.isPet;
    final isHungry = state.careState == AnimalCareState.hungry;
    final canCollect =
        state.productionState == AnimalProductionState.productReady;
    final productLabel = _itemName(animal.produceItemId);
    final preferredFeedLabel = _itemName(animal.feedItemId);
    final allFeedChoices = [...widget.ownedFeedIds, ...widget.otherFoodIds];
    final collectLabel = animal.type == AnimalType.sheep
        ? 'Shear $productLabel'
        : 'Collect $productLabel';

    return SafeArea(
      child: AlertDialog(
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320, maxHeight: 420),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 16,
                      backgroundColor: CozyPalette.warmSand,
                      child: Icon(
                        Icons.pets,
                        color: CozyPalette.timberBrown,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        animal.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: CozyPalette.inkDark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: AppTheme.cozyCard(radius: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        animal.description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: CozyPalette.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Mood: ${isHungry ? 'Hungry — prefers $preferredFeedLabel' : 'Happy & cared for'}',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isHungry
                              ? CozyPalette.honeyGold
                              : CozyPalette.forestGreen,
                        ),
                      ),
                      if (animal.produces) ...[
                        const SizedBox(height: 4),
                        Text(
                          '$productLabel: ${canCollect ? 'Ready to collect!' : (state.productionState == AnimalProductionState.readyToProduce ? 'Producing soon...' : 'Feed first')}',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: canCollect
                                ? CozyPalette.forestGreen
                                : CozyPalette.inkMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  icon: const Icon(Icons.favorite_outline, size: 18),
                  onPressed: () {
                    widget.onPet();
                    widget.onClose();
                  },
                  label: Text('Pet ${animal.name}'),
                ),
                const SizedBox(height: 8),
                if (allFeedChoices.isNotEmpty) ...[
                  const Text(
                    'Select food to place:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: CozyPalette.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final id in allFeedChoices)
                        ChoiceChip(
                          label: Text(_itemName(id)),
                          selected: _selectedFeedId == id,
                          onSelected: (_) =>
                              setState(() => _selectedFeedId = id),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.grass, size: 18),
                    onPressed: _selectedFeedId != null
                        ? () {
                            widget.onFeedWithItem(_selectedFeedId!);
                            widget.onClose();
                          }
                        : null,
                    label: Text(
                      _selectedFeedId != null
                          ? 'Place ${_itemName(_selectedFeedId!)}'
                          : 'Feed ${animal.name}',
                    ),
                  ),
                ] else if (!isPet) ...[
                  OutlinedButton.icon(
                    icon: const Icon(Icons.grass, size: 18),
                    onPressed: null,
                    label: Text('Need $preferredFeedLabel (Supermarket)'),
                  ),
                ],
                if (!isPet && canCollect) ...[
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.inventory_2_outlined, size: 18),
                    onPressed: () {
                      widget.onCollect();
                      widget.onClose();
                    },
                    label: Text(collectLabel),
                  ),
                ],
                if (isPet) ...[
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    icon: Icon(
                      state.isFollowingPlayer
                          ? Icons.pause
                          : Icons.directions_walk,
                      size: 18,
                    ),
                    onPressed: () {
                      widget.onToggleFollow();
                      widget.onClose();
                    },
                    label: Text(
                      state.isFollowingPlayer ? 'Stay Here' : 'Follow Me',
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                TextButton(
                  onPressed: widget.onClose,
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
