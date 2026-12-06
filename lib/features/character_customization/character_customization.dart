/// Character customization feature module.
library;

import 'character_appearance.dart';
export 'character_appearance.dart';
export 'character_customization_impl.dart';

/// Contract of the character customization feature module.
abstract class CharacterCustomizationFeature {
  /// Active customization profile values.
  Map<String, dynamic> get profile;

  /// Current character appearance.
  CharacterAppearance get appearance;

  /// Whether the player has completed/saved customization at least once.
  bool get hasCustomized;

  /// Sets the character appearance.
  void setAppearance(CharacterAppearance appearance);

  /// Randomizes the appearance.
  void randomize();

  /// Picks a random name from the active preset pool.
  String randomizeName({BodyPreset? forPreset});

  /// Returns the random name pool for [preset].
  List<String> namePoolFor(BodyPreset preset);

  /// Resets to default appearance.
  void reset();

  /// Loads appearance from local storage.
  Future<void> load();

  /// Saves appearance to local storage.
  Future<void> save();
}

/// Extended contract with Firebase synchronization.
abstract class SynchronizedCharacterCustomizationFeature
    implements CharacterCustomizationFeature {
  /// Synchronizes appearance with Firebase cloud save.
  Future<void> syncWithCloud();
}
