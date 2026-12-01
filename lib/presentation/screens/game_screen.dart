import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flame/game.dart';

import 'package:my_little_town/game/my_little_town_game.dart';
import 'package:my_little_town/game/world/game_world.dart';
import 'package:my_little_town/features/player/player_model.dart';
import 'package:my_little_town/features/farming/farming_system.dart';
import 'package:my_little_town/features/inventory/inventory.dart';
import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/economy/selling.dart';
import 'package:my_little_town/features/shop/shop.dart';

import 'widgets/game_hud.dart';
import 'inventory_screen/inventory_screen.dart';
import 'shop_screen/shop_screen.dart';

/// Phase 4 game screen hosting the Flame game with farming HUD.
///
/// The Flame game renders the world, player, and farm plots. Flutter widgets
/// on top provide touch controls (joystick), tool selection, seed selection,
/// and feedback messages. Input from the HUD is routed to the game world's
/// farming system and player movement controller.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final MyLittleTownGame _game = MyLittleTownGame();

  final int _energy = 100;
  String _feedbackMessage = 'Welcome to your farm!';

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

  void _onSettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Settings'),
        content: const Text('Settings screen coming in a later phase.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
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
        ),
      ],
    );
  }
}
