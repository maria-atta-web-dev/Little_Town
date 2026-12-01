import 'package:flame/components.dart';
import 'package:flame/effects.dart';

/// Camera controller contract for the game world.
///
/// Phase 1 exposes the minimal camera behaviour required by the default
/// camera implementation. Camera driven by gameplay targets (player, camera
/// focus) will be wired here in later phases.
abstract class CameraController {
  /// The underlying Flame camera component, if one has been created.
  CameraComponent? get camera;

  /// Makes the camera follow [target].
  void follow(ReadOnlyPositionProvider target);
}

/// Default camera controller backed by Flame's camera component.
class DefaultCameraController implements CameraController {
  DefaultCameraController() : _camera = CameraComponent();

  CameraComponent? _camera;

  @override
  CameraComponent? get camera => _camera;

  @override
  void follow(ReadOnlyPositionProvider target) {
    _camera ??= CameraComponent();
    _camera!.follow(target);
  }
}
