import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart';

import 'package:my_little_town/features/player/player_controller.dart';
import 'package:my_little_town/features/player/player_model.dart';
import 'package:my_little_town/features/farming/farm_plot.dart';

void main() {
  group('PlayerMovementController', () {
    test('moves in the input direction', () {
      final controller = PlayerMovementController(
        config: const PlayerConfig(walkSpeed: 100),
      );
      controller.applyInput(MovementInput(direction: Vector2(1, 0)), 1.0);
      expect(controller.position.x, greaterThan(0));
      expect(controller.position.y, equals(0));
    });

    test('stops when no input is given', () {
      final controller = PlayerMovementController(
        config: const PlayerConfig(walkSpeed: 100),
      );
      controller.applyInput(MovementInput(direction: Vector2(1, 0)), 1.0);
      final xAfterMove = controller.position.x;
      controller.applyInput(MovementInput(direction: Vector2.zero()), 1.0);
      expect(controller.position.x, equals(xAfterMove));
    });

    test('normalizes diagonal movement to prevent speed increase', () {
      final controller = PlayerMovementController(
        config: const PlayerConfig(walkSpeed: 100),
      );
      controller.applyInput(MovementInput(direction: Vector2(1, 1)), 1.0);
      final distance = controller.position.length;
      expect(distance, closeTo(100, 1));
    });

    test('clamps to world bounds', () {
      final controller = PlayerMovementController(
        config: const PlayerConfig(walkSpeed: 1000),
      );
      controller.worldBounds = ui.Rect.fromLTWH(0, 0, 100, 100);
      controller.applyInput(MovementInput(direction: Vector2(-1, 0)), 1.0);
      expect(controller.position.x, greaterThanOrEqualTo(8));
    });

    test('collides with solid objects', () {
      final controller = PlayerMovementController(
        config: const PlayerConfig(walkSpeed: 25),
      );
      controller.solids.add(ui.Rect.fromLTWH(10, 10, 20, 20));
      controller.position.setValues(50, 20);
      controller.applyInput(MovementInput(direction: Vector2(-1, 0)), 1.0);
      // Movement left should be blocked by the solid at x=10..30
      expect(controller.position.x, equals(50));
    });

    test('detects interaction range', () {
      final controller = PlayerMovementController(
        config: const PlayerConfig(interactionRange: 50),
      );
      controller.position.setValues(0, 0);
      expect(controller.isWithinInteractionRange(Vector2(30, 40)), isTrue);
      expect(controller.isWithinInteractionRange(Vector2(60, 0)), isFalse);
    });
  });

  group('FarmPlotComponent', () {
    test('starts in empty state', () {
      final plot = FarmPlotComponent(gridX: 0, gridY: 0, plotSize: 36);
      expect(plot.state, FarmPlotState.empty);
    });

    test('can be tilled', () {
      final plot = FarmPlotComponent(gridX: 0, gridY: 0, plotSize: 36);
      plot.till();
      expect(plot.state, FarmPlotState.tilled);
      expect(plot.isTilled, isTrue);
    });

    test('can be planted after tilling', () {
      final plot = FarmPlotComponent(gridX: 0, gridY: 0, plotSize: 36);
      final crop = CropData(
        id: 'wheat',
        name: 'Wheat',
        growthStages: 4,
        stageColors: const [],
        growTimeSeconds: 100,
        sellPrice: 10,
      );
      plot.till();
      plot.plant('wheat', crop);
      expect(plot.state, FarmPlotState.planted);
      expect(plot.cropId, 'wheat');
    });

    test('cannot plant on untilled soil', () {
      final plot = FarmPlotComponent(gridX: 0, gridY: 0, plotSize: 36);
      final crop = CropData(
        id: 'wheat',
        name: 'Wheat',
        growthStages: 4,
        stageColors: const [],
        growTimeSeconds: 100,
        sellPrice: 10,
      );
      plot.plant('wheat', crop);
      expect(plot.state, FarmPlotState.empty);
    });

    test('grows and becomes ready', () {
      final plot = FarmPlotComponent(gridX: 0, gridY: 0, plotSize: 36);
      final crop = CropData(
        id: 'wheat',
        name: 'Wheat',
        growthStages: 4,
        stageColors: const [],
        growTimeSeconds: 40,
        sellPrice: 10,
      );
      plot.till();
      plot.plant('wheat', crop);
      expect(plot.state, FarmPlotState.planted);

      final becameReady = plot.advanceGrowth(40, crop);
      expect(plot.state, FarmPlotState.ready);
      expect(plot.isReady, isTrue);
      expect(becameReady, isTrue);
    });

    test('harvest returns crop id and resets plot', () {
      final plot = FarmPlotComponent(gridX: 0, gridY: 0, plotSize: 36);
      final crop = CropData(
        id: 'wheat',
        name: 'Wheat',
        growthStages: 4,
        stageColors: const [],
        growTimeSeconds: 40,
        sellPrice: 10,
      );
      plot.till();
      plot.plant('wheat', crop);
      plot.advanceGrowth(40, crop);

      final harvested = plot.harvest();
      expect(harvested, 'wheat');
      expect(plot.state, FarmPlotState.tilled);
      expect(plot.isReady, isFalse);
    });
  });
}
