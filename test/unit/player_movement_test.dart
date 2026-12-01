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
    final crop = CropData(
      id: 'turnip',
      name: 'Turnip',
      seedItemId: 'seed_turnip',
      harvestItemId: 'turnip',
      growthStages: 4,
      stageColors: const [
        ui.Color(0xFF8BC34A),
        ui.Color(0xFF689F38),
        ui.Color(0xFF33691E),
        ui.Color(0xFFE57373),
      ],
      growTimeSeconds: 40,
      sellPrice: 15,
    );

    test('starts in empty state', () {
      final plot = FarmPlotComponent(
        plotId: 'plot_0_0',
        gridX: 0,
        gridY: 0,
        plotSize: 36,
      );
      expect(plot.state, FarmPlotState.empty);
    });

    test('can be tilled', () {
      final plot = FarmPlotComponent(
        plotId: 'plot_0_1',
        gridX: 0,
        gridY: 1,
        plotSize: 36,
      );
      plot.till();
      expect(plot.state, FarmPlotState.tilled);
      expect(plot.isTilled, isTrue);
    });

    test('can be planted after tilling', () {
      final plot = FarmPlotComponent(
        plotId: 'plot_0_2',
        gridX: 0,
        gridY: 2,
        plotSize: 36,
      );
      plot.till();
      plot.plant('turnip', crop);
      expect(plot.state, FarmPlotState.planted);
      expect(plot.cropId, 'turnip');
    });

    test('cannot plant on untilled soil', () {
      final plot = FarmPlotComponent(
        plotId: 'plot_0_3',
        gridX: 0,
        gridY: 3,
        plotSize: 36,
      );
      plot.plant('turnip', crop);
      expect(plot.state, FarmPlotState.empty);
    });

    test('can be watered when planted', () {
      final plot = FarmPlotComponent(
        plotId: 'plot_1_0',
        gridX: 1,
        gridY: 0,
        plotSize: 36,
      );
      plot.till();
      plot.plant('turnip', crop);
      plot.water();
      expect(plot.isWatered, isTrue);
      expect(plot.state, FarmPlotState.plantedWatered);
    });

    test('cannot water empty plot', () {
      final plot = FarmPlotComponent(
        plotId: 'plot_1_1',
        gridX: 1,
        gridY: 1,
        plotSize: 36,
      );
      plot.water();
      expect(plot.isWatered, isFalse);
    });

    test('cannot water already watered plot', () {
      final plot = FarmPlotComponent(
        plotId: 'plot_1_2',
        gridX: 1,
        gridY: 2,
        plotSize: 36,
      );
      plot.till();
      plot.plant('turnip', crop);
      plot.water();
      plot.water();
      expect(plot.isWatered, isTrue);
    });

    test('grows and becomes ready', () {
      final plot = FarmPlotComponent(
        plotId: 'plot_1_3',
        gridX: 1,
        gridY: 3,
        plotSize: 36,
      );
      plot.till();
      plot.plant('turnip', crop);
      expect(plot.state, FarmPlotState.planted);

      final becameReady = plot.advanceGrowth(40, crop);
      expect(plot.state, FarmPlotState.ready);
      expect(plot.isReady, isTrue);
      expect(becameReady, isTrue);
    });

    test('harvest returns crop id and resets plot', () {
      final plot = FarmPlotComponent(
        plotId: 'plot_2_0',
        gridX: 2,
        gridY: 0,
        plotSize: 36,
      );
      plot.till();
      plot.plant('turnip', crop);
      plot.advanceGrowth(40, crop);

      final harvested = plot.harvest();
      expect(harvested, 'turnip');
      expect(plot.state, FarmPlotState.tilled);
      expect(plot.isReady, isFalse);
    });

    test('serializes and deserializes correctly', () {
      final plot = FarmPlotComponent(
        plotId: 'plot_2_1',
        gridX: 2,
        gridY: 1,
        plotSize: 36,
      );
      plot.till();
      plot.plant('turnip', crop);
      plot.advanceGrowth(20, crop);
      plot.water();

      final json = plot.toJson();
      expect(json['plotId'], 'plot_2_1');
      expect(json['cropId'], 'turnip');
      expect(json['isWatered'], 1);

      final plot2 = FarmPlotComponent(
        plotId: 'plot_2_2',
        gridX: 2,
        gridY: 2,
        plotSize: 36,
      );
      plot2.fromJson(json);
      expect(plot2.state, plot.state);
      expect(plot2.cropId, 'turnip');
      expect(plot2.isWatered, true);
      expect(plot2.growthStage, plot.growthStage);
    });
  });

  group('FarmPlotGrid', () {
    test('creates grid with correct number of plots', () {
      final grid = FarmPlotGrid(
        columns: 3,
        rows: 2,
        plotSize: 36.0,
        spacing: 8.0,
      );
      grid.createGrid(const ui.Offset(60, 480));
      expect(grid.plots.length, 6);
    });

    test('plotAt returns null for out of range', () {
      final grid = FarmPlotGrid(
        columns: 3,
        rows: 2,
        plotSize: 36.0,
        spacing: 8.0,
      );
      grid.createGrid(const ui.Offset(60, 480));
      expect(grid.plotAt(-1, 0), isNull);
      expect(grid.plotAt(3, 0), isNull);
      expect(grid.plotAt(0, 2), isNull);
    });

    test('plotById finds plot by id', () {
      final grid = FarmPlotGrid(
        columns: 3,
        rows: 2,
        plotSize: 36.0,
        spacing: 8.0,
      );
      grid.createGrid(const ui.Offset(60, 480));
      expect(grid.plotById('plot_0_0'), isNotNull);
      expect(grid.plotById('plot_2_1'), isNotNull);
      expect(grid.plotById('nonexistent'), isNull);
    });

    test('serializes and deserializes all plots', () {
      final crop = CropData(
        id: 'turnip',
        name: 'Turnip',
        seedItemId: 'seed_turnip',
        harvestItemId: 'turnip',
        growthStages: 4,
        stageColors: const [],
        growTimeSeconds: 40,
        sellPrice: 15,
      );
      final grid = FarmPlotGrid(
        columns: 2,
        rows: 2,
        plotSize: 36.0,
        spacing: 8.0,
      );
      grid.createGrid(const ui.Offset(60, 480));

      grid.plots[0].till();
      grid.plots[0].plant('turnip', crop);
      grid.plots[0].advanceGrowth(40, crop);

      final json = grid.toJson();
      expect(json.length, 4);

      final grid2 = FarmPlotGrid(
        columns: 2,
        rows: 2,
        plotSize: 36.0,
        spacing: 8.0,
      );
      grid2.createGrid(const ui.Offset(60, 480));
      grid2.fromJson(json);

      expect(grid2.plotById('plot_0_0')!.state, FarmPlotState.ready);
      expect(grid2.plotById('plot_0_1')!.state, FarmPlotState.empty);
    });
  });
}
