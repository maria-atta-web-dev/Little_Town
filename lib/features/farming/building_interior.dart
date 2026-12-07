import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:vector_math/vector_math.dart' as vector_math;

/// Type of interactive station inside a building interior.
enum InteriorStationType {
  exitDoor,
  bed,
  stove,
  storage,
  shopCounter,
  supermarketShelf,
  supermarketCheckout,
  restaurantCounter,
  hiringDesk,
  bankCounter,
  hospitalBed,
  policeDesk,
  inspectProp,
  wardrobe,
  attendant,
  sink,
  shower,
  fridge,
}

/// Visual category of an interior furniture piece or prop.
enum InteriorFurnitureKind {
  bed,
  wardrobe,
  stove,
  fridge,
  kitchenCounter,
  sink,
  shower,
  table,
  chair,
  lamp,
  storageChest,
  counter,
  shelf,
  basket,
  jobBoard,
  safe,
  noticeBoard,
  bench,
  plant,
  medicalCabinet,
  menuBoard,
  checkoutBelt,
  glassDisplay,
  filingCabinet,
  partition,
}

/// Positioned furniture or prop inside a building interior.
class InteriorFurnitureItem {
  const InteriorFurnitureItem({
    required this.kind,
    required this.bounds,
    this.accentColor,
  });

  final InteriorFurnitureKind kind;
  final ui.Rect bounds;
  final ui.Color? accentColor;
}

/// Animated indoor staff attendant stationed inside a commercial or public building.
class InteriorAttendant {
  const InteriorAttendant({
    required this.id,
    required this.name,
    required this.roleTitle,
    required this.position,
    required this.shirtColor,
    required this.hairColor,
    required this.skinColor,
    required this.greeting,
    this.isFemale = false,
  });

  final String id;
  final String name;
  final String roleTitle;
  final vector_math.Vector2 position;
  final ui.Color shirtColor;
  final ui.Color hairColor;
  final ui.Color skinColor;
  final String greeting;
  final bool isFemale;
}

/// An interactive spot inside a building interior.
class InteriorStation {
  const InteriorStation({
    required this.id,
    required this.label,
    required this.type,
    required this.hitbox,
    this.message = '',
  });

  final String id;
  final String label;
  final InteriorStationType type;
  final ui.Rect hitbox;
  final String message;
}

/// Complete definition of an enterable building entrance and its interior room.
class BuildingInteriorDef {
  const BuildingInteriorDef({
    required this.buildingId,
    required this.title,
    required this.exteriorDoorZone,
    required this.exteriorReturnPosition,
    required this.roomOrigin,
    required this.roomSize,
    required this.spawnPosition,
    required this.floorColor,
    required this.rugColor,
    required this.wallColor,
    required this.furnitureSolids,
    required this.stations,
    this.furnitureItems = const <InteriorFurnitureItem>[],
    this.attendants = const <InteriorAttendant>[],
  });

  final String buildingId;
  final String title;
  final ui.Rect exteriorDoorZone;
  final vector_math.Vector2 exteriorReturnPosition;
  final ui.Offset roomOrigin;
  final ui.Size roomSize;
  final vector_math.Vector2 spawnPosition;
  final ui.Color floorColor;
  final ui.Color rugColor;
  final ui.Color wallColor;
  final List<ui.Rect> furnitureSolids;
  final List<InteriorStation> stations;
  final List<InteriorFurnitureItem> furnitureItems;
  final List<InteriorAttendant> attendants;

  ui.Rect get roomBounds => ui.Rect.fromLTWH(
    roomOrigin.dx,
    roomOrigin.dy,
    roomSize.width,
    roomSize.height,
  );

  /// Walkable floor bounds inside the top wall wainscot & perimeter walls.
  ui.Rect get walkableBounds => ui.Rect.fromLTWH(
    roomOrigin.dx + 14,
    roomOrigin.dy + 42,
    roomSize.width - 28,
    roomSize.height - 54,
  );
}

/// Registry of all enterable buildings and their functional interiors.
class BuildingInteriorRegistry {
  BuildingInteriorRegistry() {
    _registerDefaults();
  }

  final Map<String, BuildingInteriorDef> _defs =
      <String, BuildingInteriorDef>{};

  static const ui.Offset _sharedOrigin = ui.Offset(1400, 140);
  static const ui.Size _farmhouseSize = ui.Size(290, 224);
  static const ui.Size _storeSize = ui.Size(270, 210);

  /// Formats the display title for [def], personalizing the player's farmhouse.
  String titleFor(BuildingInteriorDef def, {String? playerName}) {
    if (def.buildingId == 'farmhouse') {
      final clean = (playerName ?? '').trim();
      final owner = clean.isEmpty ? 'Farmer' : clean;
      return "$owner's Farmhouse";
    }
    return def.title;
  }

  void _registerDefaults() {
    const ox = 1400.0;
    const oy = 140.0;

    // 1. Player's Farmhouse (the only enterable residential house)
    register(
      BuildingInteriorDef(
        buildingId: 'farmhouse',
        title: 'Farmhouse',
        exteriorDoorZone: const ui.Rect.fromLTWH(232, 236, 46, 26),
        exteriorReturnPosition: vector_math.Vector2(255, 268),
        roomOrigin: _sharedOrigin,
        roomSize: _farmhouseSize,
        spawnPosition: vector_math.Vector2(ox + 145, oy + 186),
        floorColor: const ui.Color(0xFFC89B6C),
        rugColor: const ui.Color(0xFF9E4B3B),
        wallColor: const ui.Color(0xFFF3E6D3),
        furnitureSolids: const <ui.Rect>[
          ui.Rect.fromLTWH(ox + 22, oy + 46, 46, 56),
          ui.Rect.fromLTWH(ox + 86, oy + 42, 34, 24),
          ui.Rect.fromLTWH(ox + 142, oy + 42, 26, 30),
          ui.Rect.fromLTWH(ox + 172, oy + 44, 44, 28),
          ui.Rect.fromLTWH(ox + 220, oy + 44, 48, 30),
          ui.Rect.fromLTWH(ox + 20, oy + 146, 26, 20),
          ui.Rect.fromLTWH(ox + 52, oy + 142, 32, 26),
          ui.Rect.fromLTWH(ox + 122, oy + 104, 52, 28),
          ui.Rect.fromLTWH(ox + 234, oy + 106, 34, 24),
        ],
        furnitureItems: const <InteriorFurnitureItem>[
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.bed,
            bounds: ui.Rect.fromLTWH(ox + 22, oy + 46, 46, 56),
            accentColor: ui.Color(0xFF9E4B3B),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.lamp,
            bounds: ui.Rect.fromLTWH(ox + 70, oy + 46, 12, 16),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.wardrobe,
            bounds: ui.Rect.fromLTWH(ox + 86, oy + 42, 34, 24),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.fridge,
            bounds: ui.Rect.fromLTWH(ox + 142, oy + 42, 26, 30),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.kitchenCounter,
            bounds: ui.Rect.fromLTWH(ox + 172, oy + 44, 44, 28),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.stove,
            bounds: ui.Rect.fromLTWH(ox + 220, oy + 44, 48, 30),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.sink,
            bounds: ui.Rect.fromLTWH(ox + 20, oy + 146, 26, 20),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.shower,
            bounds: ui.Rect.fromLTWH(ox + 52, oy + 142, 32, 26),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.table,
            bounds: ui.Rect.fromLTWH(ox + 122, oy + 104, 52, 28),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.chair,
            bounds: ui.Rect.fromLTWH(ox + 106, oy + 110, 13, 16),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.chair,
            bounds: ui.Rect.fromLTWH(ox + 177, oy + 110, 13, 16),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.storageChest,
            bounds: ui.Rect.fromLTWH(ox + 234, oy + 106, 34, 24),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.plant,
            bounds: ui.Rect.fromLTWH(ox + 248, oy + 154, 16, 20),
          ),
        ],
        stations: const <InteriorStation>[
          InteriorStation(
            id: 'farmhouse_bed',
            label: 'Sleep in Bed',
            type: InteriorStationType.bed,
            hitbox: ui.Rect.fromLTWH(ox + 16, oy + 42, 60, 70),
          ),
          InteriorStation(
            id: 'farmhouse_wardrobe',
            label: 'Change Outfit (Wardrobe)',
            type: InteriorStationType.wardrobe,
            hitbox: ui.Rect.fromLTWH(ox + 82, oy + 40, 44, 42),
          ),
          InteriorStation(
            id: 'farmhouse_fridge',
            label: 'Open Refrigerator',
            type: InteriorStationType.fridge,
            hitbox: ui.Rect.fromLTWH(ox + 136, oy + 40, 36, 44),
          ),
          InteriorStation(
            id: 'farmhouse_counter',
            label: 'Cook at Kitchen Counter',
            type: InteriorStationType.stove,
            hitbox: ui.Rect.fromLTWH(ox + 172, oy + 40, 46, 46),
          ),
          InteriorStation(
            id: 'farmhouse_stove',
            label: 'Cook at Kitchen Stove',
            type: InteriorStationType.stove,
            hitbox: ui.Rect.fromLTWH(ox + 218, oy + 40, 54, 48),
          ),
          InteriorStation(
            id: 'farmhouse_sink',
            label: 'Wash Hands & Face',
            type: InteriorStationType.sink,
            hitbox: ui.Rect.fromLTWH(ox + 14, oy + 136, 34, 40),
          ),
          InteriorStation(
            id: 'farmhouse_shower',
            label: 'Take Warm Shower',
            type: InteriorStationType.shower,
            hitbox: ui.Rect.fromLTWH(ox + 48, oy + 134, 42, 42),
          ),
          InteriorStation(
            id: 'farmhouse_storage',
            label: 'Open Farm Storage Chest',
            type: InteriorStationType.storage,
            hitbox: ui.Rect.fromLTWH(ox + 226, oy + 98, 48, 44),
          ),
          InteriorStation(
            id: 'farmhouse_exit',
            label: 'Exit Outside',
            type: InteriorStationType.exitDoor,
            hitbox: ui.Rect.fromLTWH(ox + 121, oy + 194, 48, 28),
          ),
        ],
      ),
    );

    // 2. General Store / Commercial Shop
    register(
      BuildingInteriorDef(
        buildingId: 'general_store',
        title: 'General Store',
        exteriorDoorZone: const ui.Rect.fromLTWH(574, 214, 46, 26),
        exteriorReturnPosition: vector_math.Vector2(597, 246),
        roomOrigin: _sharedOrigin,
        roomSize: _storeSize,
        spawnPosition: vector_math.Vector2(ox + 135, oy + 172),
        floorColor: const ui.Color(0xFFD2B082),
        rugColor: const ui.Color(0xFF4F7A54),
        wallColor: const ui.Color(0xFFFFF3D6),
        furnitureSolids: const <ui.Rect>[
          ui.Rect.fromLTWH(ox + 72, oy + 54, 126, 28),
          ui.Rect.fromLTWH(ox + 20, oy + 48, 36, 72),
          ui.Rect.fromLTWH(ox + 214, oy + 48, 36, 72),
          ui.Rect.fromLTWH(ox + 22, oy + 146, 26, 20),
        ],
        furnitureItems: const <InteriorFurnitureItem>[
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.counter,
            bounds: ui.Rect.fromLTWH(ox + 72, oy + 54, 126, 28),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.shelf,
            bounds: ui.Rect.fromLTWH(ox + 20, oy + 48, 36, 72),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.shelf,
            bounds: ui.Rect.fromLTWH(ox + 214, oy + 48, 36, 72),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.basket,
            bounds: ui.Rect.fromLTWH(ox + 22, oy + 146, 26, 20),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.lamp,
            bounds: ui.Rect.fromLTWH(ox + 228, oy + 150, 14, 18),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.plant,
            bounds: ui.Rect.fromLTWH(ox + 204, oy + 150, 16, 20),
          ),
        ],
        attendants: <InteriorAttendant>[
          InteriorAttendant(
            id: 'attendant_mina',
            name: 'Clerk Mina',
            roleTitle: 'Store Clerk',
            position: vector_math.Vector2(ox + 135, oy + 44),
            shirtColor: const ui.Color(0xFF4F7A54),
            hairColor: const ui.Color(0xFF3A251B),
            skinColor: const ui.Color(0xFFF3C6A5),
            greeting: 'Welcome in! Browse fresh seeds and supplies anytime.',
            isFemale: true,
          ),
        ],
        stations: const <InteriorStation>[
          InteriorStation(
            id: 'store_counter',
            label: 'Shop with Clerk Mina',
            type: InteriorStationType.shopCounter,
            hitbox: ui.Rect.fromLTWH(ox + 68, oy + 50, 134, 52),
          ),
          InteriorStation(
            id: 'store_exit',
            label: 'Exit Outside',
            type: InteriorStationType.exitDoor,
            hitbox: ui.Rect.fromLTWH(ox + 111, oy + 182, 48, 28),
          ),
        ],
      ),
    );

    // 3. Town Supermarket
    register(
      BuildingInteriorDef(
        buildingId: 'supermarket',
        title: 'Supermarket',
        exteriorDoorZone: const ui.Rect.fromLTWH(1007, 198, 46, 28),
        exteriorReturnPosition: vector_math.Vector2(1030, 232),
        roomOrigin: _sharedOrigin,
        roomSize: const ui.Size(290, 220),
        spawnPosition: vector_math.Vector2(ox + 145, oy + 180),
        floorColor: const ui.Color(0xFFE7DFD1),
        rugColor: const ui.Color(0xFF3A7D5C),
        wallColor: const ui.Color(0xFFF6F9F2),
        furnitureSolids: const <ui.Rect>[
          ui.Rect.fromLTWH(ox + 78, oy + 52, 134, 28),
          ui.Rect.fromLTWH(ox + 18, oy + 52, 40, 86),
          ui.Rect.fromLTWH(ox + 232, oy + 52, 40, 86),
          ui.Rect.fromLTWH(ox + 22, oy + 150, 32, 22),
          ui.Rect.fromLTWH(ox + 240, oy + 152, 28, 24),
        ],
        furnitureItems: const <InteriorFurnitureItem>[
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.checkoutBelt,
            bounds: ui.Rect.fromLTWH(ox + 78, oy + 52, 134, 28),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.shelf,
            bounds: ui.Rect.fromLTWH(ox + 18, oy + 52, 40, 86),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.shelf,
            bounds: ui.Rect.fromLTWH(ox + 232, oy + 52, 40, 86),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.basket,
            bounds: ui.Rect.fromLTWH(ox + 22, oy + 150, 32, 22),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.glassDisplay,
            bounds: ui.Rect.fromLTWH(ox + 240, oy + 152, 28, 24),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.plant,
            bounds: ui.Rect.fromLTWH(ox + 218, oy + 154, 16, 20),
          ),
        ],
        attendants: <InteriorAttendant>[
          InteriorAttendant(
            id: 'attendant_elena',
            name: 'Cashier Elena',
            roleTitle: 'Supermarket Cashier',
            position: vector_math.Vector2(ox + 145, oy + 42),
            shirtColor: const ui.Color(0xFF3A7D5C),
            hairColor: const ui.Color(0xFF7B4426),
            skinColor: const ui.Color(0xFFEEC1A0),
            greeting: 'Fresh feed bags and tree saplings are in aisle one!',
            isFemale: true,
          ),
        ],
        stations: const <InteriorStation>[
          InteriorStation(
            id: 'supermarket_shelf_left',
            label: 'Browse Farm & Feed Aisle',
            type: InteriorStationType.supermarketShelf,
            hitbox: ui.Rect.fromLTWH(ox + 14, oy + 48, 56, 94),
          ),
          InteriorStation(
            id: 'supermarket_shelf_right',
            label: 'Browse Kitchen & Supply Aisle',
            type: InteriorStationType.supermarketShelf,
            hitbox: ui.Rect.fromLTWH(ox + 220, oy + 48, 56, 94),
          ),
          InteriorStation(
            id: 'supermarket_checkout',
            label: 'Checkout with Cashier Elena',
            type: InteriorStationType.supermarketCheckout,
            hitbox: ui.Rect.fromLTWH(ox + 72, oy + 48, 146, 54),
          ),
          InteriorStation(
            id: 'supermarket_exit',
            label: 'Exit Outside',
            type: InteriorStationType.exitDoor,
            hitbox: ui.Rect.fromLTWH(ox + 121, oy + 190, 48, 28),
          ),
        ],
      ),
    );

    // 4. Town Restaurant / Cozy Bistro
    register(
      BuildingInteriorDef(
        buildingId: 'restaurant',
        title: 'Cozy Bistro',
        exteriorDoorZone: const ui.Rect.fromLTWH(1305, 198, 46, 28),
        exteriorReturnPosition: vector_math.Vector2(1328, 232),
        roomOrigin: _sharedOrigin,
        roomSize: const ui.Size(270, 210),
        spawnPosition: vector_math.Vector2(ox + 135, oy + 172),
        floorColor: const ui.Color(0xFFC89B6C),
        rugColor: const ui.Color(0xFF9E4B3B),
        wallColor: const ui.Color(0xFFFFF1DC),
        furnitureSolids: const <ui.Rect>[
          ui.Rect.fromLTWH(ox + 68, oy + 52, 134, 28),
          ui.Rect.fromLTWH(ox + 22, oy + 44, 36, 32),
          ui.Rect.fromLTWH(ox + 26, oy + 104, 48, 34),
          ui.Rect.fromLTWH(ox + 196, oy + 104, 48, 34),
          ui.Rect.fromLTWH(ox + 216, oy + 44, 30, 32),
        ],
        furnitureItems: const <InteriorFurnitureItem>[
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.counter,
            bounds: ui.Rect.fromLTWH(ox + 68, oy + 52, 134, 28),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.stove,
            bounds: ui.Rect.fromLTWH(ox + 22, oy + 44, 36, 32),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.fridge,
            bounds: ui.Rect.fromLTWH(ox + 216, oy + 44, 30, 32),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.menuBoard,
            bounds: ui.Rect.fromLTWH(ox + 114, oy + 8, 42, 22),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.table,
            bounds: ui.Rect.fromLTWH(ox + 26, oy + 104, 48, 34),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.table,
            bounds: ui.Rect.fromLTWH(ox + 196, oy + 104, 48, 34),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.chair,
            bounds: ui.Rect.fromLTWH(ox + 14, oy + 114, 10, 14),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.chair,
            bounds: ui.Rect.fromLTWH(ox + 76, oy + 114, 10, 14),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.chair,
            bounds: ui.Rect.fromLTWH(ox + 184, oy + 114, 10, 14),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.chair,
            bounds: ui.Rect.fromLTWH(ox + 246, oy + 114, 10, 14),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.lamp,
            bounds: ui.Rect.fromLTWH(ox + 24, oy + 156, 14, 16),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.plant,
            bounds: ui.Rect.fromLTWH(ox + 232, oy + 154, 16, 20),
          ),
        ],
        attendants: <InteriorAttendant>[
          InteriorAttendant(
            id: 'attendant_omar',
            name: 'Chef Omar',
            roleTitle: 'Head Chef',
            position: vector_math.Vector2(ox + 135, oy + 42),
            shirtColor: const ui.Color(0xFFF6F4EE),
            hairColor: const ui.Color(0xFF2B1D16),
            skinColor: const ui.Color(0xFFDDA983),
            greeting:
                'Hot plates and freshly baked loaves ready whenever you are!',
          ),
          InteriorAttendant(
            id: 'attendant_dina',
            name: 'Server Dina',
            roleTitle: 'Bistro Server',
            position: vector_math.Vector2(ox + 174, oy + 126),
            shirtColor: const ui.Color(0xFF9E4B3B),
            hairColor: const ui.Color(0xFF4A2C1D),
            skinColor: const ui.Color(0xFFF3C6A5),
            greeting:
                'Have a seat anytime! Our Cozy Bistro menu is served fresh.',
            isFemale: true,
          ),
        ],
        stations: const <InteriorStation>[
          InteriorStation(
            id: 'restaurant_counter',
            label: 'Order from Chef Omar',
            type: InteriorStationType.restaurantCounter,
            hitbox: ui.Rect.fromLTWH(ox + 64, oy + 48, 142, 54),
          ),
          InteriorStation(
            id: 'restaurant_dining',
            label: 'View Menu (Server Dina)',
            type: InteriorStationType.restaurantCounter,
            hitbox: ui.Rect.fromLTWH(ox + 162, oy + 100, 62, 48),
          ),
          InteriorStation(
            id: 'restaurant_exit',
            label: 'Exit Outside',
            type: InteriorStationType.exitDoor,
            hitbox: ui.Rect.fromLTWH(ox + 111, oy + 182, 48, 28),
          ),
        ],
      ),
    );

    // 5. Worker Hiring Office
    register(
      BuildingInteriorDef(
        buildingId: 'hiring_office',
        title: 'Hiring Office',
        exteriorDoorZone: const ui.Rect.fromLTWH(997, 380, 46, 28),
        exteriorReturnPosition: vector_math.Vector2(1020, 412),
        roomOrigin: _sharedOrigin,
        roomSize: const ui.Size(260, 210),
        spawnPosition: vector_math.Vector2(ox + 130, oy + 172),
        floorColor: const ui.Color(0xFFD0B68F),
        rugColor: const ui.Color(0xFF4F7A54),
        wallColor: const ui.Color(0xFFF3EFE4),
        furnitureSolids: const <ui.Rect>[
          ui.Rect.fromLTWH(ox + 70, oy + 52, 120, 28),
          ui.Rect.fromLTWH(ox + 22, oy + 56, 32, 60),
          ui.Rect.fromLTWH(ox + 206, oy + 56, 32, 60),
          ui.Rect.fromLTWH(ox + 24, oy + 146, 36, 18),
        ],
        furnitureItems: const <InteriorFurnitureItem>[
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.counter,
            bounds: ui.Rect.fromLTWH(ox + 70, oy + 52, 120, 28),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.jobBoard,
            bounds: ui.Rect.fromLTWH(ox + 22, oy + 56, 32, 60),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.filingCabinet,
            bounds: ui.Rect.fromLTWH(ox + 206, oy + 56, 32, 60),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.bench,
            bounds: ui.Rect.fromLTWH(ox + 24, oy + 146, 36, 18),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.lamp,
            bounds: ui.Rect.fromLTWH(ox + 216, oy + 148, 14, 18),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.plant,
            bounds: ui.Rect.fromLTWH(ox + 194, oy + 148, 16, 20),
          ),
        ],
        attendants: <InteriorAttendant>[
          InteriorAttendant(
            id: 'attendant_hina',
            name: 'Ms. Hina',
            roleTitle: 'Town Coordinator',
            position: vector_math.Vector2(ox + 130, oy + 42),
            shirtColor: const ui.Color(0xFF4F7A54),
            hairColor: const ui.Color(0xFF281C15),
            skinColor: const ui.Color(0xFFE7BA95),
            greeting: 'Skilled farmhands and carers are ready to help your homestead.',
            isFemale: true,
          ),
        ],
        stations: const <InteriorStation>[
          InteriorStation(
            id: 'hiring_desk',
            label: 'Hire Workers (Ms. Hina)',
            type: InteriorStationType.hiringDesk,
            hitbox: ui.Rect.fromLTWH(ox + 64, oy + 48, 132, 54),
          ),
          InteriorStation(
            id: 'hiring_board',
            label: 'Inspect Job Board',
            type: InteriorStationType.hiringDesk,
            hitbox: ui.Rect.fromLTWH(ox + 16, oy + 52, 46, 68),
          ),
          InteriorStation(
            id: 'hiring_exit',
            label: 'Exit Outside',
            type: InteriorStationType.exitDoor,
            hitbox: ui.Rect.fromLTWH(ox + 106, oy + 182, 48, 28),
          ),
        ],
      ),
    );

    // 6. Town Bank
    register(
      BuildingInteriorDef(
        buildingId: 'town_bank',
        title: 'Town Bank',
        exteriorDoorZone: const ui.Rect.fromLTWH(1173, 380, 46, 28),
        exteriorReturnPosition: vector_math.Vector2(1196, 412),
        roomOrigin: _sharedOrigin,
        roomSize: const ui.Size(260, 210),
        spawnPosition: vector_math.Vector2(ox + 130, oy + 172),
        floorColor: const ui.Color(0xFFDAD4C8),
        rugColor: const ui.Color(0xFFB38632),
        wallColor: const ui.Color(0xFFF6F2E9),
        furnitureSolids: const <ui.Rect>[
          ui.Rect.fromLTWH(ox + 66, oy + 52, 128, 30),
          ui.Rect.fromLTWH(ox + 20, oy + 52, 32, 32),
          ui.Rect.fromLTWH(ox + 208, oy + 52, 32, 48),
          ui.Rect.fromLTWH(ox + 22, oy + 146, 40, 18),
        ],
        furnitureItems: const <InteriorFurnitureItem>[
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.counter,
            bounds: ui.Rect.fromLTWH(ox + 66, oy + 52, 128, 30),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.safe,
            bounds: ui.Rect.fromLTWH(ox + 20, oy + 52, 32, 32),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.filingCabinet,
            bounds: ui.Rect.fromLTWH(ox + 208, oy + 52, 32, 48),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.bench,
            bounds: ui.Rect.fromLTWH(ox + 22, oy + 146, 40, 18),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.plant,
            bounds: ui.Rect.fromLTWH(ox + 220, oy + 148, 16, 20),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.lamp,
            bounds: ui.Rect.fromLTWH(ox + 202, oy + 150, 14, 18),
          ),
        ],
        attendants: <InteriorAttendant>[
          InteriorAttendant(
            id: 'attendant_tariq',
            name: 'Teller Tariq',
            roleTitle: 'Town Banker',
            position: vector_math.Vector2(ox + 130, oy + 42),
            shirtColor: const ui.Color(0xFF3E5266),
            hairColor: const ui.Color(0xFF32231B),
            skinColor: const ui.Color(0xFFDDB08D),
            greeting: 'Your savings vault and town ledger are in safe hands.',
          ),
        ],
        stations: const <InteriorStation>[
          InteriorStation(
            id: 'bank_counter',
            label: 'Town Bank (Teller Tariq)',
            type: InteriorStationType.bankCounter,
            hitbox: ui.Rect.fromLTWH(ox + 62, oy + 48, 136, 56),
          ),
          InteriorStation(
            id: 'bank_exit',
            label: 'Exit Outside',
            type: InteriorStationType.exitDoor,
            hitbox: ui.Rect.fromLTWH(ox + 106, oy + 182, 48, 28),
          ),
        ],
      ),
    );

    // 7. Town Clinic / Hospital
    register(
      BuildingInteriorDef(
        buildingId: 'town_hospital',
        title: 'Town Clinic',
        exteriorDoorZone: const ui.Rect.fromLTWH(1313, 380, 46, 28),
        exteriorReturnPosition: vector_math.Vector2(1336, 412),
        roomOrigin: _sharedOrigin,
        roomSize: const ui.Size(260, 210),
        spawnPosition: vector_math.Vector2(ox + 130, oy + 172),
        floorColor: const ui.Color(0xFFE7EFF2),
        rugColor: const ui.Color(0xFF4FA2B8),
        wallColor: const ui.Color(0xFFFFFFFF),
        furnitureSolids: const <ui.Rect>[
          ui.Rect.fromLTWH(ox + 22, oy + 50, 44, 58),
          ui.Rect.fromLTWH(ox + 168, oy + 52, 68, 28),
          ui.Rect.fromLTWH(ox + 104, oy + 52, 34, 48),
          ui.Rect.fromLTWH(ox + 88, oy + 48, 8, 66),
          ui.Rect.fromLTWH(ox + 196, oy + 146, 40, 18),
        ],
        furnitureItems: const <InteriorFurnitureItem>[
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.bed,
            bounds: ui.Rect.fromLTWH(ox + 22, oy + 50, 44, 58),
            accentColor: ui.Color(0xFF4FA2B8),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.partition,
            bounds: ui.Rect.fromLTWH(ox + 88, oy + 48, 8, 66),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.medicalCabinet,
            bounds: ui.Rect.fromLTWH(ox + 104, oy + 52, 34, 48),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.counter,
            bounds: ui.Rect.fromLTWH(ox + 168, oy + 52, 68, 28),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.bench,
            bounds: ui.Rect.fromLTWH(ox + 196, oy + 146, 40, 18),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.plant,
            bounds: ui.Rect.fromLTWH(ox + 22, oy + 150, 16, 20),
          ),
        ],
        attendants: <InteriorAttendant>[
          InteriorAttendant(
            id: 'attendant_sana',
            name: 'Dr. Sana',
            roleTitle: 'Town Doctor',
            position: vector_math.Vector2(ox + 72, oy + 44),
            shirtColor: const ui.Color(0xFFFFFFFF),
            hairColor: const ui.Color(0xFF261A14),
            skinColor: const ui.Color(0xFFE9BF9B),
            greeting: 'Take a breather whenever farm work leaves you tired!',
            isFemale: true,
          ),
          InteriorAttendant(
            id: 'attendant_nadia',
            name: 'Nurse Nadia',
            roleTitle: 'Clinic Receptionist',
            position: vector_math.Vector2(ox + 202, oy + 42),
            shirtColor: const ui.Color(0xFF4FA2B8),
            hairColor: const ui.Color(0xFF3A2419),
            skinColor: const ui.Color(0xFFF2C6A3),
            greeting: 'Check in anytime for a rest or tonic checkup.',
            isFemale: true,
          ),
        ],
        stations: const <InteriorStation>[
          InteriorStation(
            id: 'clinic_care',
            label: 'Examination Bed Rest',
            type: InteriorStationType.hospitalBed,
            hitbox: ui.Rect.fromLTWH(ox + 18, oy + 48, 68, 74),
          ),
          InteriorStation(
            id: 'clinic_doctor',
            label: 'Clinic Reception & Care',
            type: InteriorStationType.hospitalBed,
            hitbox: ui.Rect.fromLTWH(ox + 164, oy + 48, 76, 54),
          ),
          InteriorStation(
            id: 'clinic_exit',
            label: 'Exit Outside',
            type: InteriorStationType.exitDoor,
            hitbox: ui.Rect.fromLTWH(ox + 106, oy + 182, 48, 28),
          ),
        ],
      ),
    );

    // 8. Police Station
    register(
      BuildingInteriorDef(
        buildingId: 'police_station',
        title: 'Police Station',
        exteriorDoorZone: const ui.Rect.fromLTWH(1174, 544, 46, 28),
        exteriorReturnPosition: vector_math.Vector2(1197, 578),
        roomOrigin: _sharedOrigin,
        roomSize: const ui.Size(260, 210),
        spawnPosition: vector_math.Vector2(ox + 130, oy + 172),
        floorColor: const ui.Color(0xFFD2D8E0),
        rugColor: const ui.Color(0xFF3E5F8A),
        wallColor: const ui.Color(0xFFEFF3F8),
        furnitureSolids: const <ui.Rect>[
          ui.Rect.fromLTWH(ox + 70, oy + 52, 120, 28),
          ui.Rect.fromLTWH(ox + 20, oy + 56, 32, 52),
          ui.Rect.fromLTWH(ox + 208, oy + 56, 30, 38),
          ui.Rect.fromLTWH(ox + 196, oy + 146, 40, 18),
        ],
        furnitureItems: const <InteriorFurnitureItem>[
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.counter,
            bounds: ui.Rect.fromLTWH(ox + 70, oy + 52, 120, 28),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.noticeBoard,
            bounds: ui.Rect.fromLTWH(ox + 20, oy + 56, 32, 52),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.filingCabinet,
            bounds: ui.Rect.fromLTWH(ox + 208, oy + 56, 30, 38),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.bench,
            bounds: ui.Rect.fromLTWH(ox + 196, oy + 146, 40, 18),
          ),
          InteriorFurnitureItem(
            kind: InteriorFurnitureKind.plant,
            bounds: ui.Rect.fromLTWH(ox + 24, oy + 150, 16, 20),
          ),
        ],
        attendants: <InteriorAttendant>[
          InteriorAttendant(
            id: 'attendant_bilal',
            name: 'Officer Bilal',
            roleTitle: 'Town Constable',
            position: vector_math.Vector2(ox + 130, oy + 42),
            shirtColor: const ui.Color(0xFF3E5F8A),
            hairColor: const ui.Color(0xFF231814),
            skinColor: const ui.Color(0xFFD8A47F),
            greeting: 'Neighborhood streets and play areas are safe and peaceful today!',
          ),
        ],
        stations: const <InteriorStation>[
          InteriorStation(
            id: 'police_desk',
            label: 'Community Help (Officer Bilal)',
            type: InteriorStationType.policeDesk,
            hitbox: ui.Rect.fromLTWH(ox + 64, oy + 48, 132, 54),
          ),
          InteriorStation(
            id: 'police_board',
            label: 'Community Notice & Lost Tools',
            type: InteriorStationType.policeDesk,
            hitbox: ui.Rect.fromLTWH(ox + 16, oy + 52, 44, 62),
          ),
          InteriorStation(
            id: 'police_exit',
            label: 'Exit Outside',
            type: InteriorStationType.exitDoor,
            hitbox: ui.Rect.fromLTWH(ox + 106, oy + 182, 48, 28),
          ),
        ],
      ),
    );
  }

  void register(BuildingInteriorDef def) {
    _defs[def.buildingId] = def;
  }

  BuildingInteriorDef? byId(String id) => _defs[id];

  /// Returns the building whose front door step overlaps [playerRect].
  BuildingInteriorDef? doorNear(ui.Rect playerRect) {
    for (final def in _defs.values) {
      if (def.exteriorDoorZone.overlaps(playerRect)) {
        return def;
      }
    }
    return null;
  }

  List<BuildingInteriorDef> get all => List.unmodifiable(_defs.values);
}

/// Renders the active building interior room (walls, planks, rug, windows,
/// cozy furniture, and glowing exit doormat).
class InteriorSceneComponent extends PositionComponent {
  InteriorSceneComponent({required this.def})
    : super(
        position: vector_math.Vector2(def.roomOrigin.dx, def.roomOrigin.dy),
        size: vector_math.Vector2(def.roomSize.width, def.roomSize.height),
        priority: 100,
      );

  final BuildingInteriorDef def;
  double _elapsed = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
  }

  static final ui.Paint _paint = ui.Paint();
  static final ui.Paint _outlinePaint = ui.Paint()
    ..color = const ui.Color(0xFF2B2118)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.4;

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;

    _paint.color = const ui.Color(0xFF1B1612);
    canvas.drawRect(ui.Rect.fromLTWH(-400, -400, w + 800, h + 800), _paint);

    final roomRect = ui.Rect.fromLTWH(0, 0, w, h);
    _paint.color = def.floorColor;
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(roomRect, const ui.Radius.circular(6)),
      _paint,
    );

    final isTiled =
        def.buildingId == 'supermarket' ||
        def.buildingId == 'town_bank' ||
        def.buildingId == 'town_hospital' ||
        def.buildingId == 'police_station';
    _paint.color = isTiled
        ? const ui.Color(0x16000000)
        : const ui.Color(0x1C3E2723);
    if (isTiled) {
      for (double x = 16; x < w - 8; x += 22) {
        canvas.drawLine(
          ui.Offset(x, 42),
          ui.Offset(x, h - 8),
          _paint..strokeWidth = 0.8,
        );
      }
      for (double y = 46; y < h - 8; y += 20) {
        canvas.drawLine(
          ui.Offset(8, y),
          ui.Offset(w - 8, y),
          _paint..strokeWidth = 0.8,
        );
      }
    } else {
      for (double y = 46; y < h - 8; y += 14) {
        canvas.drawLine(
          ui.Offset(8, y),
          ui.Offset(w - 8, y),
          _paint..strokeWidth = 1.0,
        );
      }
    }

    _paint.color = def.wallColor;
    canvas.drawRect(ui.Rect.fromLTWH(0, 0, w, 40), _paint);
    _paint.color = switch (def.buildingId) {
      'town_hospital' => const ui.Color(0xFF4FA2B8),
      'police_station' => const ui.Color(0xFF3E5F8A),
      'town_bank' => const ui.Color(0xFFB38632),
      'restaurant' => const ui.Color(0xFF9E4B3B),
      'supermarket' => const ui.Color(0xFF3A7D5C),
      _ => const ui.Color(0xFF7D5A44),
    };
    canvas.drawRect(ui.Rect.fromLTWH(0, 34, w, 7), _paint);

    if (def.buildingId == 'town_hospital') {
      _paint.color = const ui.Color(0xFFE53935);
      canvas.drawRect(ui.Rect.fromLTWH(w * 0.5 - 2, 9, 4, 14), _paint);
      canvas.drawRect(ui.Rect.fromLTWH(w * 0.5 - 7, 14, 14, 4), _paint);
    } else if (def.buildingId == 'town_bank') {
      _paint.color = const ui.Color(0xFFFFD54F);
      canvas.drawCircle(ui.Offset(w * 0.5, 16), 8, _paint);
      canvas.drawCircle(ui.Offset(w * 0.5, 16), 8, _outlinePaint);
    } else if (def.buildingId == 'police_station') {
      _paint.color = const ui.Color(0xFFFFD54F);
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromCenter(
            center: ui.Offset(w * 0.5, 16),
            width: 12,
            height: 14,
          ),
          const ui.Radius.circular(3),
        ),
        _paint,
      );
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromCenter(
            center: ui.Offset(w * 0.5, 16),
            width: 12,
            height: 14,
          ),
          const ui.Radius.circular(3),
        ),
        _outlinePaint,
      );
    }

    for (final wx in <double>[w * 0.36, w * 0.64]) {
      final winRect = ui.Rect.fromCenter(
        center: ui.Offset(wx, 18),
        width: 24,
        height: 16,
      );
      _paint.color = const ui.Color(0xFFA9DFF9);
      canvas.drawRect(winRect, _paint);
      canvas.drawRect(winRect, _outlinePaint);
      canvas.drawLine(
        ui.Offset(winRect.center.dx, winRect.top),
        ui.Offset(winRect.center.dx, winRect.bottom),
        _outlinePaint,
      );
    }

    final rugRect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromCenter(
        center: ui.Offset(w * 0.5, h * 0.64),
        width: w * 0.44,
        height: h * 0.34,
      ),
      const ui.Radius.circular(6),
    );
    _paint.color = def.rugColor;
    canvas.drawRRect(rugRect, _paint);
    _paint.color = const ui.Color(0x45FFF8E7);
    canvas.drawRRect(rugRect.deflate(4), _paint);

    _drawFurniture(canvas);
    _drawAttendants(canvas);

    for (final station in def.stations) {
      if (station.type == InteriorStationType.exitDoor) {
        final local = station.hitbox.shift(
          ui.Offset(-def.roomOrigin.dx, -def.roomOrigin.dy),
        );
        final mat = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(
            local.left + 4,
            local.bottom - 14,
            local.width - 8,
            12,
          ),
          const ui.Radius.circular(3),
        );
        _paint.color = const ui.Color(0xFFE6B554);
        canvas.drawRRect(mat, _paint);
        canvas.drawRRect(mat, _outlinePaint);
      }
    }

    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(roomRect, const ui.Radius.circular(6)),
      _outlinePaint,
    );
  }

  void _drawFurniture(ui.Canvas canvas) {
    final ox = def.roomOrigin.dx;
    final oy = def.roomOrigin.dy;

    if (def.furnitureItems.isNotEmpty) {
      for (final item in def.furnitureItems) {
        final local = item.bounds.shift(ui.Offset(-ox, -oy));
        _drawFurniturePiece(canvas, item, local);
      }
      return;
    }

    for (int i = 0; i < def.furnitureSolids.length; i++) {
      final local = def.furnitureSolids[i].shift(ui.Offset(-ox, -oy));
      _paint.color = const ui.Color(0xFF795548);
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(local, const ui.Radius.circular(3)),
        _paint,
      );
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(local, const ui.Radius.circular(3)),
        _outlinePaint,
      );
    }
  }

  void _drawFurniturePiece(
    ui.Canvas canvas,
    InteriorFurnitureItem item,
    ui.Rect local,
  ) {
    final rrect = ui.RRect.fromRectAndRadius(
      local,
      const ui.Radius.circular(3),
    );
    switch (item.kind) {
      case InteriorFurnitureKind.bed:
        _paint.color = const ui.Color(0xFF6D4C3D);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFFFFFCF5);
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(
            ui.Rect.fromLTWH(
              local.left + 4,
              local.top + 4,
              local.width - 8,
              14,
            ),
            const ui.Radius.circular(2),
          ),
          _paint,
        );
        _paint.color = item.accentColor ?? def.rugColor;
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(
            ui.Rect.fromLTWH(
              local.left + 3,
              local.top + 20,
              local.width - 6,
              local.height - 24,
            ),
            const ui.Radius.circular(3),
          ),
          _paint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.wardrobe:
        _paint.color = const ui.Color(0xFF784E32);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFF966745);
        canvas.drawRect(
          ui.Rect.fromLTWH(
            local.left + 3,
            local.top + 3,
            local.width / 2 - 4,
            local.height - 6,
          ),
          _paint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(
            local.center.dx + 1,
            local.top + 3,
            local.width / 2 - 4,
            local.height - 6,
          ),
          _paint,
        );
        _paint.color = const ui.Color(0xFFE5C158);
        canvas.drawCircle(
          ui.Offset(local.center.dx - 2, local.center.dy),
          1.4,
          _paint,
        );
        canvas.drawCircle(
          ui.Offset(local.center.dx + 2, local.center.dy),
          1.4,
          _paint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.fridge:
        _paint.color = const ui.Color(0xFFE7EFF2);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFFB5C7CE);
        canvas.drawLine(
          ui.Offset(local.left + 2, local.top + 11),
          ui.Offset(local.right - 2, local.top + 11),
          _outlinePaint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.stove:
        _paint.color = const ui.Color(0xFF565E66);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFF282D33);
        canvas.drawCircle(
          ui.Offset(local.left + 12, local.top + 10),
          4,
          _paint,
        );
        canvas.drawCircle(
          ui.Offset(local.right - 12, local.top + 10),
          4,
          _paint,
        );
        _paint.color = const ui.Color(0xFFD98236);
        canvas.drawRect(
          ui.Rect.fromLTWH(
            local.left + 8,
            local.bottom - 10,
            local.width - 16,
            6,
          ),
          _paint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.table:
        _paint.color = const ui.Color(0xFF9C6943);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFFBA8559);
        canvas.drawRect(
          ui.Rect.fromLTWH(
            local.left + 4,
            local.top + 4,
            local.width - 8,
            local.height - 10,
          ),
          _paint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.chair:
        _paint.color = const ui.Color(0xFF835535);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFFC29B6B);
        canvas.drawRect(
          ui.Rect.fromLTWH(
            local.left + 2,
            local.top + 3,
            local.width - 4,
            local.height - 6,
          ),
          _paint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.lamp:
        final pulse = 0.28 + 0.1 * math.sin(_elapsed * 3.0);
        _paint.color = ui.Color.fromRGBO(255, 224, 130, pulse);
        canvas.drawCircle(local.center, local.width * 1.15, _paint);
        _paint.color = const ui.Color(0xFF5D4037);
        canvas.drawRect(
          ui.Rect.fromLTWH(
            local.center.dx - 1.5,
            local.top + 7,
            3,
            local.height - 7,
          ),
          _paint,
        );
        _paint.color = const ui.Color(0xFFFFD56A);
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(
            ui.Rect.fromLTWH(local.left + 1, local.top, local.width - 2, 8),
            const ui.Radius.circular(2),
          ),
          _paint,
        );
      case InteriorFurnitureKind.storageChest:
        _paint.color = const ui.Color(0xFF8A5430);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFFE0B44A);
        canvas.drawRect(
          ui.Rect.fromLTWH(
            local.left + 2,
            local.center.dy - 1,
            local.width - 4,
            3,
          ),
          _paint,
        );
        canvas.drawRect(
          ui.Rect.fromCenter(center: local.center, width: 6, height: 6),
          _paint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.counter:
        _paint.color = const ui.Color(0xFF8C5D3C);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFFA97752);
        canvas.drawRect(
          ui.Rect.fromLTWH(local.left + 2, local.top + 2, local.width - 4, 8),
          _paint,
        );
        _paint.color = const ui.Color(0xFFD89A24);
        canvas.drawRect(
          ui.Rect.fromLTWH(local.center.dx - 10, local.top + 5, 20, 12),
          _paint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.shelf:
        _paint.color = const ui.Color(0xFF795548);
        canvas.drawRRect(rrect, _paint);
        for (double rowY = local.top + 6; rowY < local.bottom - 8; rowY += 16) {
          _paint.color = const ui.Color(0xFFA1785A);
          canvas.drawRect(
            ui.Rect.fromLTWH(local.left + 3, rowY, local.width - 6, 4),
            _paint,
          );
          _paint.color = const ui.Color(0xFF66BB6A);
          canvas.drawRect(
            ui.Rect.fromLTWH(local.left + 5, rowY - 4, 6, 4),
            _paint,
          );
          _paint.color = const ui.Color(0xFFFFB74D);
          canvas.drawRect(
            ui.Rect.fromLTWH(local.right - 11, rowY - 4, 6, 4),
            _paint,
          );
        }
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.basket:
        _paint.color = const ui.Color(0xFFC28E4C);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFFE65100);
        canvas.drawCircle(
          ui.Offset(local.left + 8, local.center.dy),
          3.2,
          _paint,
        );
        _paint.color = const ui.Color(0xFF66BB6A);
        canvas.drawCircle(
          ui.Offset(local.right - 8, local.center.dy),
          3.2,
          _paint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.jobBoard:
      case InteriorFurnitureKind.noticeBoard:
        _paint.color = const ui.Color(0xFF6D4C41);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFFD7CCC8);
        canvas.drawRect(local.deflate(4), _paint);
        _paint.color = const ui.Color(0xFFFFF59D);
        canvas.drawRect(
          ui.Rect.fromLTWH(local.left + 6, local.top + 8, 8, 10),
          _paint,
        );
        _paint.color = const ui.Color(0xFF90CAF9);
        canvas.drawRect(
          ui.Rect.fromLTWH(local.left + 16, local.top + 10, 9, 10),
          _paint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.safe:
        _paint.color = const ui.Color(0xFF455A64);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFFCFD8DC);
        canvas.drawCircle(local.center, 5.5, _paint);
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.bench:
        _paint.color = const ui.Color(0xFF7A4E2D);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFFB37D4D);
        canvas.drawRect(
          ui.Rect.fromLTWH(
            local.left + 2,
            local.top + 3,
            local.width - 4,
            local.height - 7,
          ),
          _paint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.plant:
        _paint.color = const ui.Color(0xFFB55D3C);
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(
            ui.Rect.fromLTWH(
              local.left + 3,
              local.bottom - 8,
              local.width - 6,
              8,
            ),
            const ui.Radius.circular(2),
          ),
          _paint,
        );
        _paint.color = const ui.Color(0xFF43A047);
        canvas.drawCircle(
          ui.Offset(local.center.dx, local.top + 7),
          6.2,
          _paint,
        );
        _paint.color = const ui.Color(0xFF66BB6A);
        canvas.drawCircle(
          ui.Offset(local.center.dx - 2, local.top + 5),
          3.6,
          _paint,
        );
        canvas.drawCircle(
          ui.Offset(local.center.dx, local.top + 7),
          6.2,
          _outlinePaint,
        );
      case InteriorFurnitureKind.medicalCabinet:
        _paint.color = const ui.Color(0xFFF3F8FA);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFF4FA2B8);
        canvas.drawRect(
          ui.Rect.fromLTWH(local.left + 3, local.top + 4, local.width - 6, 12),
          _paint,
        );
        _paint.color = const ui.Color(0xFFE53935);
        canvas.drawRect(
          ui.Rect.fromCenter(
            center: ui.Offset(local.center.dx, local.bottom - 14),
            width: 10,
            height: 3,
          ),
          _paint,
        );
        canvas.drawRect(
          ui.Rect.fromCenter(
            center: ui.Offset(local.center.dx, local.bottom - 14),
            width: 3,
            height: 10,
          ),
          _paint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.menuBoard:
        _paint.color = const ui.Color(0xFF5D4037);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFF263238);
        canvas.drawRect(local.deflate(2.5), _paint);
        _paint.color = const ui.Color(0xFFFFECB3);
        canvas.drawRect(
          ui.Rect.fromLTWH(
            local.left + 6,
            local.top + 6,
            local.width - 12,
            2.5,
          ),
          _paint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(
            local.left + 6,
            local.top + 11,
            local.width - 16,
            2.5,
          ),
          _paint,
        );
        canvas.drawRect(
          ui.Rect.fromLTWH(
            local.left + 6,
            local.top + 16,
            local.width - 14,
            2.5,
          ),
          _paint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.checkoutBelt:
        _paint.color = const ui.Color(0xFF3A7D5C);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFF263238);
        canvas.drawRect(
          ui.Rect.fromLTWH(
            local.left + 6,
            local.top + 6,
            local.width - 38,
            local.height - 12,
          ),
          _paint,
        );
        _paint.color = const ui.Color(0xFFECEFF1);
        canvas.drawRect(
          ui.Rect.fromLTWH(local.right - 26, local.top + 5, 18, 12),
          _paint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.glassDisplay:
        _paint.color = const ui.Color(0xFFCFEAF5);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFFE53935);
        canvas.drawRect(
          ui.Rect.fromLTWH(local.left + 4, local.top + 5, 6, 6),
          _paint,
        );
        _paint.color = const ui.Color(0xFF43A047);
        canvas.drawRect(
          ui.Rect.fromLTWH(local.left + 13, local.top + 5, 6, 6),
          _paint,
        );
        _paint.color = const ui.Color(0xFFFFB300);
        canvas.drawRect(
          ui.Rect.fromLTWH(local.left + 8, local.bottom - 10, 12, 5),
          _paint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.filingCabinet:
        _paint.color = const ui.Color(0xFF607D8B);
        canvas.drawRRect(rrect, _paint);
        for (double y = local.top + 5; y < local.bottom - 6; y += 11) {
          _paint.color = const ui.Color(0xFF90A4AE);
          canvas.drawRect(
            ui.Rect.fromLTWH(local.left + 4, y, local.width - 8, 8),
            _paint,
          );
          _paint.color = const ui.Color(0xFFCFD8DC);
          canvas.drawRect(
            ui.Rect.fromCenter(
              center: ui.Offset(local.center.dx, y + 4),
              width: 6,
              height: 2,
            ),
            _paint,
          );
        }
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.partition:
        _paint.color = const ui.Color(0xFF4FA2B8);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFFE0F7FA);
        canvas.drawRect(local.deflate(2), _paint);
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.kitchenCounter:
        _paint.color = const ui.Color(0xFF8C5D3C);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFFE7DFD1);
        canvas.drawRect(
          ui.Rect.fromLTWH(local.left + 2, local.top + 2, local.width - 4, 8),
          _paint,
        );
        _paint.color = const ui.Color(0xFFBA8559);
        canvas.drawRect(
          ui.Rect.fromLTWH(local.left + 8, local.top + 12, 12, 8),
          _paint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.sink:
        _paint.color = const ui.Color(0xFFE0EDF2);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFF81D4FA);
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(
            local.deflate(4),
            const ui.Radius.circular(2),
          ),
          _paint,
        );
        _paint.color = const ui.Color(0xFF90A4AE);
        canvas.drawRect(
          ui.Rect.fromLTWH(local.center.dx - 2, local.top + 1, 4, 5),
          _paint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
      case InteriorFurnitureKind.shower:
        _paint.color = const ui.Color(0xFFCDE8F5);
        canvas.drawRRect(rrect, _paint);
        _paint.color = const ui.Color(0xFF4FC3F7);
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(
            local.deflate(4),
            const ui.Radius.circular(2),
          ),
          _paint,
        );
        _paint.color = const ui.Color(0xFFB0BEC5);
        canvas.drawCircle(
          ui.Offset(local.center.dx, local.top + 6),
          3.0,
          _paint,
        );
        canvas.drawRRect(rrect, _outlinePaint);
    }
  }

  void _drawAttendants(ui.Canvas canvas) {
    final ox = def.roomOrigin.dx;
    final oy = def.roomOrigin.dy;
    for (int i = 0; i < def.attendants.length; i++) {
      final staff = def.attendants[i];
      final bob = math.sin(_elapsed * 2.8 + i) * 1.1;
      final cx = staff.position.x - ox;
      final cy = staff.position.y - oy + bob;

      _paint.color = const ui.Color(0x33000000);
      canvas.drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, staff.position.y - oy + 10),
          width: 16,
          height: 6,
        ),
        _paint,
      );

      _paint.color = staff.shirtColor;
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromCenter(
            center: ui.Offset(cx, cy + 2),
            width: 14,
            height: 14,
          ),
          const ui.Radius.circular(3),
        ),
        _paint,
      );

      _paint.color = staff.skinColor;
      canvas.drawCircle(ui.Offset(cx, cy - 8), 6.2, _paint);

      _paint.color = staff.hairColor;
      canvas.drawArc(
        ui.Rect.fromCenter(
          center: ui.Offset(cx, cy - 9),
          width: 13,
          height: 11,
        ),
        math.pi,
        math.pi,
        true,
        _paint,
      );
      if (staff.isFemale) {
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(
            ui.Rect.fromLTWH(cx - 7.5, cy - 10, 3, 10),
            const ui.Radius.circular(1.5),
          ),
          _paint,
        );
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(
            ui.Rect.fromLTWH(cx + 4.5, cy - 10, 3, 10),
            const ui.Radius.circular(1.5),
          ),
          _paint,
        );
      }

      _paint.color = const ui.Color(0xFF1F1B18);
      canvas.drawCircle(ui.Offset(cx - 2.1, cy - 8), 1.0, _paint);
      canvas.drawCircle(ui.Offset(cx + 2.1, cy - 8), 1.0, _paint);
    }
  }
}
