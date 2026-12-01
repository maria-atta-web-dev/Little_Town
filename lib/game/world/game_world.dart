import 'dart:ui' as ui;

import 'package:flame/components.dart';

import '../../features/farming/environment.dart';
import '../../features/farming/farm_plot.dart';
import '../../features/player/player.dart';
import '../camera/camera_controller.dart';
import '../rendering/world_renderer.dart';
import '../systems/game_time_system.dart';

/// Root world container of the game scene.
///
/// Phase 2 owns the player character, farm environment, camera, and time
/// system. Gameplay entities are added here and updated each frame.
class GameWorld extends World {
  GameWorld({GameTime? time}) : _time = time ?? const GameTime() {
    add(WorldRenderer(timeProvider: () => _time));
    add(_environmentManager);
    add(_farmPlotGrid);
    add(_playerFeature.playerComponent);
  }

  final GameTime _time;
  final DefaultCameraController _cameraController = DefaultCameraController();
  final EnvironmentManager _environmentManager = EnvironmentManager();
  final FarmPlotGrid _farmPlotGrid = FarmPlotGrid(
    columns: 6,
    rows: 4,
    plotSize: 36.0,
    spacing: 8.0,
  );
  final PlayerFeatureImpl _playerFeature = PlayerFeatureImpl();

  GameTime get gameTime => _time;

  DefaultCameraController get cameraController => _cameraController;

  PlayerFeatureImpl get playerFeature => _playerFeature;

  EnvironmentManager get environmentManager => _environmentManager;

  FarmPlotGrid get farmPlotGrid => _farmPlotGrid;

  /// Initializes the world content: camera, environment, farm plots, player.
  void initialize() {
    _cameraController.setWorldBounds(const ui.Rect.fromLTWH(0, 0, 900, 700));
    _environmentManager.initializeStartingFarm();

    _farmPlotGrid.createGrid(const ui.Offset(60, 480));

    // Register plot solids with the movement controller
    final solids = <ui.Rect>[];
    solids.addAll(_environmentManager.solidHitboxes);
    solids.addAll(_farmPlotGrid.solidHitboxes);
    _playerFeature.movementController.solids
      ..clear()
      ..addAll(solids);
    _playerFeature.movementController.worldBounds = const ui.Rect.fromLTWH(
      0,
      0,
      900,
      700,
    );
    _playerFeature.movementController.setSize(16, 16);
    _playerFeature.movementController.position.setValues(300, 400);

    _cameraController.follow(_playerFeature.playerComponent);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _environmentManager.updateAnimation(dt);
    _cameraController.update(dt);
  }
}
