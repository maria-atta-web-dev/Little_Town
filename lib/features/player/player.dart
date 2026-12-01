/// Player feature module.
///
/// Phase 1 establishes the module boundary. The controllable player character
/// (movement, animation, interaction) is implemented in Phase 2.
library;

import 'package:flame/components.dart';

/// Contract of the player feature module.
abstract class PlayerFeature {
  /// The player character component, once implemented.
  Component? get playerCharacter;
}
