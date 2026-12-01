import 'dart:ui' as ui;

import 'package:my_little_town/features/farming/farm_plot.dart';

/// Registry of all crop types in the game.
///
/// Crop data is data-driven: each crop defines its own growth stages,
/// timing, seed/harvest item IDs, and selling price. New crops can be added
/// here without changing gameplay logic.
class CropRegistry {
  CropRegistry();

  final Map<String, CropData> _cropsById = <String, CropData>{};
  final Map<String, CropData> _cropsBySeedId = <String, CropData>{};
  final Map<String, CropData> _cropsByHarvestId = <String, CropData>{};

  /// Registers a [crop] definition.
  void register(CropData crop) {
    _cropsById[crop.id] = crop;
    _cropsBySeedId[crop.seedItemId] = crop;
    _cropsByHarvestId[crop.harvestItemId] = crop;
  }

  /// Returns the crop with [id], or null if not found.
  CropData? cropById(String id) => _cropsById[id];

  /// Returns the crop whose seed item ID is [seedItemId], or null.
  CropData? cropBySeedId(String seedItemId) => _cropsBySeedId[seedItemId];

  /// Returns the crop whose harvest item ID is [harvestItemId], or null.
  CropData? cropByHarvestId(String harvestItemId) =>
      _cropsByHarvestId[harvestItemId];

  /// Returns all registered crops.
  List<CropData> get allCrops => List.unmodifiable(_cropsById.values);
}

/// Initializes the default crop registry with 5 original crops.
CropRegistry createDefaultCropRegistry() {
  final registry = CropRegistry();

  registry.register(
    CropData(
      id: 'turnip',
      name: 'Turnip',
      seedItemId: 'seed_turnip',
      harvestItemId: 'turnip',
      growthStages: 4,
      growTimeSeconds: 60,
      sellPrice: 15,
      stageColors: const [
        ui.Color(0xFF8BC34A),
        ui.Color(0xFF689F38),
        ui.Color(0xFF33691E),
        ui.Color(0xFFE57373),
      ],
      description: 'A quick-growing root vegetable with crisp white flesh.',
    ),
  );

  registry.register(
    CropData(
      id: 'carrot',
      name: 'Carrot',
      seedItemId: 'seed_carrot',
      harvestItemId: 'carrot',
      growthStages: 4,
      growTimeSeconds: 90,
      sellPrice: 20,
      stageColors: const [
        ui.Color(0xFF8BC34A),
        ui.Color(0xFF689F38),
        ui.Color(0xFF33691E),
        ui.Color(0xFFE53935),
      ],
      description: 'A sweet orange root vegetable that grows underground.',
    ),
  );

  registry.register(
    CropData(
      id: 'tomato',
      name: 'Tomato',
      seedItemId: 'seed_tomato',
      harvestItemId: 'tomato',
      growthStages: 4,
      growTimeSeconds: 120,
      sellPrice: 25,
      stageColors: const [
        ui.Color(0xFF8BC34A),
        ui.Color(0xFF689F38),
        ui.Color(0xFF33691E),
        ui.Color(0xFFC62828),
      ],
      description: 'A juicy red fruit that ripens in the sun.',
    ),
  );

  registry.register(
    CropData(
      id: 'potato',
      name: 'Potato',
      seedItemId: 'seed_potato',
      harvestItemId: 'potato',
      growthStages: 4,
      growTimeSeconds: 90,
      sellPrice: 18,
      stageColors: const [
        ui.Color(0xFF8BC34A),
        ui.Color(0xFF689F38),
        ui.Color(0xFF33691E),
        ui.Color(0xFF795548),
      ],
      description: 'A starchy tuber that grows beneath the soil.',
    ),
  );

  registry.register(
    CropData(
      id: 'strawberry',
      name: 'Strawberry',
      seedItemId: 'seed_strawberry',
      harvestItemId: 'strawberry',
      growthStages: 4,
      growTimeSeconds: 150,
      sellPrice: 35,
      stageColors: const [
        ui.Color(0xFF8BC34A),
        ui.Color(0xFF689F38),
        ui.Color(0xFF33691E),
        ui.Color(0xFFD32F2F),
      ],
      description: 'A sweet red berry that grows on low bushes.',
    ),
  );

  return registry;
}
