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
      isSellable: false,
      isBuyable: true,
      isProtectedFromSale: true,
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
      isSellable: false,
      isBuyable: true,
      isProtectedFromSale: true,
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
      isSellable: false,
      isBuyable: true,
      isProtectedFromSale: true,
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
      isSellable: false,
      isBuyable: true,
      isProtectedFromSale: true,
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
      isSellable: false,
      isBuyable: true,
      isProtectedFromSale: true,
    ),
  );

  // === FISH ===
  registry.register(
    Item(
      id: 'fish_minnow',
      name: 'Minnow',
      description: 'A small common fish found in ponds.',
      category: ItemCategory.crop,
      stackLimit: 99,
      iconColor: const Color(0xFF42A5F5),
      sellValue: 5,
      isSellable: true,
    ),
  );
  registry.register(
    Item(
      id: 'fish_carp',
      name: 'Carp',
      description: 'A common pond fish.',
      category: ItemCategory.crop,
      stackLimit: 99,
      iconColor: const Color(0xFF42A5F5),
      sellValue: 8,
      isSellable: true,
    ),
  );
  registry.register(
    Item(
      id: 'fish_sunfish',
      name: 'Sunfish',
      description: 'An uncommon pond fish.',
      category: ItemCategory.crop,
      stackLimit: 99,
      iconColor: const Color(0xFF42A5F5),
      sellValue: 15,
      isSellable: true,
    ),
  );
  registry.register(
    Item(
      id: 'fish_trout',
      name: 'Trout',
      description: 'An uncommon river fish.',
      category: ItemCategory.crop,
      stackLimit: 99,
      iconColor: const Color(0xFF42A5F5),
      sellValue: 12,
      isSellable: true,
    ),
  );
  registry.register(
    Item(
      id: 'fish_bass',
      name: 'Bass',
      description: 'A rare river fish.',
      category: ItemCategory.crop,
      stackLimit: 99,
      iconColor: const Color(0xFF42A5F5),
      sellValue: 25,
      isSellable: true,
    ),
  );
  registry.register(
    Item(
      id: 'fish_catfish',
      name: 'Catfish',
      description: 'A rare river fish active at night.',
      category: ItemCategory.crop,
      stackLimit: 99,
      iconColor: const Color(0xFF42A5F5),
      sellValue: 30,
      isSellable: true,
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
      isSellable: false,
      isBuyable: true,
      isProtectedFromSale: true,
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
      isSellable: false,
      isBuyable: true,
      isProtectedFromSale: true,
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
      isSellable: false,
      isBuyable: true,
      isProtectedFromSale: true,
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
      isSellable: false,
      isBuyable: true,
      isProtectedFromSale: true,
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
      isSellable: false,
      isBuyable: true,
      isProtectedFromSale: true,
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
      isSellable: false,
      isBuyable: false,
      isProtectedFromSale: true,
    ),
  );

  // === ANIMAL PRODUCTS ===
  registry.register(
    Item(
      id: 'animal_product_egg',
      name: 'Fresh Egg',
      description: 'A warm farm-fresh egg laid by a happy hen.',
      category: ItemCategory.food,
      stackLimit: 99,
      iconColor: const Color(0xFFFFF3CD),
      buyValue: 30,
      sellValue: 25,
      isSellable: true,
      isBuyable: false,
    ),
  );
  registry.register(
    Item(
      id: 'animal_product_duck_egg',
      name: 'Duck Egg',
      description: 'A rich, creamy duck egg from the duck pond.',
      category: ItemCategory.food,
      stackLimit: 99,
      iconColor: const Color(0xFFD7EEF5),
      buyValue: 36,
      sellValue: 28,
      isSellable: true,
      isBuyable: false,
    ),
  );
  registry.register(
    Item(
      id: 'animal_product_milk',
      name: 'Fresh Milk',
      description: 'Creamy fresh milk from a well-fed dairy cow.',
      category: ItemCategory.food,
      stackLimit: 99,
      iconColor: const Color(0xFFFAFAFA),
      buyValue: 50,
      sellValue: 40,
      isSellable: true,
      isBuyable: false,
    ),
  );
  registry.register(
    Item(
      id: 'animal_product_goat_milk',
      name: 'Goat Milk',
      description: 'Wholesome goat milk prized by town bakers.',
      category: ItemCategory.food,
      stackLimit: 99,
      iconColor: const Color(0xFFFFF8E1),
      buyValue: 58,
      sellValue: 48,
      isSellable: true,
      isBuyable: false,
    ),
  );
  registry.register(
    Item(
      id: 'animal_product_wool',
      name: 'Raw Wool',
      description:
          'Fluffy raw wool sheared from a cozy sheep. Pack it to sell high!',
      category: ItemCategory.material,
      stackLimit: 99,
      iconColor: const Color(0xFFF3EFE6),
      buyValue: 65,
      sellValue: 55,
      isSellable: true,
      isBuyable: false,
    ),
  );
  registry.register(
    Item(
      id: 'packaged_wool',
      name: 'Packaged Wool',
      description: 'Clean, neatly bundled wool ready for the town market.',
      category: ItemCategory.crafting,
      stackLimit: 99,
      iconColor: const Color(0xFFFFF8E1),
      buyValue: 95,
      sellValue: 85,
      isSellable: true,
      isBuyable: false,
    ),
  );
  registry.register(
    Item(
      id: 'animal_product_rabbit_wool',
      name: 'Angora Wool',
      description: 'Silky soft fur brushed from a happy farm rabbit.',
      category: ItemCategory.material,
      stackLimit: 99,
      iconColor: const Color(0xFFFCE4EC),
      buyValue: 54,
      sellValue: 42,
      isSellable: true,
      isBuyable: false,
    ),
  );

  // === COOKING INGREDIENTS ===
  registry.register(
    Item(
      id: 'wheat',
      name: 'Wheat',
      description: 'A grain used in cooking recipes.',
      category: ItemCategory.material,
      stackLimit: 99,
      iconColor: const Color(0xFFD4AC0D),
      buyValue: 4,
      sellValue: 2,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'clay',
      name: 'Clay',
      description: 'Moldable earth used for pottery and crafts.',
      category: ItemCategory.material,
      stackLimit: 99,
      iconColor: const Color(0xFFB98B6C),
      buyValue: 5,
      sellValue: 2,
      isSellable: true,
      isBuyable: true,
    ),
  );

  // === COOKED FOOD ===
  registry.register(
    Item(
      id: 'vegetable_soup',
      name: 'Vegetable Soup',
      description: 'A warm soup made from fresh vegetables.',
      category: ItemCategory.food,
      stackLimit: 99,
      iconColor: const Color(0xFF4CAF50),
      buyValue: 15,
      sellValue: 8,
      isSellable: true,
      isBuyable: false,
    ),
  );
  registry.register(
    Item(
      id: 'berry_pie',
      name: 'Berry Pie',
      description: 'A sweet pie made from strawberries.',
      category: ItemCategory.food,
      stackLimit: 99,
      iconColor: const Color(0xFFEC407A),
      buyValue: 25,
      sellValue: 15,
      isSellable: true,
      isBuyable: false,
    ),
  );
  registry.register(
    Item(
      id: 'tomato_salad',
      name: 'Tomato Salad',
      description: 'A fresh salad of ripe tomatoes.',
      category: ItemCategory.food,
      stackLimit: 99,
      iconColor: const Color(0xFFEF5350),
      buyValue: 10,
      sellValue: 5,
      isSellable: true,
      isBuyable: false,
    ),
  );
  registry.register(
    Item(
      id: 'roasted_vegetables',
      name: 'Roasted Vegetables',
      description: 'Hearty roasted root vegetables.',
      category: ItemCategory.food,
      stackLimit: 99,
      iconColor: const Color(0xFF8D6E63),
      buyValue: 18,
      sellValue: 10,
      isSellable: true,
      isBuyable: false,
    ),
  );
  registry.register(
    Item(
      id: 'fresh_fish_meal',
      name: 'Fresh Fish Meal',
      description: 'A nutritious meal made from freshly caught fish.',
      category: ItemCategory.food,
      stackLimit: 99,
      iconColor: const Color(0xFF455A64),
      buyValue: 30,
      sellValue: 18,
      isSellable: true,
      isBuyable: false,
    ),
  );

  // === CRAFTED ITEMS ===
  registry.register(
    Item(
      id: 'wooden_fence',
      name: 'Wooden Fence',
      description: 'A simple fence to protect your crops.',
      category: ItemCategory.crafting,
      stackLimit: 99,
      iconColor: const Color(0xFF8D6E63),
      buyValue: 10,
      sellValue: 5,
      isSellable: true,
      isBuyable: false,
    ),
  );
  registry.register(
    Item(
      id: 'flower_pot',
      name: 'Flower Pot',
      description: 'A decorative pot for flowers.',
      category: ItemCategory.crafting,
      stackLimit: 99,
      iconColor: const Color(0xFFB98B6C),
      buyValue: 8,
      sellValue: 4,
      isSellable: true,
      isBuyable: false,
    ),
  );
  registry.register(
    Item(
      id: 'basic_scarecrow',
      name: 'Basic Scarecrow',
      description: 'Protects crops from birds.',
      category: ItemCategory.crafting,
      stackLimit: 99,
      iconColor: const Color(0xFF795548),
      buyValue: 20,
      sellValue: 10,
      isSellable: true,
      isBuyable: false,
    ),
  );
  registry.register(
    Item(
      id: 'storage_box',
      name: 'Storage Box',
      description: 'Extra storage for your items.',
      category: ItemCategory.crafting,
      stackLimit: 99,
      iconColor: const Color(0xFF795548),
      buyValue: 30,
      sellValue: 15,
      isSellable: true,
      isBuyable: false,
    ),
  );
  registry.register(
    Item(
      id: 'wooden_sign',
      name: 'Wooden Sign',
      description: 'A simple sign for marking areas.',
      category: ItemCategory.crafting,
      stackLimit: 99,
      iconColor: const Color(0xFF8D6E63),
      buyValue: 5,
      sellValue: 2,
      isSellable: true,
      isBuyable: false,
    ),
  );

  // === SUPERMARKET & FARM SUPPLIES ===
  registry.register(
    Item(
      id: 'animal_feed',
      name: 'Animal Feed',
      description: 'Nutritious grain and hay blend for all farm animals.',
      category: ItemCategory.material,
      stackLimit: 99,
      iconColor: const Color(0xFFD4A017),
      buyValue: 4,
      sellValue: 2,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'feed_poultry',
      name: 'Poultry Feed',
      description: 'Cracked corn & seed mix loved by hens and chicks.',
      category: ItemCategory.material,
      stackLimit: 99,
      iconColor: const Color(0xFFE6B84D),
      buyValue: 3,
      sellValue: 1,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'feed_cattle',
      name: 'Cattle Feed',
      description: 'Hearty clover hay & grain ration for dairy cows.',
      category: ItemCategory.material,
      stackLimit: 99,
      iconColor: const Color(0xFF9CCC65),
      buyValue: 5,
      sellValue: 2,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'feed_hay',
      name: 'Meadow Hay',
      description: 'Sweet sun-dried hay bundle for sheep, cows, and goats.',
      category: ItemCategory.material,
      stackLimit: 99,
      iconColor: const Color(0xFFC5B358),
      buyValue: 4,
      sellValue: 2,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'feed_goat',
      name: 'Goat Feed',
      description: 'Mineral-rich leafy pellets crafted for goats.',
      category: ItemCategory.material,
      stackLimit: 99,
      iconColor: const Color(0xFF81C784),
      buyValue: 4,
      sellValue: 2,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'feed_duck',
      name: 'Duck Feed',
      description: 'Pondside grain & greens blend for happy ducks.',
      category: ItemCategory.material,
      stackLimit: 99,
      iconColor: const Color(0xFF4DB6AC),
      buyValue: 3,
      sellValue: 1,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'feed_rabbit',
      name: 'Rabbit Feed',
      description: 'Crisp carrot & herb pellets made for farm rabbits.',
      category: ItemCategory.material,
      stackLimit: 99,
      iconColor: const Color(0xFFFF8A65),
      buyValue: 3,
      sellValue: 1,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'fishing_bait',
      name: 'Fishing Bait',
      description: 'Fresh pond bait that helps attract eager fish.',
      category: ItemCategory.material,
      stackLimit: 99,
      iconColor: const Color(0xFF26A69A),
      buyValue: 6,
      sellValue: 3,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'fishing_lure',
      name: 'Lake Lure',
      description: 'Shiny spinner lure for catching rare lake fish.',
      category: ItemCategory.tool,
      stackLimit: 20,
      iconColor: const Color(0xFF00ACC1),
      buyValue: 18,
      sellValue: 9,
      isSellable: false,
      isBuyable: true,
      isProtectedFromSale: true,
    ),
  );
  registry.register(
    Item(
      id: 'cooking_flour',
      name: 'Baking Flour',
      description: 'Fine milled flour for cozy home recipes.',
      category: ItemCategory.material,
      stackLimit: 99,
      iconColor: const Color(0xFFEFEBE9),
      buyValue: 6,
      sellValue: 3,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'cooking_sugar',
      name: 'Sweet Sugar',
      description: 'Cane sugar used in pies and sweet treats.',
      category: ItemCategory.material,
      stackLimit: 99,
      iconColor: const Color(0xFFFFF3E0),
      buyValue: 8,
      sellValue: 4,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'cooking_butter',
      name: 'Farm Butter',
      description: 'Creamy churned butter for cooking and baking.',
      category: ItemCategory.food,
      stackLimit: 99,
      iconColor: const Color(0xFFFFEE58),
      buyValue: 10,
      sellValue: 5,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'household_soap',
      name: 'Herbal Soap',
      description: 'Fresh lavender soap bar for a tidy farmhouse.',
      category: ItemCategory.crafting,
      stackLimit: 99,
      iconColor: const Color(0xFFBA68C8),
      buyValue: 12,
      sellValue: 6,
      isSellable: true,
      isBuyable: true,
    ),
  );
  registry.register(
    Item(
      id: 'household_candle',
      name: 'Beeswax Candle',
      description: 'Warm glowing candle for cozy evenings indoors.',
      category: ItemCategory.crafting,
      stackLimit: 99,
      iconColor: const Color(0xFFFFB74D),
      buyValue: 14,
      sellValue: 7,
      isSellable: true,
      isBuyable: true,
    ),
  );

  // === RESTAURANT MEALS ===
  registry.register(
    Item(
      id: 'meal_pancakes',
      name: 'Berry Pancakes',
      description:
          'Fluffy pancakes topped with sweet town berries (+35 Energy).',
      category: ItemCategory.food,
      stackLimit: 20,
      iconColor: const Color(0xFFE57373),
      buyValue: 24,
      sellValue: 12,
      isSellable: true,
      isBuyable: false,
    ),
  );
  registry.register(
    Item(
      id: 'meal_fish_platter',
      name: 'Lake Fish Platter',
      description: 'Crispy grilled lake fish with herbs (+45 Energy).',
      category: ItemCategory.food,
      stackLimit: 20,
      iconColor: const Color(0xFF4DB6AC),
      buyValue: 36,
      sellValue: 18,
      isSellable: true,
      isBuyable: false,
    ),
  );
  registry.register(
    Item(
      id: 'meal_cheese_toast',
      name: 'Herb Cheese Toast',
      description:
          'Toasted farmhouse bread with warm melted cheese (+25 Energy).',
      category: ItemCategory.food,
      stackLimit: 20,
      iconColor: const Color(0xFFFFD54F),
      buyValue: 20,
      sellValue: 10,
      isSellable: true,
      isBuyable: false,
    ),
  );

  // === ORCHARD SAPLINGS & FRUITS ===
  for (final sapling in const [
    (
      id: 'sapling_apple',
      name: 'Apple Sapling',
      desc: 'Plant in the South Orchard to grow crisp red apples.',
      color: Color(0xFFE57373),
      price: 25,
    ),
    (
      id: 'sapling_cherry',
      name: 'Cherry Sapling',
      desc: 'Plant in the South Orchard for sweet ruby cherries.',
      color: Color(0xFFF06292),
      price: 30,
    ),
    (
      id: 'sapling_orange',
      name: 'Orange Sapling',
      desc: 'Plant in the South Orchard for juicy sunny oranges.',
      color: Color(0xFFFFB74D),
      price: 32,
    ),
    (
      id: 'sapling_peach',
      name: 'Peach Sapling',
      desc: 'Plant in the South Orchard for soft fragrant peaches.',
      color: Color(0xFFFFAB91),
      price: 35,
    ),
    (
      id: 'sapling_mango',
      name: 'Mango Sapling',
      desc: 'Plant in the South Orchard for golden sweet mangoes.',
      color: Color(0xFFFFCA28),
      price: 40,
    ),
  ]) {
    registry.register(
      Item(
        id: sapling.id,
        name: sapling.name,
        description: sapling.desc,
        category: ItemCategory.special,
        stackLimit: 20,
        iconColor: sapling.color,
        buyValue: sapling.price,
        sellValue: sapling.price ~/ 2,
        isSellable: false,
        isBuyable: true,
        isProtectedFromSale: true,
      ),
    );
  }

  for (final fruit in const [
    (
      id: 'fruit_cherry',
      name: 'Fresh Cherries',
      desc: 'Sweet ruby cherries harvested from your orchard (+16 Energy).',
      color: Color(0xFFC2185B),
      sell: 22,
    ),
    (
      id: 'fruit_orange',
      name: 'Sunny Orange',
      desc: 'Juicy citrus orange grown on your farm (+16 Energy).',
      color: Color(0xFFFB8C00),
      sell: 24,
    ),
    (
      id: 'fruit_peach',
      name: 'Sweet Peach',
      desc: 'Velvety sweet peach from your orchard (+18 Energy).',
      color: Color(0xFFFF8A65),
      sell: 26,
    ),
    (
      id: 'fruit_mango',
      name: 'Golden Mango',
      desc: 'Rich tropical mango grown in your orchard (+20 Energy).',
      color: Color(0xFFFFB300),
      sell: 30,
    ),
    (
      id: 'fruit_salad',
      name: 'Orchard Fruit Salad',
      desc: 'Refreshing bowl of fresh orchard fruits (+42 Energy).',
      color: Color(0xFFEC407A),
      sell: 38,
    ),
    (
      id: 'food_cherry_tart',
      name: 'Cherry Tart',
      desc: 'Flaky orchard pastry baked with fresh cherries (+38 Energy).',
      color: Color(0xFFD81B60),
      sell: 42,
    ),
    (
      id: 'food_peach_cobbler',
      name: 'Peach Cobbler',
      desc: 'Warm golden cobbler topped with sweet peaches (+40 Energy).',
      color: Color(0xFFFF7043),
      sell: 46,
    ),
    (
      id: 'food_mango_smoothie',
      name: 'Mango Smoothie',
      desc: 'Creamy chilled mango and farm milk blend (+36 Energy).',
      color: Color(0xFFFFC107),
      sell: 48,
    ),
  ]) {
    registry.register(
      Item(
        id: fruit.id,
        name: fruit.name,
        description: fruit.desc,
        category: ItemCategory.food,
        stackLimit: 99,
        iconColor: fruit.color,
        buyValue: fruit.sell + 10,
        sellValue: fruit.sell,
        isSellable: true,
        isBuyable: false,
      ),
    );
  }

  return registry;
}

/// Returns how much energy eating [itemId] restores, or 0 if not edible.
int energyRestoreForItem(String itemId) {
  return switch (itemId) {
    'food_bread' => 25,
    'food_apple' => 15,
    'fruit_cherry' => 16,
    'fruit_orange' => 16,
    'fruit_peach' => 18,
    'fruit_mango' => 20,
    'fruit_salad' => 42,
    'food_cherry_tart' => 38,
    'food_peach_cobbler' => 40,
    'food_mango_smoothie' => 36,
    'animal_product_milk' => 20,
    'animal_product_goat_milk' => 22,
    'vegetable_soup' => 30,
    'berry_pie' => 40,
    'tomato_salad' => 22,
    'roasted_vegetables' => 32,
    'fresh_fish_meal' => 45,
    'meal_pancakes' => 35,
    'meal_fish_platter' => 45,
    'meal_cheese_toast' => 25,
    'cooking_butter' => 10,
    _ => 0,
  };
}

/// Returns how much hunger eating [itemId] restores, or 0 if not edible.
int hungerRestoreForItem(String itemId) {
  return switch (itemId) {
    'food_bread' => 30,
    'food_apple' => 18,
    'fruit_cherry' => 18,
    'fruit_orange' => 20,
    'fruit_peach' => 22,
    'fruit_mango' => 25,
    'fruit_salad' => 50,
    'food_cherry_tart' => 45,
    'food_peach_cobbler' => 48,
    'food_mango_smoothie' => 42,
    'animal_product_milk' => 20,
    'animal_product_goat_milk' => 24,
    'vegetable_soup' => 45,
    'berry_pie' => 50,
    'tomato_salad' => 32,
    'roasted_vegetables' => 48,
    'fresh_fish_meal' => 60,
    'meal_pancakes' => 45,
    'meal_fish_platter' => 60,
    'meal_cheese_toast' => 35,
    'cooking_butter' => 12,
    _ => 0,
  };
}
