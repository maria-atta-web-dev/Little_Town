import 'package:flutter/material.dart';

import '../../../features/farming/farming_system.dart';
import '../../../features/inventory/item.dart';
import '../../../features/player/player_model.dart';
import 'virtual_joystick.dart';
import 'action_buttons.dart';

/// Main in-game heads-up display.
///
/// Shows currency, day/time, energy, movement joystick, and action buttons.
/// Buttons mapped to features not yet implemented in this phase are shown as
/// planned/disabled.
class GameHUD extends StatelessWidget {
  const GameHUD({
    super.key,
    required this.coins,
    required this.day,
    required this.timeOfDay,
    required this.energy,
    required this.onDirectionChanged,
    required this.onInteract,
    required this.onInventory,
    required this.onSettings,
    required this.onPause,
    required this.onQuests,
    required this.onCrafting,
    required this.onCooking,
    required this.onSelectHoe,
    required this.onSelectWateringCan,
    required this.onSelectHarvest,
    required this.onSelectSeed,
    required this.selectedTool,
    required this.seedQuantities,
    required this.feedbackMessage,
  });

  /// Current coin balance.
  final int coins;

  /// Current in-game day.
  final int day;

  /// Formatted time of day string (e.g. "06:00").
  final String timeOfDay;

  /// Current energy level (0-100).
  final int energy;

  /// Called when the joystick direction changes.
  final ValueChanged<MovementInput> onDirectionChanged;

  final VoidCallback onInteract;
  final VoidCallback onInventory;
  final VoidCallback onSettings;
  final VoidCallback onPause;

  /// Open the quest journal.
  final VoidCallback onQuests;

  /// Open the crafting screen.
  final VoidCallback onCrafting;

  /// Open the cooking screen.
  final VoidCallback onCooking;

  /// Select the hoe tool.
  final VoidCallback onSelectHoe;

  /// Select the watering can tool.
  final VoidCallback onSelectWateringCan;

  /// Select the harvest tool.
  final VoidCallback onSelectHarvest;

  /// Select seeds for planting ([seedItemId]).
  final ValueChanged<String> onSelectSeed;

  /// Currently selected tool.
  final SelectedTool selectedTool;

  /// Seed item id -> quantity map.
  final Map<String, int> seedQuantities;

  /// Current feedback message to display.
  final String feedbackMessage;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          _buildTopBar(context),
          const Spacer(),
          _buildBottomBar(context),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _buildStatChip(
            icon: Icons.access_time,
            label: 'Day $day  •  $timeOfDay',
          ),
          const Spacer(),
          _buildStatChip(
            icon: Icons.monetization_on,
            label: '$coins',
            color: Colors.amber,
          ),
          const SizedBox(width: 12),
          _buildStatChip(
            icon: Icons.bolt,
            label: '$energy%',
            color: Colors.lightBlue,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildFeedbackBar(),
          const SizedBox(height: 8),
          _buildToolBar(),
          const SizedBox(height: 8),
          Row(
            children: [
              VirtualJoystick(onDirectionChanged: onDirectionChanged),
              const Spacer(),
              ActionButtons(
                onInteract: onInteract,
                onInventory: onInventory,
                onSettings: onSettings,
                onPause: onPause,
              ),
              const SizedBox(width: 8),
              _buildIconButton(Icons.list, onQuests, 'Quests'),
              _buildIconButton(Icons.build, onCrafting, 'Craft'),
              _buildIconButton(Icons.restaurant, onCooking, 'Cook'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: Text(
        feedbackMessage.isNotEmpty ? feedbackMessage : 'Ready',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildToolBar() {
    final hasSeeds =
        selectedTool.type == ToolType.seeds && selectedTool.seedItemId != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildToolButton(
              icon: Icons.create,
              label: 'Hoe',
              selected: selectedTool.type == ToolType.hoe,
              onPressed: onSelectHoe,
            ),
            const SizedBox(width: 6),
            _buildToolButton(
              icon: Icons.water_drop,
              label: 'Water',
              selected: selectedTool.type == ToolType.wateringCan,
              onPressed: onSelectWateringCan,
            ),
            const SizedBox(width: 6),
            _buildToolButton(
              icon: Icons.grass,
              label: 'Seeds',
              selected: selectedTool.type == ToolType.seeds,
              onPressed: _onSeedsPressed,
            ),
            const SizedBox(width: 6),
            _buildToolButton(
              icon: Icons.agriculture,
              label: 'Harvest',
              selected: selectedTool.type == ToolType.harvest,
              onPressed: onSelectHarvest,
            ),
          ],
        ),
        if (hasSeeds) _buildSeedSelector(),
      ],
    );
  }

  void _onSeedsPressed() {
    if (selectedTool.type == ToolType.seeds &&
        selectedTool.seedItemId != null) {
      onSelectSeed(selectedTool.seedItemId!);
    }
  }

  Widget _buildSeedSelector() {
    final seedId = selectedTool.seedItemId ?? '';
    final quantity = seedQuantities[seedId] ?? 0;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.grass, color: Colors.green, size: 16),
            const SizedBox(width: 6),
            Text(
              'Seeds: $quantity',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolButton({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onPressed,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: selected
                ? Colors.green.withValues(alpha: 0.8)
                : Colors.black.withValues(alpha: 0.4),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.5),
              width: 2,
            ),
          ),
          child: IconButton(
            icon: Icon(icon, color: Colors.white, size: 20),
            onPressed: onPressed,
            tooltip: label,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: selected ? Colors.green : Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildStatChip({
    required IconData icon,
    required String label,
    Color color = Colors.white,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconButton(IconData icon, VoidCallback onPressed, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(icon, size: 20, color: Colors.white),
          onPressed: onPressed,
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(6),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 10),
        ),
      ],
    );
  }
}
