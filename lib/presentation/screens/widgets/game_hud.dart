import 'package:flutter/material.dart';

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
      child: Row(
        children: [
          VirtualJoystick(onDirectionChanged: onDirectionChanged),
          const Spacer(),
          ActionButtons(
            onInteract: onInteract,
            onInventory: onInventory,
            onSettings: onSettings,
            onPause: onPause,
          ),
        ],
      ),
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
}
