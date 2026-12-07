import 'package:flutter/material.dart';
import 'package:vector_math/vector_math.dart' hide Colors;

import '../../../app/app_theme.dart';
import '../../../features/player/player_model.dart';

/// A touch virtual joystick that outputs a normalized 360-degree direction and
/// resets immediately upon finger lift, touch cancellation, or dialog resets.
class VirtualJoystick extends StatefulWidget {
  const VirtualJoystick({
    super.key,
    required this.onDirectionChanged,
    this.resetToken = 0,
  });

  final ValueChanged<MovementInput> onDirectionChanged;
  final int resetToken;

  @override
  State<VirtualJoystick> createState() => _VirtualJoystickState();
}

class _VirtualJoystickState extends State<VirtualJoystick> {
  static const double _baseRadius = 50.0;
  static const double _knobRadius = 21.0;
  static const double _maxKnobOffset = 32.0;

  final Vector2 _knobOffset = Vector2.zero();
  int? _activePointer;
  bool _isPressed = false;

  @override
  void didUpdateWidget(covariant VirtualJoystick oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetToken != widget.resetToken && _isPressed) {
      _reset();
    }
  }

  @override
  void deactivate() {
    if (_isPressed || _knobOffset.length2 > 0) {
      _knobOffset.setZero();
      _activePointer = null;
      _isPressed = false;
      widget.onDirectionChanged(MovementInput(direction: Vector2.zero()));
    }
    super.deactivate();
  }

  void _updateFromLocalPosition(Offset localPosition) {
    final dx = localPosition.dx - _baseRadius;
    final dy = localPosition.dy - _baseRadius;
    _knobOffset.setValues(dx, dy);
    final dist = _knobOffset.length;
    if (dist > _maxKnobOffset && dist > 0) {
      _knobOffset.scale(_maxKnobOffset / dist);
    }

    final direction = dist > 2.0
        ? (_knobOffset / _maxKnobOffset)
        : Vector2.zero();
    setState(() => _isPressed = dist > 2.0);
    widget.onDirectionChanged(
      MovementInput(
        direction: direction,
        isRunning: dist > _maxKnobOffset * 0.85,
      ),
    );
  }

  void _reset() {
    _activePointer = null;
    if (!_isPressed && _knobOffset.length2 == 0) {
      widget.onDirectionChanged(MovementInput(direction: Vector2.zero()));
      return;
    }
    _knobOffset.setZero();
    _isPressed = false;
    setState(() {});
    widget.onDirectionChanged(MovementInput(direction: Vector2.zero()));
  }

  @override
  Widget build(BuildContext context) {
    final isRunning = _knobOffset.length > _maxKnobOffset * 0.85;
    return SizedBox(
      width: _baseRadius * 2,
      height: _baseRadius * 2,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) {
          _activePointer ??= e.pointer;
          if (_activePointer == e.pointer) {
            _updateFromLocalPosition(e.localPosition);
          }
        },
        onPointerMove: (e) {
          if (_activePointer == e.pointer) {
            _updateFromLocalPosition(e.localPosition);
          }
        },
        onPointerUp: (e) {
          if (_activePointer == null || _activePointer == e.pointer) {
            _reset();
          }
        },
        onPointerCancel: (e) {
          if (_activePointer == null || _activePointer == e.pointer) {
            _reset();
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (details) =>
              _updateFromLocalPosition(details.localPosition),
          onPanUpdate: (details) =>
              _updateFromLocalPosition(details.localPosition),
          onPanEnd: (_) => _reset(),
          onPanCancel: _reset,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: _baseRadius * 2,
                height: _baseRadius * 2,
                decoration: BoxDecoration(
                  color: CozyPalette.hudGlass,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _isPressed
                        ? CozyPalette.meadowGreen
                        : CozyPalette.hudBorder,
                    width: _isPressed ? 2.2 : 1.8,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x36000000),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
              ),
              Container(
                width: _baseRadius * 1.15,
                height: _baseRadius * 1.15,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: CozyPalette.cardCream.withValues(alpha: 0.18),
                    width: 1,
                  ),
                ),
              ),
              for (final alignment in const [
                Alignment.topCenter,
                Alignment.bottomCenter,
                Alignment.centerLeft,
                Alignment.centerRight,
              ])
                Align(
                  alignment: alignment,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: CozyPalette.cardCream.withValues(alpha: 0.35),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              Transform.translate(
                offset: Offset(_knobOffset.x, _knobOffset.y),
                child: AnimatedScale(
                  scale: _isPressed ? 0.94 : 1.0,
                  duration: const Duration(milliseconds: 60),
                  child: Container(
                    width: _knobRadius * 2,
                    height: _knobRadius * 2,
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: isRunning
                            ? const [Color(0xFFFFFFFF), Color(0xFFDCECC8)]
                            : const [CozyPalette.cardCream, Color(0xFFD6CCB6)],
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isRunning
                            ? CozyPalette.meadowGreen
                            : CozyPalette.cardCream,
                        width: 2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x45000000),
                          blurRadius: 5,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
