import 'package:flutter/material.dart';

/// A row of circular action buttons for the game HUD.
///
/// Buttons that map to features not yet implemented in this phase are
/// marked as planned and show a disabled state.
class ActionButtons extends StatelessWidget {
  const ActionButtons({
    super.key,
    required this.onInteract,
    required this.onInventory,
    required this.onSettings,
    required this.onPause,
  });

  final VoidCallback onInteract;
  final VoidCallback onInventory;
  final VoidCallback onSettings;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildButton(
          icon: Icons.handyman,
          label: 'Interact',
          onPressed: onInteract,
        ),
        const SizedBox(width: 12),
        _buildButton(
          icon: Icons.inventory,
          label: 'Inventory',
          onPressed: onInventory,
          planned: true,
        ),
        const SizedBox(width: 12),
        _buildButton(
          icon: Icons.settings,
          label: 'Settings',
          onPressed: onSettings,
        ),
        const SizedBox(width: 12),
        _buildButton(icon: Icons.pause, label: 'Pause', onPressed: onPause),
      ],
    );
  }

  Widget _buildButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    bool planned = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: planned
                ? Colors.grey.withValues(alpha: 0.3)
                : Colors.black.withValues(alpha: 0.4),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.5),
              width: 2,
            ),
          ),
          child: IconButton(
            icon: Icon(icon, color: Colors.white, size: 24),
            onPressed: planned ? null : onPressed,
            tooltip: planned ? 'Coming soon' : label,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
