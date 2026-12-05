import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';

/// Primary touch action button and compact utility cluster for the game HUD.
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
          icon: Icons.touch_app,
          label: 'Interact',
          onPressed: onInteract,
          primary: true,
        ),
        const SizedBox(width: 10),
        _buildButton(
          icon: Icons.backpack,
          label: 'Bag',
          onPressed: onInventory,
        ),
      ],
    );
  }

  Widget _buildButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    bool primary = false,
  }) {
    final size = primary ? 64.0 : 52.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: primary
                    ? const Color(0x4D3F5E34)
                    : const Color(0x45000000),
                blurRadius: primary ? 10 : 7,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Material(
            color: primary ? CozyPalette.meadowGreen : CozyPalette.hudGlass,
            shape: CircleBorder(
              side: BorderSide(
                color: primary ? CozyPalette.cardCream : CozyPalette.hudBorder,
                width: primary ? 2.4 : 1.8,
              ),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed,
              child: SizedBox(
                width: size,
                height: size,
                child: Icon(
                  icon,
                  color: CozyPalette.cardCream,
                  size: primary ? 28 : 22,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: CozyPalette.cardCream,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            shadows: [Shadow(color: Colors.black87, blurRadius: 4)],
          ),
        ),
      ],
    );
  }
}
