import 'package:flutter/material.dart';
import 'package:vector_math/vector_math.dart' hide Colors;

import '../../../features/player/player_model.dart';

/// A touch virtual joystick that outputs a normalized movement direction.
///
/// The joystick consists of a fixed base and a movable knob. Dragging the
/// knob within the base produces a direction vector used to move the player.
class VirtualJoystick extends StatefulWidget {
  const VirtualJoystick({super.key, required this.onDirectionChanged});

  /// Called whenever the joystick direction changes.
  final ValueChanged<MovementInput> onDirectionChanged;

  @override
  State<VirtualJoystick> createState() => _VirtualJoystickState();
}

class _VirtualJoystickState extends State<VirtualJoystick> {
  static const double _baseRadius = 48.0;
  static const double _knobRadius = 20.0;
  static const double _maxKnobOffset = 32.0;

  final Vector2 _knobOffset = Vector2.zero();

  void _onPanUpdate(DragUpdateDetails details) {
    _knobOffset.setValues(
      details.localPosition.dx - _baseRadius,
      details.localPosition.dy - _baseRadius,
    );
    _knobOffset.clampScalar(0, _maxKnobOffset);

    final direction = _knobOffset / _maxKnobOffset;
    widget.onDirectionChanged(MovementInput(direction: direction));
  }

  void _onPanEnd(DragEndDetails details) {
    _knobOffset.setZero();
    widget.onDirectionChanged(MovementInput(direction: Vector2.zero()));
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _baseRadius * 2,
      height: _baseRadius * 2,
      child: GestureDetector(
        onPanUpdate: _onPanUpdate,
        onPanEnd: _onPanEnd,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: _baseRadius * 2,
              height: _baseRadius * 2,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
              ),
            ),
            Transform.translate(
              offset: Offset(_knobOffset.x, _knobOffset.y),
              child: Container(
                width: _knobRadius * 2,
                height: _knobRadius * 2,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.6),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
