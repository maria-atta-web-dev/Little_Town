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
  static const ui.Size _farmhouseSize = ui.Size(260, 210);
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
        spawnPosition: vector_math.Vector2(ox + 130, oy + 172),
        floorColor: const ui.Color(0xFFC89B6C),
        rugColor: const ui.Color(0xFF9E4B3B),
        wallColor: const ui.Color(0xFFF3E6D3),
        furnitureSolids: const <ui.Rect>[
          ui.Rect.fromLTWH(ox + 22, oy + 46, 46, 62), // Bed
          ui.Rect.fromLTWH(ox + 188, oy + 44, 52, 34), // Kitchen Stove
          ui.Rect.fromLTWH(ox + 104, oy + 76, 52, 32), // Dining Table
        ],
        stations: const <InteriorStation>[
          InteriorStation(
            id: 'farmhouse_bed',
            label: 'Rest in Bed',
            type: InteriorStationType.bed,
            hitbox: ui.Rect.fromLTWH(ox + 16, oy + 42, 60, 74),
          ),
          InteriorStation(
            id: 'farmhouse_stove',
            label: 'Use Kitchen Stove',
            type: InteriorStationType.stove,
            hitbox: ui.Rect.fromLTWH(ox + 180, oy + 42, 64, 48),
          ),
          InteriorStation(
            id: 'farmhouse_storage',
            label: 'Open Farm Storage',
            type: InteriorStationType.storage,
            hitbox: ui.Rect.fromLTWH(ox + 96, oy + 68, 66, 48),
          ),
          InteriorStation(
            id: 'farmhouse_exit',
            label: 'Exit Outside',
            type: InteriorStationType.exitDoor,
            hitbox: ui.Rect.fromLTWH(ox + 106, oy + 182, 48, 28),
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
          ui.Rect.fromLTWH(ox + 72, oy + 54, 126, 28), // Shop Counter
          ui.Rect.fromLTWH(ox + 20, oy + 48, 36, 72), // Seed Shelf Left
          ui.Rect.fromLTWH(ox + 214, oy + 48, 36, 72), // Supply Shelf Right
        ],
        stations: const <InteriorStation>[
          InteriorStation(
            id: 'store_counter',
            label: 'Open General Store',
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
          ui.Rect.fromLTWH(ox + 78, oy + 52, 134, 28), // Checkout counter
          ui.Rect.fromLTWH(ox + 18, oy + 52, 40, 86), // Feed & Seed aisle
          ui.Rect.fromLTWH(
            ox + 232,
            oy + 52,
            40,
            86,
          ), // Kitchen & Supplies aisle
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
            label: 'Supermarket Checkout',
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
          ui.Rect.fromLTWH(ox + 68, oy + 52, 134, 28), // Bistro counter
          ui.Rect.fromLTWH(ox + 26, oy + 104, 48, 34), // Dining table left
          ui.Rect.fromLTWH(ox + 196, oy + 104, 48, 34), // Dining table right
        ],
        stations: const <InteriorStation>[
          InteriorStation(
            id: 'restaurant_counter',
            label: 'Order from Bistro Menu',
            type: InteriorStationType.restaurantCounter,
            hitbox: ui.Rect.fromLTWH(ox + 64, oy + 48, 142, 54),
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
          ui.Rect.fromLTWH(ox + 70, oy + 52, 120, 28), // Hiring desk
          ui.Rect.fromLTWH(ox + 22, oy + 56, 32, 60), // Job board stand
        ],
        stations: const <InteriorStation>[
          InteriorStation(
            id: 'hiring_desk',
            label: 'Open Employment Board',
            type: InteriorStationType.hiringDesk,
            hitbox: ui.Rect.fromLTWH(ox + 64, oy + 48, 132, 54),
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
          ui.Rect.fromLTWH(ox + 66, oy + 52, 128, 30), // Teller counter
          ui.Rect.fromLTWH(ox + 20, oy + 52, 30, 30), // Vault safe
        ],
        stations: const <InteriorStation>[
          InteriorStation(
            id: 'bank_counter',
            label: 'Use Town Bank',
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
          ui.Rect.fromLTWH(ox + 26, oy + 50, 44, 58), // Clinic rest bed
          ui.Rect.fromLTWH(ox + 168, oy + 52, 68, 28), // Nurse desk
        ],
        stations: const <InteriorStation>[
          InteriorStation(
            id: 'clinic_care',
            label: 'Clinic Care & Rest',
            type: InteriorStationType.hospitalBed,
            hitbox: ui.Rect.fromLTWH(ox + 22, oy + 48, 70, 70),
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
          ui.Rect.fromLTWH(ox + 70, oy + 52, 120, 28), // Duty desk
          ui.Rect.fromLTWH(ox + 20, oy + 56, 32, 52), // Notice cabinet
        ],
        stations: const <InteriorStation>[
          InteriorStation(
            id: 'police_desk',
            label: 'Town Safety Desk',
            type: InteriorStationType.policeDesk,
            hitbox: ui.Rect.fromLTWH(ox + 64, oy + 48, 132, 54),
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

    _paint.color = const ui.Color(0x1C3E2723);
    for (double y = 46; y < h - 8; y += 14) {
      canvas.drawLine(
        ui.Offset(8, y),
        ui.Offset(w - 8, y),
        _paint..strokeWidth = 1.0,
      );
    }

    _paint.color = def.wallColor;
    canvas.drawRect(ui.Rect.fromLTWH(0, 0, w, 40), _paint);
    _paint.color = const ui.Color(0xFF7D5A44);
    canvas.drawRect(ui.Rect.fromLTWH(0, 34, w, 7), _paint);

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

    for (int i = 0; i < def.furnitureSolids.length; i++) {
      final local = def.furnitureSolids[i].shift(ui.Offset(-ox, -oy));
      final usesBedStyle =
          (def.buildingId == 'farmhouse' ||
              def.buildingId == 'town_hospital') &&
          i == 0;
      if (usesBedStyle) {
        _paint.color = const ui.Color(0xFF6D4C3D);
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(local, const ui.Radius.circular(4)),
          _paint,
        );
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
        _paint.color = def.rugColor;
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
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(local, const ui.Radius.circular(4)),
          _outlinePaint,
        );
      } else if (i == 0) {
        _paint.color = const ui.Color(0xFF8C5D3C);
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(local, const ui.Radius.circular(3)),
          _paint,
        );
        _paint.color = const ui.Color(0xFFD89A24);
        canvas.drawRect(
          ui.Rect.fromLTWH(local.center.dx - 10, local.top + 5, 20, 12),
          _paint,
        );
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(local, const ui.Radius.circular(3)),
          _outlinePaint,
        );
      } else {
        _paint.color = const ui.Color(0xFF795548);
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(local, const ui.Radius.circular(3)),
          _paint,
        );
        _paint.color = const ui.Color(0xFFA1785A);
        canvas.drawRect(
          ui.Rect.fromLTWH(local.left + 3, local.top + 3, local.width - 6, 8),
          _paint,
        );
        canvas.drawRRect(
          ui.RRect.fromRectAndRadius(local, const ui.Radius.circular(3)),
          _outlinePaint,
        );
      }
    }
  }
}
