/// Animals feature module.
///
/// Phase 1 establishes the module boundary. Animal care and husbandry are
/// implemented in Phase 2.
library;

/// Contract of the animals feature module.
abstract class AnimalsFeature {
  /// Identifiers of the animals the player currently owns.
  List<String> get ownedAnimalIds;
}
