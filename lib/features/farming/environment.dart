import 'dart:ui' as ui;

import 'package:flame/components.dart';

import 'package:vector_math/vector_math.dart' as vector_math;

/// A single solid object in the world with a hitbox for collision.
class WorldObject extends PositionComponent {
  WorldObject({
    required this.id,
    required ui.Rect hitbox,
    this.isSolid = true,
    this.interactionLabel,
  }) : super(
         position: vector_math.Vector2(hitbox.left, hitbox.top),
         size: vector_math.Vector2(hitbox.width, hitbox.height),
       );

  final String id;
  final bool isSolid;
  final String? interactionLabel;

  /// The world-space hitbox of this object.
  ui.Rect get hitbox =>
      ui.Rect.fromLTWH(position.x, position.y, size.x, size.y);
}

/// Renders a pixel-style farmhouse.
class FarmhouseComponent extends WorldObject {
  FarmhouseComponent({required ui.Rect hitbox})
    : super(id: 'farmhouse', hitbox: hitbox, interactionLabel: 'Farmhouse');

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);

    final paint = ui.Paint();
    final w = size.x;
    final h = size.y;

    // Walls
    paint.color = const ui.Color(0xFF8B4513);
    canvas.drawRect(ui.Rect.fromLTWH(0, h * 0.4, w, h * 0.6), paint);

    // Roof
    paint.color = const ui.Color(0xFF5D4037);
    final roofPath = ui.Path()
      ..moveTo(0, h * 0.4)
      ..lineTo(w * 0.5, 0)
      ..lineTo(w, h * 0.4)
      ..close();
    canvas.drawPath(roofPath, paint);

    // Door
    paint.color = const ui.Color(0xFF3E2723);
    final doorW = w * 0.25;
    final doorH = h * 0.3;
    canvas.drawRect(
      ui.Rect.fromLTWH((w - doorW) / 2, h * 0.7, doorW, doorH),
      paint,
    );

    // Window
    paint.color = const ui.Color(0xFF87CEEB);
    final winW = w * 0.15;
    final winH = h * 0.12;
    canvas.drawRect(ui.Rect.fromLTWH(w * 0.15, h * 0.5, winW, winH), paint);
    canvas.drawRect(ui.Rect.fromLTWH(w * 0.7, h * 0.5, winW, winH), paint);
  }
}

/// Renders a pixel-style barn.
class BarnComponent extends WorldObject {
  BarnComponent({required ui.Rect hitbox})
    : super(id: 'barn', hitbox: hitbox, interactionLabel: 'Barn');

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);

    final paint = ui.Paint();
    final w = size.x;
    final h = size.y;

    // Walls
    paint.color = const ui.Color(0xFF795548);
    canvas.drawRect(ui.Rect.fromLTWH(0, h * 0.35, w, h * 0.65), paint);

    // Roof (red barn)
    paint.color = const ui.Color(0xFF8E2424);
    final roofPath = ui.Path()
      ..moveTo(0, h * 0.35)
      ..lineTo(w * 0.5, h * 0.1)
      ..lineTo(w, h * 0.35)
      ..close();
    canvas.drawPath(roofPath, paint);

    // Barn doors
    paint.color = const ui.Color(0xFF5D4037);
    canvas.drawRect(
      ui.Rect.fromLTWH(w * 0.25, h * 0.7, w * 0.5, h * 0.25),
      paint,
    );

    // Window
    paint.color = const ui.Color(0xFF87CEEB);
    canvas.drawRect(
      ui.Rect.fromLTWH(w * 0.1, h * 0.45, w * 0.15, h * 0.1),
      paint,
    );
  }
}

/// Renders a pixel-style tree.
class TreeComponent extends WorldObject {
  TreeComponent({required ui.Rect hitbox})
    : super(id: 'tree', hitbox: hitbox, isSolid: true);

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);

    final paint = ui.Paint();
    final w = size.x;
    final h = size.y;

    // Trunk
    paint.color = const ui.Color(0xFF4E342E);
    canvas.drawRect(
      ui.Rect.fromLTWH(w * 0.4, h * 0.5, w * 0.2, h * 0.5),
      paint,
    );

    // Canopy
    paint.color = const ui.Color(0xFF2E7D32);
    final center = ui.Offset(w / 2, h * 0.3);
    canvas.drawCircle(center, w * 0.45, paint);
  }
}

/// Renders a pixel-style bush.
class BushComponent extends WorldObject {
  BushComponent({required ui.Rect hitbox})
    : super(id: 'bush', hitbox: hitbox, isSolid: true);

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);

    final paint = ui.Paint();
    paint.color = const ui.Color(0xFF1B5E20);
    final center = ui.Offset(size.x / 2, size.y / 2);
    canvas.drawCircle(center, size.x / 2, paint);
  }
}

/// Renders a pixel-style flower.
class FlowerComponent extends PositionComponent {
  FlowerComponent({required ui.Offset position, required this.color})
    : super(
        position: vector_math.Vector2(position.dx, position.dy),
        size: vector_math.Vector2.all(6.0),
      );

  final ui.Color color;

  @override
  void render(ui.Canvas canvas) {
    final paint = ui.Paint()..color = color;
    final center = ui.Offset(size.x / 2, size.y / 2);
    canvas.drawCircle(center, 3.0, paint);
  }
}

/// Renders a patch of grass.
class GrassPatchComponent extends PositionComponent {
  GrassPatchComponent({required ui.Offset position, required this.patchSize})
    : super(
        position: vector_math.Vector2(position.dx, position.dy),
        size: vector_math.Vector2(patchSize.width, patchSize.height),
      );

  final ui.Size patchSize;

  @override
  void render(ui.Canvas canvas) {
    final paint = ui.Paint()..color = const ui.Color(0xFF4CAF50);
    final rect = ui.Rect.fromLTWH(0, 0, patchSize.width, patchSize.height);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(rect, const ui.Radius.circular(2.0)),
      paint,
    );
  }
}

/// Renders a water tile with animated wave offset.
class WaterComponent extends WorldObject {
  WaterComponent({required ui.Rect hitbox, required this.animationTime})
    : super(id: 'water', hitbox: hitbox);

  double animationTime;

  @override
  void render(ui.Canvas canvas) {
    final paint = ui.Paint();
    final w = size.x;
    final h = size.y;

    // Water base
    paint.color = const ui.Color(0xFF00695C);
    canvas.drawRect(ui.Rect.fromLTWH(0, 0, w, h), paint);

    // Animated wave lines
    paint.color = const ui.Color(0xFF00ACC1);
    paint.style = ui.PaintingStyle.stroke;
    paint.strokeWidth = 2.0;

    final waveOffset = (animationTime * 50) % (w * 2);
    for (int i = 0; i < 3; i++) {
      final y = h * 0.3 + i * h * 0.25;
      final path = ui.Path();
      for (double x = 0; x <= w; x += 4) {
        final waveY = y + (x + waveOffset + i * 40) % 20 - 10;
        if (x == 0) {
          path.moveTo(x, waveY);
        } else {
          path.lineTo(x, waveY);
        }
      }
      canvas.drawPath(path, paint);
    }
  }
}

/// Renders a dirt path segment.
class PathComponent extends WorldObject {
  PathComponent({required ui.Rect hitbox}) : super(id: 'path', hitbox: hitbox);

  @override
  void render(ui.Canvas canvas) {
    final paint = ui.Paint()..color = const ui.Color(0xFF795548);
    canvas.drawRect(ui.Rect.fromLTWH(0, 0, size.x, size.y), paint);

    // Path border
    paint.color = const ui.Color(0xFF5D4037);
    paint.style = ui.PaintingStyle.stroke;
    paint.strokeWidth = 1.0;
    canvas.drawRect(ui.Rect.fromLTWH(0, 0, size.x, size.y), paint);
  }
}

/// Renders a wooden bridge.
class BridgeComponent extends WorldObject {
  BridgeComponent({required ui.Rect hitbox})
    : super(id: 'bridge', hitbox: hitbox);

  @override
  void render(ui.Canvas canvas) {
    final paint = ui.Paint();
    final w = size.x;
    final h = size.y;

    // Bridge planks
    paint.color = const ui.Color(0xFF8D6E63);
    final plankH = h * 0.3;
    for (int i = 0; i < 3; i++) {
      canvas.drawRect(
        ui.Rect.fromLTWH(0, i * plankH + h * 0.35, w, plankH),
        paint,
      );
    }

    // Rails
    paint.color = const ui.Color(0xFF5D4037);
    canvas.drawRect(ui.Rect.fromLTWH(0, h * 0.3, w, 3), paint);
    canvas.drawRect(ui.Rect.fromLTWH(0, h * 0.95, w, 3), paint);
  }
}

/// Manages all environment objects in the game world.
class EnvironmentManager extends Component {
  EnvironmentManager();

  final List<WorldObject> _objects = <WorldObject>[];

  /// All environment objects.
  List<WorldObject> get objects => List.unmodifiable(_objects);

  /// All solid object hitboxes for collision detection.
  List<ui.Rect> get solidHitboxes =>
      _objects.where((o) => o.isSolid).map((o) => o.hitbox).toList();

  /// Returns the object at [worldPosition] if within [range], else null.
  WorldObject? objectNear(vector_math.Vector2 worldPosition, double range) {
    for (final obj in _objects) {
      final center = obj.hitbox.center;
      final diff = vector_math.Vector2(
        center.dx - worldPosition.x,
        center.dy - worldPosition.y,
      );
      if (diff.length <= range) {
        return obj;
      }
    }
    return null;
  }

  void addObject(WorldObject object) {
    _objects.add(object);
    add(object);
  }

  /// Initializes the starting farm environment.
  void initializeStartingFarm() {
    _addFarmhouse();
    _addBarn();
    _addTrees();
    _addBushes();
    _addPaths();
    _addWater();
    _addBridge();
  }

  void _addFarmhouse() {
    addObject(
      FarmhouseComponent(hitbox: const ui.Rect.fromLTWH(200, 150, 160, 140)),
    );
  }

  void _addBarn() {
    addObject(
      BarnComponent(hitbox: const ui.Rect.fromLTWH(420, 320, 140, 120)),
    );
  }

  void _addTrees() {
    final positions = <ui.Rect>[
      const ui.Rect.fromLTWH(50, 50, 60, 80),
      const ui.Rect.fromLTWH(620, 60, 70, 90),
      const ui.Rect.fromLTWH(120, 400, 50, 70),
      const ui.Rect.fromLTWH(560, 450, 60, 80),
    ];
    for (final rect in positions) {
      addObject(TreeComponent(hitbox: rect));
    }
  }

  void _addBushes() {
    final positions = <ui.Rect>[
      const ui.Rect.fromLTWH(200, 350, 40, 40),
      const ui.Rect.fromLTWH(300, 340, 40, 40),
      const ui.Rect.fromLTWH(450, 200, 40, 40),
    ];
    for (final rect in positions) {
      addObject(BushComponent(hitbox: rect));
    }
  }

  void _addPaths() {
    addObject(PathComponent(hitbox: const ui.Rect.fromLTWH(260, 290, 40, 140)));
    addObject(PathComponent(hitbox: const ui.Rect.fromLTWH(460, 290, 20, 30)));
  }

  void _addWater() {
    addObject(
      WaterComponent(
        hitbox: const ui.Rect.fromLTWH(500, 400, 100, 60),
        animationTime: 0,
      ),
    );
  }

  void _addBridge() {
    addObject(
      BridgeComponent(hitbox: const ui.Rect.fromLTWH(500, 440, 100, 20)),
    );
  }

  void updateAnimation(double dt) {
    for (final obj in _objects) {
      if (obj is WaterComponent) {
        obj.animationTime += dt;
      }
    }
  }
}
