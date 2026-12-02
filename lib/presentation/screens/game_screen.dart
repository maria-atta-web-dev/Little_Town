import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import 'package:vector_math/vector_math.dart';

import 'package:my_little_town/game/my_little_town_game.dart';
import 'package:my_little_town/game/world/game_world.dart';
import 'package:my_little_town/features/player/player_model.dart';
import 'package:my_little_town/features/farming/farming_system.dart';
import 'package:my_little_town/features/inventory/inventory.dart';
import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/economy/selling.dart';
import 'package:my_little_town/features/shop/shop.dart';
import 'package:my_little_town/features/npc/npc.dart';
import 'package:my_little_town/features/animals/animals.dart';
import 'package:my_little_town/features/crafting/crafting.dart';
import 'package:my_little_town/features/cooking/cooking.dart';
import 'package:my_little_town/core/services/service_locator.dart';
import 'package:my_little_town/features/quests/quests.dart';
import 'package:my_little_town/features/settings/settings.dart';
import 'package:my_little_town/presentation/screens/settings_screen.dart';

import 'widgets/game_hud.dart';
import 'inventory_screen/inventory_screen.dart';
import 'shop_screen/shop_screen.dart';
import 'quest_screen/quest_screen.dart';
import 'crafting_screen/crafting_screen.dart';
import 'cooking_screen/cooking_screen.dart';

/// Phase 5 game screen hosting the Flame game with NPC, animal, and
/// interaction systems.
///
/// The Flame game renders the world, player, farm plots, NPCs, and animals.
/// Flutter widgets on top provide touch controls, tool selection, and
/// feedback. Interacting with NPCs opens a dialogue dialog; interacting with
/// animals opens a care/collection dialog.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final MyLittleTownGame _game = MyLittleTownGame();

  final int _energy = 100;
  String _feedbackMessage = 'Welcome to your farm!';
  String? _dialogueNpcId;

  @override
  void initState() {
    super.initState();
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

  PersistedSettingsFeature get _settings =>
      ServiceLocator.instance.singleton<PersistedSettingsFeature>();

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
    _world.playerFeature.applyInput(input, 1 / 60);
  }

  void _onInteract() {
    final worldPos = _world.playerFeature.movementController.position;

    // Check for NPC interaction first
    final nearestNPC = _npcFeature.nearestNPC(
      worldPos,
      _world.playerFeature.config.interactionRange,
    );
    if (nearestNPC != null) {
      _openNPCInteraction(nearestNPC.id);
      return;
    }

    // Check for animal interaction
    final nearestAnimal = _nearestAnimal(worldPos);
    if (nearestAnimal != null) {
      _openAnimalInteraction(nearestAnimal.id);
      return;
    }

    // Check for shop interaction (near the shop area at the town path)
    final shopRect = const ui.Rect.fromLTWH(500, 200, 100, 60);
    final playerRect = ui.Rect.fromLTWH(worldPos.x - 8, worldPos.y - 8, 16, 16);
    if (shopRect.overlaps(playerRect) ||
        _world.playerFeature.movementController.isWithinInteractionRange(
          Vector2(550, 230),
        )) {
      _openShop();
      return;
    }

    // Default: farming interaction
    final result = _farming.harvestAt(worldPos);
    _setFeedback(_farming.messageFor(result));
    if (result == FarmingActionResult.success) {
      _world.playerFeature.useTool();
    }
  }

  AnimalComponent? _nearestAnimal(Vector2 position) {
    AnimalComponent? nearest;
    var nearestDistance = 48.0;
    for (final comp in _animals.components) {
      final dist = position.distanceTo(comp.position);
      if (dist <= nearestDistance) {
        nearestDistance = dist;
        nearest = comp;
      }
    }
    return nearest;
  }

  void _openNPCInteraction(String npcId) {
    final data = _npcFeature.npcData(npcId);
    if (data == null) return;

    _dialogueNpcId = npcId;
    _dialogue.start(npcId);

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => _NPCInteractionDialog(
        npc: data,
        dialogue: _dialogue,
        npcFeature: _npcFeature,
        inventory: _inventory,
        onGiftSelected: (itemId) {
          _giveGift(npcId, itemId);
        },
        onClose: () {
          _dialogue.end();
          _dialogueNpcId = null;
          Navigator.pop(context);
        },
      ),
    );
  }

  void _giveGift(String npcId, String itemId) {
    final result = _npcFeature.giveGift(npcId, itemId);
    if (result.success) {
      _inventory.remove(itemId, 1);
      _setFeedback(result.message);
    } else {
      _setFeedback(result.message);
    }
  }

  void _openAnimalInteraction(String animalId) {
    final state = _animals.stateFor(animalId);
    if (state == null) return;
    final data = _animals.dataFor(state.type);
    if (data == null) return;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => _AnimalInteractionDialog(
        animal: data,
        state: state,
        animalsFeature: _animals,
        inventory: _inventory,
        onFeed: () => _feedAnimal(animalId),
        onCollect: () => _collectProduct(animalId),
        onToggleFollow: () => _togglePetFollow(animalId),
        onClose: () => Navigator.pop(context),
      ),
    );
  }

  void _feedAnimal(String animalId) {
    final state = _animals.stateFor(animalId);
    if (state == null) return;
    final data = _animals.dataFor(state.type);
    if (data == null) return;

    // Check if player has the feed item
    if (!_inventory.has(data.feedItemId, 1)) {
      _setFeedback(
        "You don't have any ${data.feedItemId} to feed ${data.name}.",
      );
      return;
    }

    final result = _animals.feedAnimal(animalId, data.feedItemId);
    if (result.success) {
      _inventory.remove(data.feedItemId, 1);
      _setFeedback(result.message);
    } else {
      _setFeedback(result.message);
    }
  }

  void _collectProduct(String animalId) {
    final result = _animals.collectProduct(animalId);
    if (result.success) {
      _inventory.add(result.itemId, result.quantity);
      _setFeedback(result.message);
    } else {
      _setFeedback(result.message);
    }
  }

  void _togglePetFollow(String animalId) {
    final state = _animals.stateFor(animalId);
    if (state == null) return;
    final worldPos = _world.playerFeature.movementController.position;
    _animals.togglePetFollow(animalId, worldPos);
    final isFollowing = _animals.stateFor(animalId)?.isFollowingPlayer ?? false;
    _setFeedback(isFollowing ? 'Pet is now following you.' : 'Pet stays put.');
  }

  void _openShop() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ShopScreen(
          shop: _shop,
          inventory: _inventory,
          itemRegistry: _world.itemRegistry,
          economy: _economy,
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
  }

  void _openInventory() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => InventoryScreen(
          inventory: _inventory,
          itemRegistry: _world.itemRegistry,
          economy: _economy,
          selling: _selling,
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
  }

  void _openQuests() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QuestScreen(
          questFeature: _questFeature,
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
  }

  void _openCrafting() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CraftingScreen(
          craftingFeature: _craftingFeature,
          inventory: _inventory,
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
  }

  void _openCooking() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CookingScreen(
          cookingFeature: _cookingFeature,
          inventory: _inventory,
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
  }

  void _onSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsScreen(
          settings: _settings,
          onClose: () => Navigator.pop(context),
        ),
      ),
    );
  }

  void _onPause() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Paused'),
        content: const Text('Game is paused.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Resume'),
          ),
        ],
      ),
    );
  }

  void _onSelectHoe() {
    _farming.selectTool(ToolType.hoe);
    _setFeedback('Hoe selected. Till soil to prepare for planting.');
  }

  void _onSelectWateringCan() {
    _farming.selectTool(ToolType.wateringCan);
    _setFeedback('Watering can selected. Water planted crops.');
  }

  void _onSelectHarvest() {
    _farming.selectTool(ToolType.harvest);
    _setFeedback('Harvest tool selected. Harvest mature crops.');
  }

  void _onSelectSeed(String seedItemId) {
    _farming.selectSeed(seedItemId);
    final seed = _world.seedRegistry.seedById(seedItemId);
    _setFeedback('${seed?.name ?? 'Seeds'} selected. Plant on tilled soil.');
  }

  void _setFeedback(String message) {
    setState(() {
      _feedbackMessage = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final world = _world;
    final timeOfDay = _formatTimeOfDay(world.gameTime.secondsOfDay);
    final seedQuantities = _getSeedQuantities();

    return Stack(
      children: [
        GameWidget(game: _game),
        GameHUD(
          coins: _economy.coins,
          day: world.gameTime.day,
          timeOfDay: timeOfDay,
          energy: _energy,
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
        ),
      ],
    );
  }
}

/// Dialog shown when interacting with an NPC.
///
/// Displays the NPC's name, current dialogue line, and buttons to continue
/// the conversation, give a gift, or close the interaction.
class _NPCInteractionDialog extends StatefulWidget {
  const _NPCInteractionDialog({
    required this.npc,
    required this.dialogue,
    required this.npcFeature,
    required this.inventory,
    required this.onGiftSelected,
    required this.onClose,
  });

  final NPCData npc;
  final DialogueSystem dialogue;
  final NpcFeatureImpl npcFeature;
  final InventoryFeature inventory;
  final ValueChanged<String> onGiftSelected;
  final VoidCallback onClose;

  @override
  State<_NPCInteractionDialog> createState() => _NPCInteractionDialogState();
}

class _NPCInteractionDialogState extends State<_NPCInteractionDialog> {
  String? _selectedGiftItemId;

  @override
  Widget build(BuildContext context) {
    final friendship = widget.npcFeature.friendshipFor(widget.npc.id);
    final level = friendship.level;

    return AlertDialog(
      title: Text('${widget.npc.name} (Level $level)'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.dialogue.currentLine ?? '...'),
          const SizedBox(height: 16),
          if (widget.inventory.occupiedSlotCount > 0) ...[
            const Text(
              'Give a gift:',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 6, children: _buildGiftOptions(friendship)),
          ],
        ],
      ),
      actions: [
        if (widget.dialogue.hasMoreLines)
          TextButton(
            onPressed: () {
              setState(() {
                widget.dialogue.advance();
              });
            },
            child: const Text('Next'),
          ),
        TextButton(onPressed: widget.onClose, child: const Text('Goodbye')),
      ],
    );
  }

  List<Widget> _buildGiftOptions(NPCFriendship friendship) {
    final prefs = widget.npcFeature.registry.allNPCs
        .firstWhere((n) => n.id == widget.npc.id)
        .giftPreferences;
    final result = <Widget>[];

    for (final entry in prefs.entries) {
      final itemId = entry.key;
      final change = entry.value;
      final hasItem = widget.inventory.has(itemId, 1);
      if (!hasItem) continue;

      final item = widget.npcFeature.registry.allNPCs.expand((_) => <String>[]);
      // Look up item name from item registry via NPC feature is not available
      // here, so just show the item id.
      result.add(
        ChoiceChip(
          label: Text('$itemId (+$change)'),
          selected: _selectedGiftItemId == itemId,
          onSelected: hasItem
              ? (_) => setState(() => _selectedGiftItemId = itemId)
              : null,
        ),
      );
    }

    if (_selectedGiftItemId != null && result.isNotEmpty) {
      result.add(
        TextButton(
          onPressed: () {
            widget.onGiftSelected(_selectedGiftItemId!);
            Navigator.pop(context);
          },
          child: const Text('Give Gift'),
        ),
      );
    }

    return result;
  }
}

/// Dialog shown when interacting with an animal.
///
/// Displays the animal's name, type, care state, and buttons to feed,
/// collect product, or toggle follow (for pets).
class _AnimalInteractionDialog extends StatelessWidget {
  const _AnimalInteractionDialog({
    required this.animal,
    required this.state,
    required this.animalsFeature,
    required this.inventory,
    required this.onFeed,
    required this.onCollect,
    required this.onToggleFollow,
    required this.onClose,
  });

  final AnimalData animal;
  final AnimalState state;
  final AnimalsFeatureImpl animalsFeature;
  final InventoryFeature inventory;
  final VoidCallback onFeed;
  final VoidCallback onCollect;
  final VoidCallback onToggleFollow;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final isPet = animal.isPet;
    final isHungry = state.careState == AnimalCareState.hungry;
    final canCollect =
        state.productionState == AnimalProductionState.productReady;

    return AlertDialog(
      title: Text('${animal.name} (${animal.type})'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Care: ${state.careState} ${isHungry ? '(hungry!)' : ''}'),
          if (animal.produces)
            Text('Product: ${canCollect ? 'Ready!' : 'Not yet'}'),
          const SizedBox(height: 12),
          if (!isPet) ...[
            TextButton(
              onPressed: isHungry ? onFeed : null,
              child: const Text('Feed'),
            ),
            if (canCollect)
              TextButton(
                onPressed: onCollect,
                child: const Text('Collect Product'),
              ),
          ] else ...[
            TextButton(
              onPressed: onToggleFollow,
              child: Text(
                state.isFollowingPlayer ? 'Stop Following' : 'Follow Me',
              ),
            ),
          ],
          const SizedBox(height: 8),
          TextButton(onPressed: onClose, child: const Text('Close')),
        ],
      ),
    );
  }
}
