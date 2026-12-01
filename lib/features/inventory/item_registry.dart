import 'package:flutter/material.dart';

import 'package:my_little_town/features/inventory/item.dart';

/// Registry of all item definitions in the game.
///
/// Item data is data-driven: each item defines its own category, stack
/// limit, buy/sell prices, and tradability. New items can be added here
/// without changing gameplay logic.
class ItemRegistry {
  ItemRegistry();

  final Map<String, Item> _itemsById = <String, Item>{};

  /// Registers an [item] definition.
  void register(Item item) {
    _itemsById[item.id] = item;
  }

  /// Returns the item with [id], or null if not found.
  Item? itemById(String id) => _itemsById[id];

  /// Returns all registered items.
  List<Item> get allItems => List.unmodifiable(_itemsById.values);

  /// Returns all items in [category].
  List<Item> itemsInCategory(ItemCategory category) =>
      _itemsById.values.where((i) => i.category == category).toList();

  /// Returns all buyable items.
  List<Item> get buyableItems =>
      _itemsById.values.where((i) => i.isBuyable).toList();

  /// Returns all sellable items.
  List<Item> get sellableItems =>
      _itemsById.values.where((i) => i.isSellable).toList();
}

/// Initializes the default item registry with all game items.
ItemRegistry createDefaultItemRegistry() {
  final registry = ItemRegistry();

  // === SEEDS ===
  registry.register(
    Item(
      id: 'seed_turnip',
      name: 'Turnip Seeds',
      description: 'Plant in tilled soil to grow turnips.',
      category: ItemCategory.seed,
      stackLimit: 99,
      iconColor: const Color(0xFF8BC34A),
      buyValue: 5,
      sellValue: 2,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'seed_carrot',
      name: 'Carrot Seeds',
      description: 'Plant in tilled soil to grow carrots.',
      category: ItemCategory.seed,
      stackLimit: 99,
      iconColor: const Color(0xFFE53935),
      buyValue: 8,
      sellValue: 3,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'seed_tomato',
      name: 'Tomato Seeds',
      description: 'Plant in tilled soil to grow tomatoes.',
      category: ItemCategory.seed,
      stackLimit: 99,
      iconColor: const Color(0xFFC62828),
      buyValue: 10,
      sellValue: 4,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'seed_potato',
      name: 'Potato Seeds',
      description: 'Plant in tilled soil to grow potatoes.',
      category: ItemCategory.seed,
      stackLimit: 99,
      iconColor: const Color(0xFF795548),
      buyValue: 8,
      sellValue: 3,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'seed_strawberry',
      name: 'Strawberry Seeds',
      description: 'Plant in tilled soil to grow strawberries.',
      category: ItemCategory.seed,
      stackLimit: 99,
      iconColor: const Color(0xFFD32F2F),
      buyValue: 15,
      sellValue: 6,
      isSellable: true,
      isBuyable: true,
    ),
  );

  // === CROPS (HARVESTED) ===
  registry.register(
    Item(
      id: 'turnip',
      name: 'Turnip',
      description: 'A quick-growing root vegetable with crisp white flesh.',
      category: ItemCategory.crop,
      stackLimit: 99,
      iconColor: const Color(0xFFFFFFFF),
      sellValue: 15,
      isSellable: true,
    ),
  );
  registry.register(
    Item(
      id: 'carrot',
      name: 'Carrot',
      description: 'A sweet orange root vegetable that grows underground.',
      category: ItemCategory.crop,
      stackLimit: 99,
      iconColor: const Color(0xFFFFA726),
      sellValue: 20,
      isSellable: true,
    ),
  );
  registry.register(
    Item(
      id: 'tomato',
      name: 'Tomato',
      description: 'A juicy red fruit that ripens in the sun.',
      category: ItemCategory.crop,
      stackLimit: 99,
      iconColor: const Color(0xFFEF5350),
      sellValue: 25,
      isSellable: true,
    ),
  );
  registry.register(
    Item(
      id: 'potato',
      name: 'Potato',
      description: 'A starchy tuber that grows beneath the soil.',
      category: ItemCategory.crop,
      stackLimit: 99,
      iconColor: const Color(0xFFD7CCC8),
      sellValue: 18,
      isSellable: true,
    ),
  );
  registry.register(
    Item(
      id: 'strawberry',
      name: 'Strawberry',
      description: 'A sweet red berry that grows on low bushes.',
      category: ItemCategory.crop,
      stackLimit: 99,
      iconColor: const Color(0xFFEC407A),
      sellValue: 35,
      isSellable: true,
    ),
  );

  // === TOOLS ===
  registry.register(
    Item(
      id: 'tool_hoe',
      name: 'Hoe',
      description: 'Tills soil to prepare it for planting.',
      category: ItemCategory.tool,
      stackLimit: 1,
      iconColor: const Color(0xFF795548),
      buyValue: 50,
      sellValue: 25,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'tool_watering_can',
      name: 'Watering Can',
      description: 'Waters planted crops to speed up growth.',
      category: ItemCategory.tool,
      stackLimit: 1,
      iconColor: const Color(0xFF29B6F6),
      buyValue: 75,
      sellValue: 37,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'tool_hoe_upgraded',
      name: 'Iron Hoe',
      description: 'A sturdier hoe that tills soil faster.',
      category: ItemCategory.tool,
      stackLimit: 1,
      iconColor: const Color(0xFF90A4AE),
      buyValue: 150,
      sellValue: 75,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'tool_watering_can_upgraded',
      name: 'Steel Watering Can',
      description: 'A larger can that waters more crops at once.',
      category: ItemCategory.tool,
      stackLimit: 1,
      iconColor: const Color(0xFF546E7A),
      buyValue: 200,
      sellValue: 100,
      isSellable: true,
      isBuyable: true,
    ),
  );

  // === MATERIALS ===
  registry.register(
    Item(
      id: 'material_wood',
      name: 'Wood',
      description: 'Basic material for crafting and building.',
      category: ItemCategory.material,
      stackLimit: 99,
      iconColor: const Color(0xFF8D6E63),
      buyValue: 3,
      sellValue: 1,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'material_stone',
      name: 'Stone',
      description: 'Sturdy material for tools and construction.',
      category: ItemCategory.material,
      stackLimit: 99,
      iconColor: const Color(0xFF90A4AE),
      buyValue: 5,
      sellValue: 2,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'material_fiber',
      name: 'Fiber',
      description: 'Flexible material from plants and bushes.',
      category: ItemCategory.material,
      stackLimit: 99,
      iconColor: const Color(0xFFC5CAE9),
      buyValue: 2,
      sellValue: 1,
      isSellable: true,
      isBuyable: true,
    ),
  );

  // === FOOD ===
  registry.register(
    Item(
      id: 'food_bread',
      name: 'Bread',
      description: 'A simple loaf that restores energy.',
      category: ItemCategory.food,
      stackLimit: 99,
      iconColor: const Color(0xFFD7CCC8),
      buyValue: 10,
      sellValue: 5,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'food_apple',
      name: 'Apple',
      description: 'A crisp fruit that restores energy.',
      category: ItemCategory.food,
      stackLimit: 99,
      iconColor: const Color(0xFF66BB6A),
      buyValue: 8,
      sellValue: 4,
      isSellable: true,
      isBuyable: true,
    ),
  );

  // === CRAFTING ===
  registry.register(
    Item(
      id: 'craft_seed_bag',
      name: 'Empty Seed Bag',
      description: 'Used to store and organize seeds.',
      category: ItemCategory.crafting,
      stackLimit: 99,
      iconColor: const Color(0xFF795548),
      buyValue: 5,
      sellValue: 2,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'craft_fertilizer',
      name: 'Fertilizer',
      description: 'Speeds up crop growth when applied to planted plots.',
      category: ItemCategory.crafting,
      stackLimit: 99,
      iconColor: const Color(0xFF4CAF50),
      buyValue: 20,
      sellValue: 10,
      isSellable: true,
      isBuyable: true,
    ),
  );

  // === SPECIAL ===
  registry.register(
    Item(
      id: 'special_lucky_coin',
      name: 'Lucky Coin',
      description: 'A rare coin said to bring good fortune.',
      category: ItemCategory.special,
      stackLimit: 99,
      iconColor: const Color(0xFFFFD700),
      buyValue: 100,
      sellValue: 50,
      isSellable: true,
      isBuyable: false,
    ),
  );

  return registry;
}
