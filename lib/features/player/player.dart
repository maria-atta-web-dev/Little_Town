library;

import 'package:flame/components.dart';

import 'player_component.dart';
import 'player_controller.dart';
import 'player_model.dart';

/// Player feature module.
///
/// Phase 2 implements the controllable player character: movement, animation,
/// direction, and interaction range.

/// Contract of the player feature module.
abstract class PlayerFeature {
  /// The player character component, once implemented.
  Component? get playerCharacter;

  /// The player movement controller.
  PlayerMovementController get movementController;

  /// The player configuration.
  PlayerConfig get config;
}

/// Concrete implementation of [PlayerFeature].
class PlayerFeatureImpl implements PlayerFeature {
  PlayerFeatureImpl({PlayerConfig? config})
    : _config = config ?? const PlayerConfig();

  final PlayerConfig _config;

  final PlayerComponent playerComponent = PlayerComponent(
    config: const PlayerConfig(),
  );
  final PlayerMovementController _movementController = PlayerMovementController(
    config: const PlayerConfig(),
  );

  @override
  PlayerMovementController get movementController => _movementController;

  @override
  PlayerConfig get config => _config;

  @override
  Component get playerCharacter => playerComponent;

  /// Feeds movement input to both the controller and the component.
  void applyInput(MovementInput input, double dt) {
    movementController.applyInput(input, dt);
    playerComponent.position = movementController.position;
    playerComponent.updateFromInput(input);
  }

  /// Triggers the tool-use animation on the player character.
  void useTool() {
    playerComponent.useTool();
  }
}
