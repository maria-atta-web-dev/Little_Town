import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'package:my_little_town/app/app_router.dart';
import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/core/audio/audio_manager.dart';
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

import 'bank_screen/bank_screen.dart';
import 'cooking_screen/cooking_screen.dart';
import 'crafting_screen/crafting_screen.dart';
import 'hiring_screen/hiring_screen.dart';
import 'hospital_screen/hospital_screen.dart';
import 'inventory_screen/inventory_screen.dart';
import 'market_screen/market_screen.dart';
import 'police_station_screen/police_station_screen.dart';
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
  String? _selectedAnimalFeedId;
  String? _selectedOrchardSaplingId;
  int _controlResetToken = 0;

  void _resetMovementControls() {
    _world.stopMovement();
    if (mounted) {
      setState(() => _controlResetToken++);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restoreSaveIfRequested();
    AudioManager.instance.playMusic(AudioManager.gameplayMusicTrack);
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
      _resetMovementControls();
      _saveGameState();
      AudioManager.instance.pauseMusic();
    } else if (state == AppLifecycleState.resumed) {
      AudioManager.instance.resumeMusic();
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
        case InteriorStationType.fridge:
          _openFridgeDialog();
        case InteriorStationType.sink:
          final res = _world.washAtSink();
          if (res.success) {
            AudioManager.instance.playSfx('wash');
            _saveGameState();
          }
          _setFeedback(res.message);
        case InteriorStationType.shower:
          final res = _world.takeShower();
          if (res.success) {
            AudioManager.instance.playSfx('wash');
            _saveGameState();
          }
          _setFeedback(res.message);
        case InteriorStationType.storage:
          _openStorage();
        case InteriorStationType.shopCounter:
          _openShop();
        case InteriorStationType.supermarketShelf:
          _openSupermarket(
            initialAisle: station.id == 'supermarket_shelf_left'
                ? SupermarketAisle.seeds
                : SupermarketAisle.toolsAndLand,
          );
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

    final prompt = _world.currentInteractionPrompt();
    if (prompt == null) {
      _setFeedback('Move near a door, neighbor, animal, or pond.');
      return;
    }

    switch (prompt.kind) {
      case InteractionKind.buildingDoor:
        final doorPlayerRect = ui.Rect.fromCenter(
          center: ui.Offset(worldPos.x, worldPos.y),
          width: 26,
          height: 26,
        );
        final door = _world.buildingInteriors.doorNear(doorPlayerRect);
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
        }
      case InteractionKind.npc:
        if (prompt.targetId != null) {
          _openNPCInteraction(prompt.targetId!);
        }
      case InteractionKind.animal:
        if (prompt.targetId != null) {
          _openAnimalInteraction(prompt.targetId!);
        }
      case InteractionKind.feedingStation:
        if (prompt.targetId != null) {
          final station = _animals.feedingStationFor(prompt.targetId!);
          if (station != null) {
            _openFeedingStation(station);
          }
        }
      case InteractionKind.communityGarden:
        final res = _world.waterCommunityGarden();
        if (res.success) {
          AudioManager.instance.playSfx('water');
          _saveGameState();
        }
        _setFeedback(res.message);
      case InteractionKind.parkBench:
        final res = _world.restOnParkBench();
        if (res.success) _saveGameState();
        _setFeedback(res.message);
      case InteractionKind.playground:
        final res = _world.inspectPlayground();
        _setFeedback(res.message);
      case InteractionKind.gate:
        final nearestGate = _world.nearestGate(worldPos);
        if (nearestGate != null) {
          _world.toggleEnclosureGate(nearestGate);
          _world.playerFeature.useTool(PlayerActionType.interact);
          _setFeedback(
            nearestGate.isOpen
                ? 'Opened ${nearestGate.enclosure.name} gate.'
                : 'Closed ${nearestGate.enclosure.name} gate.',
          );
        }
      case InteractionKind.storageChest:
        _world.playerFeature.useTool(PlayerActionType.interact);
        _openStorage();
      case InteractionKind.woolPacking:
        final res = _world.packWool();
        if (res.success) {
          _world.playerFeature.useTool(PlayerActionType.collect);
          _saveGameState();
        }
        _setFeedback(res.message);
      case InteractionKind.orchardTree:
        final orchardSlot = prompt.targetId != null
            ? _world.orchardManager.slots.cast<dynamic>().firstWhere(
                (s) => s.slotId == prompt.targetId,
                orElse: () => _world.orchardManager.nearestSlot(worldPos),
              )
            : _world.orchardManager.nearestSlot(worldPos);
        if (orchardSlot != null) {
          _openOrchardInteraction(orchardSlot);
        }
      case InteractionKind.marketStall:
        _openMarketStall();
      case InteractionKind.pond:
        _openFishingDialog();
      case InteractionKind.farmPlot:
        _performFarmingAction(worldPos);
      case InteractionKind.interiorStation:
        break;
    }
  }

  void _runDoorTransition(VoidCallback action) {
    if (_doorTransitioning) return;
    _resetMovementControls();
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
      final actionType = switch (tool) {
        ToolType.hoe => PlayerActionType.hoe,
        ToolType.seeds => PlayerActionType.plant,
        ToolType.wateringCan => PlayerActionType.water,
        ToolType.harvest || ToolType.none => PlayerActionType.harvest,
      };
      _world.playerFeature.useTool(actionType);
      _world.consumeEnergy(2);
      switch (tool) {
        case ToolType.hoe:
        case ToolType.seeds:
          AudioManager.instance.playSfx('hoe');
        case ToolType.wateringCan:
          AudioManager.instance.playSfx('water');
        case ToolType.harvest:
        case ToolType.none:
          AudioManager.instance.playSfx('harvest');
      }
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

  void _openFridgeDialog() {
    if (_dialogOpen) return;
    _dialogOpen = true;
    final edibleInventory = <({String id, String name, int qty, int gain})>[
      for (final slot in _inventory.slots)
        if (energyRestoreForItem(slot.itemId) > 0)
          (
            id: slot.itemId,
            name:
                _world.itemRegistry.itemById(slot.itemId)?.name ??
                AppTheme.formatDisplayId(slot.itemId),
            qty: slot.quantity,
            gain: energyRestoreForItem(slot.itemId),
          ),
    ];
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.kitchen, color: CozyPalette.forestGreen),
            SizedBox(width: 8),
            Text('Kitchen Fridge'),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320, maxHeight: 320),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Energy: ${_world.energy}% • Hunger: ${_world.hunger}%',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: CozyPalette.forestGreen,
                  ),
                ),
                const SizedBox(height: 10),
                if (edibleInventory.isEmpty)
                  const Text(
                    'No ready-to-eat dishes or fruits in your Bag. Cook at the stove or check Farm Storage!',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: CozyPalette.inkMuted,
                    ),
                  )
                else
                  for (final food in edibleInventory)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          final eatRes = _world.eatFood(food.id);
                          if (eatRes.success) _saveGameState();
                          _setFeedback(eatRes.message);
                        },
                        child: Text(
                          'Eat ${food.name} (${food.qty}) • +${food.gain}%⚡',
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _openStorage();
            },
            child: const Text('Pantry Storage'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    ).whenComplete(() => _dialogOpen = false);
  }

  Future<void> _openFarmhouseSleep() async {
    if (_dialogOpen) return;
    _dialogOpen = true;
    _resetMovementControls();
    var confirmed = false;
    try {
      confirmed =
          await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: Row(
                children: [
                  const Icon(
                    Icons.bedtime_rounded,
                    color: CozyPalette.honeyGold,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_world.farmhouseTitle)),
                ],
              ),
              content: const Text(
                'Rest until morning? Your energy will be restored to 100%, daily worker wages settle, and your progress will be saved.',
                style: TextStyle(color: CozyPalette.inkMuted, height: 1.4),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    AudioManager.instance.playClick();
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Stay Awake'),
                ),
                ElevatedButton(
                  onPressed: () {
                    AudioManager.instance.playClick();
                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Sleep & Save'),
                ),
              ],
            ),
          ) ??
          false;
    } finally {
      _dialogOpen = false;
    }
    if (!confirmed || !mounted) return;
    await _saveGameState();
    final salaryNotes = _world.sleepUntilMorning();
    AudioManager.instance.playSfx('sleep');
    await _saveGameState();
    if (!mounted) return;
    final newDay = _world.gameTime.day;
    final salaryText = salaryNotes.isEmpty
        ? ''
        : ' (${salaryNotes.join(', ')})';
    final activeMission = _world.currentObjectiveHint()?.label;
    _setFeedback('Day $newDay begins! Energy 100%$salaryText');
    _showNewDayTransitionDialog(
      newDay: newDay,
      salaryNotes: salaryNotes,
      activeMission: activeMission,
    );
  }

  void _showNewDayTransitionDialog({
    required int newDay,
    required List<String> salaryNotes,
    String? activeMission,
  }) {
    if (_dialogOpen || !mounted) return;
    _dialogOpen = true;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.wb_sunny_rounded, color: CozyPalette.honeyGold),
            const SizedBox(width: 8),
            Expanded(child: Text('Day $newDay Begins!')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Good morning, ${_world.playerName}! You rested well in your farmhouse bed.',
              style: const TextStyle(height: 1.35),
            ),
            const SizedBox(height: 10),
            const Text(
              '• Energy restored to 100%\n'
              '• Clock reset to 06:00 AM\n'
              '• Crops, orchard & village schedules updated',
              style: TextStyle(fontSize: 13, color: CozyPalette.forestGreen),
            ),
            if (activeMission != null) ...[
              const SizedBox(height: 8),
              Text(
                'Active Mission: $activeMission',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: CozyPalette.timberDark,
                ),
              ),
            ],
            if (salaryNotes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Workers: ${salaryNotes.join(', ')}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: CozyPalette.inkMuted,
                ),
              ),
            ],
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              AudioManager.instance.playClick();
              Navigator.pop(ctx);
            },
            child: const Text('Start New Day'),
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
                        _world.playerFeature.useTool(PlayerActionType.fish);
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
                        _world.playerFeature.useTool(PlayerActionType.fish);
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
      _npcFeature.startConversation(
        npcId,
        playerPosition: playerPos,
        currentGameDay: _world.gameTime.day,
      );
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
    final comp = _animals.componentFor(animalId);
    if (comp != null &&
        (comp.behaviorState == AnimalBehaviorState.idle ||
            comp.behaviorState == AnimalBehaviorState.resting)) {
      comp.triggerHappyReaction();
    }

    final compatibleIds = _animals.compatibleFeedsFor(state.type);
    final ownedFeedIds = compatibleIds
        .where((id) => _inventory.has(id, 1))
        .toList();
    final incompatibleFeedIds = _inventory.slots
        .map((s) => s.itemId)
        .where((id) {
          if (compatibleIds.contains(id)) return false;
          final def = _world.itemRegistry.itemById(id);
          if (def != null &&
              (def.category == ItemCategory.seed ||
                  def.category == ItemCategory.crop ||
                  def.category == ItemCategory.food)) {
            return true;
          }
          return id.startsWith('feed_') ||
              id == 'animal_feed' ||
              id == 'material_fiber';
        })
        .toSet()
        .toList();

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => _AnimalInteractionDialog(
        animal: data,
        state: state,
        inventory: _inventory,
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

    final compatible = _animals.compatibleFeedsFor(station.animalType);
    final ownedCompatible = <String>[
      if (_inventory.has(data.feedItemId, 1)) data.feedItemId,
      if (_inventory.has('animal_feed', 1)) 'animal_feed',
      for (final id in compatible)
        if (_inventory.has(id, 1)) id,
    ];
    if (ownedCompatible.isEmpty) {
      _setFeedback(
        'You need ${AppTheme.formatDisplayId(data.feedItemId)} or Animal Feed for ${enclosure.name}.',
      );
      return;
    }

    final feedId = ownedCompatible.first;
    final result = _world.feedEnclosureFromInventory(
      station.enclosureId,
      feedId,
    );
    if (result.success) {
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
    final result = _world.collectAnimalProduct(animalId);
    if (result.success) {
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

  Future<void> _openSupermarket({
    SupermarketAisle initialAisle = SupermarketAisle.feedAndSupplies,
  }) async {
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
          initialAisle: initialAisle,
          onExpandFarmLand: _world.expandFarmLand,
          onUpgradeHoe: () => _world.upgradeTool(ToolType.hoe),
          onUpgradeWateringCan: () => _world.upgradeTool(ToolType.wateringCan),
          canClaimSeedRelief: _world.canClaimSeedRelief,
          onClaimSeedRelief: () {
            final res = _world.claimEmergencySeedRelief();
            if (res.success) {
              _saveGameState();
            }
            return res;
          },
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
          onRestoreHunger: _world.adjustHunger,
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

  Future<void> _openBankDialog() async {
    await Navigator.push<void>(
      context,
      _cozyRoute(
        (context) => BankScreen(
          economy: _economy,
          bankCoinsProvider: () => _world.bankCoins,
          transactionsProvider: () => _world.bankTransactions,
          onDeposit: (amount) {
            final res = _world.depositToBank(amount);
            if (res.success) {
              _setFeedback(res.message);
              _saveGameState();
            }
            return res;
          },
          onWithdraw: (amount) {
            final res = _world.withdrawFromBank(amount);
            if (res.success) {
              _setFeedback(res.message);
              _saveGameState();
            }
            return res;
          },
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
    _world.notifyHud();
    _saveGameState();
  }

  Future<void> _openClinicDialog() async {
    await Navigator.push<void>(
      context,
      _cozyRoute(
        (context) => HospitalScreen(
          economy: _economy,
          energyProvider: () => _world.energy,
          onFirstAid: () {
            final res = _world.clinicFirstAid();
            if (res.success) {
              _setFeedback(res.message);
              _saveGameState();
            }
            return res;
          },
          onCheckup: () {
            final res = _world.clinicCheckup();
            if (res.success) {
              _setFeedback(res.message);
              _saveGameState();
            }
            return res;
          },
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
    _world.notifyHud();
    _saveGameState();
  }

  Future<void> _openPoliceDialog() async {
    await Navigator.push<void>(
      context,
      _cozyRoute(
        (context) => PoliceStationScreen(
          safetyStatusProvider: _world.townSafetyStatus,
          onCheckLostTools: () {
            final res = _world.claimLostFoundToolAssistance();
            if (res.success) {
              _setFeedback(res.message);
              _saveGameState();
            }
            return res;
          },
          onOpenQuests: _openQuests,
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
    _world.notifyHud();
    _saveGameState();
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
          onDishCooked: (_) {
            _world.playerFeature.useTool(PlayerActionType.cook);
            AudioManager.instance.playSfx('cook');
            _setFeedback(
              'Cooked fresh meal! Check your Bag to eat or sell it.',
            );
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
              final nearbyTargets = _dialogOpen
                  ? const <InteractionPrompt>[]
                  : world.nearbyInteractionPrompts();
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
              final animalId = prompt?.kind == InteractionKind.animal
                  ? prompt?.targetId
                  : null;
              final animalState = animalId != null
                  ? _animals.stateFor(animalId)
                  : null;
              final animalData = animalState != null
                  ? _animals.dataFor(animalState.type)
                  : null;
              final animalFeedOptions = animalState != null
                  ? [
                      for (final id in _animals.compatibleFeedsFor(
                        animalState.type,
                      ))
                        if (_inventory.has(id, 1))
                          (
                            itemId: id,
                            label:
                                _world.itemRegistry.itemById(id)?.name ??
                                AppTheme.formatDisplayId(id),
                            quantity: _inventory.quantityOf(id),
                          ),
                    ]
                  : const <({String itemId, String label, int quantity})>[];
              final orchardSlot = prompt?.kind == InteractionKind.orchardTree
                  ? _world.orchardManager.nearestSlot(
                      world.playerFeature.movementController.position,
                    )
                  : null;
              final orchardSaplingOptions =
                  orchardSlot != null && !orchardSlot.isPlanted
                  ? [
                      for (final def in _world.orchardManager.registry.all)
                        if (_inventory.has(def.saplingItemId, 1))
                          (
                            itemId: def.saplingItemId,
                            label: def.name,
                            quantity: _inventory.quantityOf(def.saplingItemId),
                          ),
                    ]
                  : const <({String itemId, String label, int quantity})>[];
              return GameHUD(
                coins: _economy.coins,
                day: world.gameTime.day,
                timeOfDay: timeOfDay,
                energy: world.energy,
                hunger: world.hunger,
                hygiene: world.hygiene,
                seasonLabel: world.seasonFeature.seasonData.name,
                weatherLabel: world.weatherFeature.weatherData.name,
                interactionLabel: prompt?.label,
                interactionKind: prompt?.kind,
                interactionEnabled: prompt?.enabled ?? true,
                interactionDisabledReason: prompt?.disabledReason,
                nearbyTargets: nearbyTargets,
                onSelectTarget: _world.selectInteractionTarget,
                controlResetToken: _controlResetToken,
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
                animalCanCollect:
                    animalState?.productionState ==
                    AnimalProductionState.productReady,
                animalIsPet: animalData?.isPet ?? false,
                animalIsFollowing: animalState?.isFollowingPlayer ?? false,
                animalFeedOptions: animalFeedOptions,
                selectedAnimalFeedId: _selectedAnimalFeedId,
                onSelectAnimalFeed: (id) {
                  setState(() {
                    _selectedAnimalFeedId = id;
                  });
                  final name =
                      _world.itemRegistry.itemById(id)?.name ??
                      AppTheme.formatDisplayId(id);
                  _setFeedback('Selected $name for feeding.');
                },
                onQuickFeedAnimal: animalId == null
                    ? null
                    : () {
                        if (animalFeedOptions.isEmpty) {
                          _openAnimalInteraction(animalId);
                          return;
                        }
                        final chosen =
                            animalFeedOptions.any(
                              (o) => o.itemId == _selectedAnimalFeedId,
                            )
                            ? _selectedAnimalFeedId!
                            : animalFeedOptions.first.itemId;
                        _feedAnimalWithItem(animalId, chosen);
                      },
                onQuickPetAnimal: animalId == null || animalData == null
                    ? null
                    : () {
                        _animals.componentFor(animalId)?.triggerHappyReaction();
                        _setFeedback('${animalData.name} is happy to see you!');
                      },
                onQuickCollectAnimal: animalId == null
                    ? null
                    : () => _collectProduct(animalId),
                onQuickTogglePetFollow: animalId == null
                    ? null
                    : () => _togglePetFollow(animalId),
                orchardIsPlanted: orchardSlot?.isPlanted ?? false,
                orchardCanWater:
                    orchardSlot != null &&
                    orchardSlot.isPlanted &&
                    !orchardSlot.isRipe &&
                    !orchardSlot.isWatered,
                orchardCanHarvest: orchardSlot?.isRipe ?? false,
                orchardSaplingOptions: orchardSaplingOptions,
                selectedOrchardSaplingId: _selectedOrchardSaplingId,
                onSelectOrchardSapling: (id) {
                  setState(() {
                    _selectedOrchardSaplingId = id;
                  });
                  final name =
                      _world.itemRegistry.itemById(id)?.name ??
                      AppTheme.formatDisplayId(id);
                  _setFeedback('Selected $name for planting.');
                },
                onQuickOrchardAction: orchardSlot == null
                    ? null
                    : () {
                        if (!orchardSlot.isPlanted &&
                            orchardSaplingOptions.isNotEmpty) {
                          final chosen =
                              orchardSaplingOptions.any(
                                (o) => o.itemId == _selectedOrchardSaplingId,
                              )
                              ? _selectedOrchardSaplingId!
                              : orchardSaplingOptions.first.itemId;
                          final res = _world.plantOrchardSapling(
                            orchardSlot,
                            chosen,
                          );
                          if (res.success) _saveGameState();
                          _setFeedback(res.message);
                        } else {
                          _openOrchardInteraction(orchardSlot);
                        }
                      },
                onExitBuilding: world.isInsideBuilding
                    ? () {
                        _runDoorTransition(() {
                          _world.exitBuilding();
                          _setFeedback('Stepped back outside.');
                        });
                      }
                    : null,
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
                    if ((widget.npc.dialogue['community'] ?? const <String>[])
                        .isNotEmpty)
                      _topicButton('Town & Work', 'community'),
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
    required this.inventory,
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
  final InventoryFeature inventory;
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

  String _productionStatusText(
    AnimalData animal,
    AnimalState state,
    String productLabel,
  ) {
    if (state.productionState == AnimalProductionState.productReady) {
      return '$productLabel: Ready to collect!';
    }
    if (state.productionState == AnimalProductionState.readyToProduce) {
      final total = animal.produceIntervalSeconds;
      final elapsed = state.secondsSinceProduced.clamp(0, total);
      final pct = total > 0 ? ((elapsed * 100) ~/ total).clamp(0, 99) : 0;
      return '$productLabel: Producing ($pct%)';
    }
    return '$productLabel: Feed first';
  }

  @override
  Widget build(BuildContext context) {
    final animal = widget.animal;
    final state = widget.state;
    final isPet = animal.isPet;
    final isHungry = state.careState == AnimalCareState.hungry;
    final isHappy = state.careState == AnimalCareState.happy;
    final canCollect =
        state.productionState == AnimalProductionState.productReady;
    final productLabel = _itemName(animal.produceItemId);
    final preferredFeedLabel = _itemName(animal.feedItemId);
    final allFeedChoices = [...widget.ownedFeedIds, ...widget.otherFoodIds];
    final collectLabel = animal.type == AnimalType.sheep
        ? 'Shear $productLabel'
        : 'Collect $productLabel';
    final moodText = isHungry
        ? 'Mood: Hungry — prefers $preferredFeedLabel'
        : (isHappy ? 'Mood: Happy & well-fed' : 'Mood: Content');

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
                        moodText,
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
                          _productionStatusText(animal, state, productLabel),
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
                          label: Text(
                            '${_itemName(id)} (${widget.inventory.quantityOf(id)})',
                          ),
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
