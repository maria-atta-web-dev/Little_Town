/// Character customization feature module.
///
/// Phase 1 establishes the module boundary. Skin, hair, body and clothing
/// customization is implemented in Phase 2.
library;

/// Contract of the character customization feature module.
abstract class CharacterCustomizationFeature {
  /// Active customization profile values.
  Map<String, dynamic> get profile;
}
