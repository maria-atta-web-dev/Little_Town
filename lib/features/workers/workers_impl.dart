import 'dart:math';
import 'dart:ui' as ui;

import 'package:my_little_town/features/animals/animals.dart';
import 'package:my_little_town/features/economy/economy.dart';
import 'package:my_little_town/features/farming/crop_definitions.dart';
import 'package:my_little_town/features/farming/farm_plot.dart';
import 'package:my_little_town/features/inventory/inventory.dart';
import 'package:my_little_town/features/storage/storage.dart';
import 'package:vector_math/vector_math.dart';

import 'worker_component.dart';
import 'worker_data.dart';

/// Contract for hiring, managing, paying, and simulating farm workers.
abstract class WorkersFeature {
  List<WorkerCatalogEntry> get catalog;
  List<HiredWorker> get hiredWorkers;
  List<WorkerComponent> get components;

  HiredWorker? workerById(String id);
  ({bool success, String message}) hireWorker(
    WorkerCatalogEntry entry,
    EconomyFeature economy,
    int farmStage,
  );
  void togglePause(String workerId);
  void reassignZone(String workerId, String zone);
  bool dismissWorker(String workerId);
  ({bool success, String message}) payAndResume(
    String workerId,
    EconomyFeature economy,
  );
  List<String> processDailySalaries(EconomyFeature economy);
  void updateWorkers(
    double dt, {
    required FarmPlotGrid farmPlotGrid,
    required CropRegistry cropRegistry,
    required AnimalsFeatureImpl animalsFeature,
    required FarmStorageFeature storage,
    required InventoryFeature inventory,
  });
  List<Map<String, dynamic>> toJson();
  void fromJson(List<Map<String, dynamic>> json);
}

/// Concrete implementation of [WorkersFeature].
class WorkersFeatureImpl implements WorkersFeature {
  WorkersFeatureImpl() : _catalog = createDefaultWorkerCatalog();

  final List<WorkerCatalogEntry> _catalog;
  final List<HiredWorker> _workers = <HiredWorker>[];
  final Map<String, WorkerComponent> _components = <String, WorkerComponent>{};
  final Map<String, double> _workTimers = <String, double>{};
  final Random _random = Random();

  List<ui.Rect> _solids = const <ui.Rect>[];
  ui.Rect? _worldBounds;

  @override
  List<WorkerCatalogEntry> get catalog => List.unmodifiable(_catalog);

  @override
  List<HiredWorker> get hiredWorkers => List.unmodifiable(_workers);

  @override
  List<WorkerComponent> get components => List.unmodifiable(_components.values);

  @override
  HiredWorker? workerById(String id) {
    for (final w in _workers) {
      if (w.id == id) return w;
    }
    return null;
  }

  WorkerCatalogEntry? catalogEntryFor(String id) {
    for (final c in _catalog) {
      if (c.id == id) return c;
    }
    return null;
  }

  void setNavigationConstraints({
    required List<ui.Rect> solids,
    ui.Rect? worldBounds,
  }) {
    _solids = solids;
    _worldBounds = worldBounds;
    for (final comp in _components.values) {
      comp.setNavigationConstraints(solids: solids, worldBounds: worldBounds);
    }
  }

  Vector2 workPostForZone(String zone) {
    return switch (zone) {
      'crop_field' => Vector2(252, 434),
      'enclosure_chicken' => Vector2(346, 458),
      'enclosure_sheep' => Vector2(346, 586),
      'enclosure_cow' => Vector2(346, 714),
      'enclosure_duck' => Vector2(346, 840),
      'enclosure_goat' => Vector2(338, 730),
      'enclosure_rabbit' => Vector2(338, 846),
      'fishing_pond' => Vector2(530, 466),
      'farm_hub' => Vector2(292, 340),
      _ => Vector2(310, 380),
    };
  }

  @override
  ({bool success, String message}) hireWorker(
    WorkerCatalogEntry entry,
    EconomyFeature economy,
    int farmStage,
  ) {
    if (workerById(entry.id) != null) {
      return (success: false, message: '${entry.name} is already hired.');
    }
    if (farmStage < entry.requiredFarmStage) {
      return (
        success: false,
        message: 'Requires Farm Stage ${entry.requiredFarmStage}.',
      );
    }
    if (!economy.canAfford(entry.hireCost)) {
      return (
        success: false,
        message: 'Need ${entry.hireCost} coins to hire ${entry.name}.',
      );
    }

    economy.removeCoins(entry.hireCost);
    final post = workPostForZone(entry.defaultZone);
    final worker = HiredWorker(
      id: entry.id,
      name: entry.name,
      profession: entry.profession,
      assignedZone: entry.defaultZone,
      dailySalary: entry.dailySalary,
      positionX: post.x,
      positionY: post.y,
    );
    _workers.add(worker);
    _workTimers[worker.id] = 0.0;
    _spawnComponent(worker, entry);
    return (success: true, message: 'Hired ${entry.name} (${entry.title})!');
  }

  void _spawnComponent(HiredWorker worker, WorkerCatalogEntry entry) {
    final comp = WorkerComponent(catalog: entry, worker: worker)
      ..setNavigationConstraints(solids: _solids, worldBounds: _worldBounds)
      ..setTarget(workPostForZone(worker.assignedZone));
    _components[worker.id] = comp;
  }

  @override
  void togglePause(String workerId) {
    final idx = _workers.indexWhere((w) => w.id == workerId);
    if (idx < 0) return;
    final current = _workers[idx];
    if (current.pausedForUnpaidSalary) return;
    final updated = current.copyWith(isPaused: !current.isPaused);
    _workers[idx] = updated;
    _components[workerId]?.worker = updated;
  }

  @override
  void reassignZone(String workerId, String zone) {
    final idx = _workers.indexWhere((w) => w.id == workerId);
    if (idx < 0) return;
    final updated = _workers[idx].copyWith(assignedZone: zone);
    _workers[idx] = updated;
    final comp = _components[workerId];
    if (comp != null) {
      comp.worker = updated;
      comp.setTarget(workPostForZone(zone));
    }
  }

  @override
  bool dismissWorker(String workerId) {
    final idx = _workers.indexWhere((w) => w.id == workerId);
    if (idx < 0) return false;
    _workers.removeAt(idx);
    _workTimers.remove(workerId);
    final comp = _components.remove(workerId);
    comp?.removeFromParent();
    return true;
  }

  @override
  ({bool success, String message}) payAndResume(
    String workerId,
    EconomyFeature economy,
  ) {
    final idx = _workers.indexWhere((w) => w.id == workerId);
    if (idx < 0) {
      return (success: false, message: 'Worker not found.');
    }
    final w = _workers[idx];
    if (!economy.canAfford(w.dailySalary)) {
      return (
        success: false,
        message: 'Need ${w.dailySalary} coins to pay ${w.name}.',
      );
    }
    economy.removeCoins(w.dailySalary);
    final updated = w.copyWith(isPaused: false, pausedForUnpaidSalary: false);
    _workers[idx] = updated;
    _components[workerId]?.worker = updated;
    return (
      success: true,
      message: 'Paid ${w.name} (${w.dailySalary}c) & resumed.',
    );
  }

  @override
  List<String> processDailySalaries(EconomyFeature economy) {
    final notes = <String>[];
    for (int i = 0; i < _workers.length; i++) {
      final w = _workers[i];
      if (w.isPaused && !w.pausedForUnpaidSalary) continue;
      if (economy.canAfford(w.dailySalary)) {
        economy.removeCoins(w.dailySalary);
        if (w.pausedForUnpaidSalary) {
          final resumed = w.copyWith(
            isPaused: false,
            pausedForUnpaidSalary: false,
          );
          _workers[i] = resumed;
          _components[w.id]?.worker = resumed;
        }
        notes.add('${w.name}: -${w.dailySalary}c');
      } else {
        final paused = w.copyWith(isPaused: true, pausedForUnpaidSalary: true);
        _workers[i] = paused;
        _components[w.id]?.worker = paused;
        notes.add('${w.name} paused (salary unpaid)');
      }
    }
    return notes;
  }

  @override
  void updateWorkers(
    double dt, {
    required FarmPlotGrid farmPlotGrid,
    required CropRegistry cropRegistry,
    required AnimalsFeatureImpl animalsFeature,
    required FarmStorageFeature storage,
    required InventoryFeature inventory,
  }) {
    final hasManager = _workers.any(
      (w) => w.profession == WorkerProfession.farmManager && !w.isPaused,
    );
    final speedBonus = hasManager ? 1.25 : 1.0;

    for (int i = 0; i < _workers.length; i++) {
      var w = _workers[i];
      final comp = _components[w.id];
      if (comp != null) {
        w = w.copyWith(positionX: comp.position.x, positionY: comp.position.y);
        _workers[i] = w;
      }
      if (w.isPaused) continue;

      final targetPost = workPostForZone(w.assignedZone);
      if (comp != null && comp.position.distanceTo(targetPost) > 10.0) {
        comp.setTarget(targetPost);
      }

      final nextTimer = (_workTimers[w.id] ?? 0.0) + dt * speedBonus;
      if (nextTimer < w.workIntervalSeconds) {
        _workTimers[w.id] = nextTimer;
        continue;
      }
      _workTimers[w.id] = 0.0;

      final didWork = _executeProfessionTask(
        w,
        farmPlotGrid: farmPlotGrid,
        cropRegistry: cropRegistry,
        animalsFeature: animalsFeature,
        storage: storage,
        inventory: inventory,
      );

      if (didWork) {
        comp?.triggerWorkPulse();
        final newCount = w.tasksCompleted + 1;
        final newSkill = (1 + newCount ~/ 5).clamp(1, 5);
        final updated = w.copyWith(
          tasksCompleted: newCount,
          skillLevel: newSkill,
        );
        _workers[i] = updated;
        comp?.worker = updated;
      }
    }
  }

  bool _executeProfessionTask(
    HiredWorker worker, {
    required FarmPlotGrid farmPlotGrid,
    required CropRegistry cropRegistry,
    required AnimalsFeatureImpl animalsFeature,
    required FarmStorageFeature storage,
    required InventoryFeature inventory,
  }) {
    switch (worker.profession) {
      case WorkerProfession.farmWorker:
        for (final plot in farmPlotGrid.plots) {
          if (plot.isLocked) continue;
          if (plot.isReady) {
            final cropId = plot.harvest();
            final crop = cropId != null ? cropRegistry.cropById(cropId) : null;
            if (crop != null) {
              storage.depositDirect(crop.harvestItemId, 1);
              return true;
            }
          }
        }
        for (final plot in farmPlotGrid.plots) {
          if (!plot.isLocked && plot.isPlanted && !plot.isWatered) {
            plot.water();
            return true;
          }
        }
        return false;

      case WorkerProfession.chickenKeeper:
        return _collectFromAnimalTypes(animalsFeature, storage, const [
          AnimalType.chicken,
          AnimalType.duck,
        ]);

      case WorkerProfession.dairyWorker:
        return _collectFromAnimalTypes(animalsFeature, storage, const [
          AnimalType.cow,
          AnimalType.goat,
        ]);

      case WorkerProfession.shepherd:
        return _collectFromAnimalTypes(animalsFeature, storage, const [
          AnimalType.sheep,
          AnimalType.rabbit,
        ]);

      case WorkerProfession.animalCaretaker:
        for (final animal in animalsFeature.farmAnimals) {
          final st = animalsFeature.stateFor(animal.id);
          final data = animalsFeature.dataFor(animal.type);
          if (st == null || data == null || !data.produces) continue;
          if (st.careState == AnimalCareState.hungry ||
              st.productionState == AnimalProductionState.needsFeeding) {
            String? usedFeed;
            if (storage.quantityOf('animal_feed') > 0) {
              usedFeed = 'animal_feed';
            } else if (storage.quantityOf(data.feedItemId) > 0) {
              usedFeed = data.feedItemId;
            }
            if (usedFeed != null) {
              final res = animalsFeature.feedAnimal(animal.id, usedFeed);
              if (res.success) {
                storage.consumeDirect(usedFeed, 1);
                return true;
              }
            }
          }
        }
        return false;

      case WorkerProfession.fisher:
        const fishPool = ['fish_minnow', 'fish_carp', 'fish_sunfish'];
        final pick = fishPool[_random.nextInt(fishPool.length)];
        storage.depositDirect(pick, 1);
        return true;

      case WorkerProfession.farmManager:
        return _workers.length > 1;
    }
  }

  bool _collectFromAnimalTypes(
    AnimalsFeatureImpl animalsFeature,
    FarmStorageFeature storage,
    List<AnimalType> types,
  ) {
    for (final animal in animalsFeature.farmAnimals) {
      if (!types.contains(animal.type)) continue;
      final st = animalsFeature.stateFor(animal.id);
      if (st != null &&
          st.productionState == AnimalProductionState.productReady) {
        final res = animalsFeature.collectProduct(animal.id);
        if (res.success) {
          storage.depositDirect(res.itemId, res.quantity);
          return true;
        }
      }
    }
    return false;
  }

  @override
  List<Map<String, dynamic>> toJson() =>
      _workers.map((w) => w.toJson()).toList();

  @override
  void fromJson(List<Map<String, dynamic>> json) {
    _workers.clear();
    _workTimers.clear();
    for (final comp in _components.values) {
      comp.removeFromParent();
    }
    _components.clear();

    for (final map in json) {
      final w = HiredWorker.fromJson(map);
      final entry = catalogEntryFor(w.id);
      if (entry == null) continue;
      _workers.add(w);
      _workTimers[w.id] = 0.0;
      _spawnComponent(w, entry);
    }
  }
}
