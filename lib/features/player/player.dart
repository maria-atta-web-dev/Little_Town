library;

import 'package:flame/components.dart';

import 'package:my_little_town/features/character_customization/character_appearance.dart';

import 'player_component.dart';
import 'player_controller.dart';
import 'player_model.dart';

export 'character_renderer.dart';
export 'player_component.dart';
export 'player_controller.dart';
export 'player_model.dart';

/// Contract of the player feature module.
abstract class PlayerFeature {
  Component? get playerCharacter;
  PlayerMovementController get movementController;
  PlayerConfig get config;
  CharacterAppearance? get characterAppearance;
}

/// Concrete implementation of [PlayerFeature].
class PlayerFeatureImpl implements PlayerFeature {
  PlayerFeatureImpl({
    PlayerConfig? config,
    CharacterAppearance? characterAppearance,
  }) : _config = config ?? const PlayerConfig(),
       _characterAppearance = characterAppearance {
    playerComponent = PlayerComponent(
      config: _config,
      characterAppearance: characterAppearance,
    );
    _movementController = PlayerMovementController(config: _config);
  }

  final PlayerConfig _config;
  CharacterAppearance? _characterAppearance;

  late final PlayerComponent playerComponent;
  late final PlayerMovementController _movementController;

  @override
  PlayerMovementController get movementController => _movementController;

  @override
  PlayerConfig get config => _config;

  @override
  CharacterAppearance? get characterAppearance => _characterAppearance;

  @override
  Component get playerCharacter => playerComponent;

  /// Updates the player character's appearance on the live component.
  void setAppearance(CharacterAppearance? appearance) {
    _characterAppearance = appearance;
    playerComponent.characterAppearance = appearance;
  }

  /// Syncs the player component's rendered position to the controller position.
  void syncPosition() {
    playerComponent.position.setFrom(_movementController.position);
  }

  /// Feeds movement input to both the controller and the component.
  void applyInput(MovementInput input, double dt) {
    movementController.applyInput(input, dt);
    syncPosition();
    playerComponent.updateFromInput(input);
  }

  /// Smoothly slows the player to a stop when input is released.
  void decelerate(double dt) {
    movementController.decelerate(dt);
    syncPosition();
  }

  /// Triggers the contextual gameplay action animation on the player character.
  void useTool([PlayerActionType action = PlayerActionType.hoe]) {
    playerComponent.useTool(action);
  }
}
