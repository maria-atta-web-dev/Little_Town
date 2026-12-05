import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:vector_math/vector_math.dart' as vector_math;

/// Type of interactive station inside a building interior.
enum InteriorStationType { exitDoor, bed, stove, shopCounter, inspectProp }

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
  static const ui.Size _cottageSize = ui.Size(230, 190);

  void _registerDefaults() {
    const ox = 1400.0;
    const oy = 140.0;

    // 1. Player's Farmhouse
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
            id: 'farmhouse_exit',
            label: 'Exit Outside',
            type: InteriorStationType.exitDoor,
            hitbox: ui.Rect.fromLTWH(ox + 106, oy + 182, 48, 28),
          ),
        ],
      ),
    );

    // 2. General Store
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

    // 3. Villager Cottages (6 distinct cozy interiors)
    _registerVillagerCottage(
      npcId: 'npc_mayor_mara',
      title: "Mara's Cottage",
      doorZone: const ui.Rect.fromLTWH(726, 194, 38, 24),
      returnPos: vector_math.Vector2(745, 224),
      rugColor: const ui.Color(0xFF9E4B3B),
      propLabel: 'Inspect Mayor Ledger',
      propMessage:
          "Mara's tidy town ledger lists happy neighbors and fresh harvests.",
    );
    _registerVillagerCottage(
      npcId: 'npc_farmer_tom',
      title: "Tom's Cabin",
      doorZone: const ui.Rect.fromLTWH(80, 378, 38, 24),
      returnPos: vector_math.Vector2(99, 410),
      rugColor: const ui.Color(0xFF5D7B4C),
      propLabel: 'Read Farming Almanac',
      propMessage:
          "Tom's almanac reads: 'Water crops daily and keep troughs full!'",
    );
    _registerVillagerCottage(
      npcId: 'npc_resident_luna',
      title: "Luna's Home",
      doorZone: const ui.Rect.fromLTWH(638, 332, 38, 24),
      returnPos: vector_math.Vector2(657, 360),
      rugColor: const ui.Color(0xFF7D5A8E),
      propLabel: 'Admire Star Chart',
      propMessage:
          'Luna decorated her table with wildflowers and star sketches.',
    );
    _registerVillagerCottage(
      npcId: 'npc_carpenter_sam',
      title: "Sam's Workshop",
      doorZone: const ui.Rect.fromLTWH(823, 368, 38, 24),
      returnPos: vector_math.Vector2(842, 398),
      rugColor: const ui.Color(0xFF4E6B8A),
      propLabel: 'Inspect Woodworking Bench',
      propMessage:
          'Fresh cedar shavings and sturdy fence blueprints line the table.',
    );
    _registerVillagerCottage(
      npcId: 'npc_gardener_elsa',
      title: "Elsa's Cottage",
      doorZone: const ui.Rect.fromLTWH(728, 526, 38, 24),
      returnPos: vector_math.Vector2(747, 556),
      rugColor: const ui.Color(0xFF528C63),
      propLabel: 'Smell Dried Herbs',
      propMessage:
          'Bundles of lavender and mint make Elsa’s cottage smell lovely.',
    );
    _registerVillagerCottage(
      npcId: 'npc_fisher_leo',
      title: "Leo's Cabin",
      doorZone: const ui.Rect.fromLTWH(573, 578, 38, 24),
      returnPos: vector_math.Vector2(592, 608),
      rugColor: const ui.Color(0xFF3E6F8E),
      propLabel: 'Check Tackle Box',
      propMessage:
          'Shiny lures and a journal of pond catches rest on the table.',
    );
  }

  void _registerVillagerCottage({
    required String npcId,
    required String title,
    required ui.Rect doorZone,
    required vector_math.Vector2 returnPos,
    required ui.Color rugColor,
    required String propLabel,
    required String propMessage,
  }) {
    const ox = 1400.0;
    const oy = 140.0;
    register(
      BuildingInteriorDef(
        buildingId: 'house_$npcId',
        title: title,
        exteriorDoorZone: doorZone,
        exteriorReturnPosition: returnPos,
        roomOrigin: _sharedOrigin,
        roomSize: _cottageSize,
        spawnPosition: vector_math.Vector2(ox + 115, oy + 152),
        floorColor: const ui.Color(0xFFC4976A),
        rugColor: rugColor,
        wallColor: const ui.Color(0xFFF6ECE0),
        furnitureSolids: const <ui.Rect>[
          ui.Rect.fromLTWH(ox + 20, oy + 46, 44, 56), // Bed
          ui.Rect.fromLTWH(ox + 158, oy + 46, 52, 34), // Bookshelf / Desk
          ui.Rect.fromLTWH(ox + 92, oy + 82, 46, 28), // Cozy Table
        ],
        stations: <InteriorStation>[
          InteriorStation(
            id: '${npcId}_prop',
            label: propLabel,
            type: InteriorStationType.inspectProp,
            hitbox: const ui.Rect.fromLTWH(ox + 86, oy + 76, 62, 44),
            message: propMessage,
          ),
          InteriorStation(
            id: '${npcId}_exit',
            label: 'Exit Outside',
            type: InteriorStationType.exitDoor,
            hitbox: const ui.Rect.fromLTWH(ox + 91, oy + 162, 48, 28),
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
      if (i == 0 && def.buildingId != 'general_store') {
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
      } else if (def.buildingId == 'general_store' && i == 0) {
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
