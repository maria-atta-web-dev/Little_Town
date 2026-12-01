library;

import 'package:flutter/material.dart';

/// An item in the game inventory.
///
/// Each item has a unique [id], a human-readable [name], an optional
/// [description], a [category], a [stackLimit] for stacking, and an
/// [iconColor] used for procedural rendering when no sprite asset is available.
class Item {
  const Item({
    required this.id,
    required this.name,
    this.description = '',
    required this.category,
    this.stackLimit = 99,
    this.iconColor = Colors.white,
  });

  /// Unique identifier for this item type.
  final String id;

  /// Human-readable display name.
  final String name;

  /// Short description shown in tooltips and inventory.
  final String description;

  /// Category for grouping items (seed, crop, tool, resource, etc.).
  final String category;

  /// Maximum quantity per stack.
  final int stackLimit;

  /// Color used when rendering this item procedurally.
  final Color iconColor;
}

/// Seed item definitions.
class SeedItem {
  const SeedItem({required this.id, required this.name, required this.cropId});

  final String id;
  final String name;
  final String cropId;
}

/// Harvested crop item definitions.
class HarvestItem {
  const HarvestItem({
    required this.id,
    required this.name,
    required this.sellPrice,
  });

  final String id;
  final String name;
  final int sellPrice;
}

/// Tool types usable by the player.
enum ToolType { none, hoe, wateringCan, seeds, harvest }

/// Tool configuration.
class ToolConfig {
  const ToolConfig({
    required this.type,
    required this.name,
    required this.icon,
    this.description = '',
  });

  final ToolType type;
  final String name;
  final IconData icon;
  final String description;
}
