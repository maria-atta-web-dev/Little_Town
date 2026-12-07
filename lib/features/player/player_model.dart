import 'package:vector_math/vector_math.dart';

/// Player animation states for the player character.
enum PlayerAnimationState {
  /// Character is standing still.
  idle,

  /// Character is walking.
  walking,

  /// Character is running.
  running,

  /// Character is performing a gameplay action or using a tool.
  toolUse,
}

/// Specific gameplay action rendered during [PlayerAnimationState.toolUse].
enum PlayerActionType {
  hoe,
  plant,
  water,
  harvest,
  feed,
  collect,
  fish,
  eat,
  cook,
  wash,
  interact,
}

/// Cardinal facing directions for the player character.
enum PlayerDirection { down, up, left, right }

/// Configuration for the player character's movement and animation.
class PlayerConfig {
  const PlayerConfig({
    this.walkSpeed = 66.0,
    this.runSpeed = 110.0,
    this.animationSpeed = 0.16,
    this.pixelSize = 3.0,
    this.interactionRange = 48.0,
  });

  /// Walking speed in logical pixels per second.
  final double walkSpeed;

  /// Running speed in logical pixels per second.
  final double runSpeed;

  /// Seconds per animation frame.
  final double animationSpeed;

  /// Size of each pixel block in procedural artwork.
  final double pixelSize;

  /// Distance within which interaction is allowed.
  final double interactionRange;
}

/// Current movement input state reported by the touch controls.
class MovementInput {
  const MovementInput({this.direction, this.isRunning = false});

  /// Normalized movement direction (-1 to 1 on each axis).
  final Vector2? direction;

  /// Whether the player is requesting a run.
  final bool isRunning;

  /// Whether there is any movement input.
  bool get isMoving => direction != null && direction!.length > 0;
}
