/// Central asset path registry for My Little Town: Pixel Days.
///
/// Phase 1 registers the canonical path constants for future game content.
/// Actual binary assets are added later through the asset pipeline described in
/// `docs/ASSET_PIPELINE.md`; no placeholder art is ever treated as final art.
library;

/// Namespace for character artwork.
class GameAssetPaths {
  GameAssetPaths._();

  /// Player character artwork root.
  static const String charactersPlayer = 'characters/player';

  /// Farm environment artwork root.
  static const String farm = 'farm';

  /// Building artwork root.
  static const String buildings = 'buildings';

  /// NPC artwork root.
  static const String charactersNpc = 'characters/npc';

  /// UI artwork root.
  static const String ui = 'ui';

  /// Audio artwork root.
  static const String audio = 'audio';
}
