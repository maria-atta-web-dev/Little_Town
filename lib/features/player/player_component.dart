import 'dart:ui' as ui;

import 'package:flame/components.dart';

import 'package:my_little_town/features/character_customization/character_appearance.dart';

import 'character_renderer.dart';
import 'player_model.dart';

/// Procedurally drawn stylized 2.5D player character component.
///
/// Renders layered character artwork (skin, body preset, hair style/color,
/// face shape, expressive eyes, eyebrows, outfit, and accessory) via
/// [StylizedCharacterRenderer] with smooth idle, walking, running, and
/// contextual action animations in four cardinal directions.
class PlayerComponent extends PositionComponent {
  PlayerComponent({required this._config, this.characterAppearance})
    : super(size: Vector2(26, 32), anchor: Anchor.center);

  final PlayerConfig _config;

  /// Customized character appearance. When null, default appearance is used.
  CharacterAppearance? characterAppearance;

  PlayerAnimationState _state = PlayerAnimationState.idle;
  PlayerDirection _direction = PlayerDirection.down;
  PlayerActionType _actionType = PlayerActionType.hoe;

  double _animationTimer = 0.0;
  double _toolUseTimer = 0.0;

  /// Current animation state.
  PlayerAnimationState get state => _state;

  /// Current facing direction.
  PlayerDirection get direction => _direction;

  /// Current gameplay action rendered when [state] is [PlayerAnimationState.toolUse].
  PlayerActionType get actionType => _actionType;

  /// Sets the animation state and direction from movement input.
  void updateFromInput(MovementInput input) {
    _direction = _directionFromVector(input.direction);
    if (_state == PlayerAnimationState.toolUse && !input.isMoving) {
      return;
    }
    if (!input.isMoving) {
      _state = PlayerAnimationState.idle;
    } else if (input.isRunning || (input.direction?.length ?? 0.0) > 0.85) {
      _state = PlayerAnimationState.running;
    } else {
      _state = PlayerAnimationState.walking;
    }
  }

  /// Begins the tool or gameplay action animation for [action].
  void useTool([PlayerActionType action = PlayerActionType.hoe]) {
    _actionType = action;
    _state = PlayerAnimationState.toolUse;
    _toolUseTimer = 0.0;
  }

  PlayerDirection _directionFromVector(Vector2? v) {
    if (v == null || v.length < 0.2) {
      return _direction;
    }
    final absX = v.x.abs();
    final absY = v.y.abs();
    if (absY > absX) {
      return v.y > 0 ? PlayerDirection.down : PlayerDirection.up;
    }
    return v.x > 0 ? PlayerDirection.right : PlayerDirection.left;
  }

  @override
  void update(double dt) {
    super.update(dt);
    priority = position.y.toInt();

    if (_state == PlayerAnimationState.toolUse) {
      _toolUseTimer += dt;
      if (_toolUseTimer >= _config.animationSpeed * 2.5) {
        _state = PlayerAnimationState.idle;
        _toolUseTimer = 0.0;
      }
    } else {
      _animationTimer += dt;
      _toolUseTimer = 0.0;
    }
  }

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final duration = _config.animationSpeed * 2.5;
    final progress = duration > 0
        ? (_toolUseTimer / duration).clamp(0.0, 1.0)
        : 0.0;

    StylizedCharacterRenderer.renderCharacter(
      canvas: canvas,
      cx: size.x / 2,
      baseY: size.y - 1.0,
      unit: _config.pixelSize,
      appearance: characterAppearance,
      direction: _direction,
      state: _state,
      animationTimer: _animationTimer,
      toolProgress: progress,
      actionType: _actionType,
    );
  }
}
