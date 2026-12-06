import 'dart:convert';
import 'dart:math';

import 'package:hive/hive.dart';

import 'package:my_little_town/features/character_customization/character_customization.dart';

/// Concrete implementation of [CharacterCustomizationFeature] with Hive
/// persistence and optional cloud synchronization.
class CharacterCustomizationFeatureImpl
    implements SynchronizedCharacterCustomizationFeature {
  CharacterCustomizationFeatureImpl();

  CharacterAppearance _appearance = CharacterAppearance.defaultFor('Farmer');
  bool _loaded = false;
  bool _hasCustomized = false;
  final Random _random = Random();

  static const String _boxName = 'character_customization';
  static const String _boxKey = 'appearance';
  static const String _customizedKey = 'has_customized';

  @override
  Map<String, dynamic> get profile => _appearance.toJson();

  @override
  CharacterAppearance get appearance => _appearance;

  @override
  bool get hasCustomized => _hasCustomized;

  @override
  void setAppearance(CharacterAppearance appearance) {
    _appearance = appearance;
  }

  static const List<String> _randomNames = <String>[
    'Alex',
    'Maya',
    'Sam',
    'Lily',
    'Noah',
    'Aria',
    'Leo',
    'Chloe',
    'Omar',
    'Zoe',
    'Milo',
    'Nora',
  ];

  @override
  String randomizeName() {
    var pick = _randomNames[_random.nextInt(_randomNames.length)];
    if (pick == _appearance.name && _randomNames.length > 1) {
      pick =
          _randomNames[(_randomNames.indexOf(pick) + 1) % _randomNames.length];
    }
    _appearance = _appearance.copyWith(name: pick);
    return pick;
  }

  @override
  void randomize() {
    _appearance = CharacterAppearance(
      name: _appearance.name,
      bodyPreset:
          CustomizationPresets.allBodyPresets[_random.nextInt(
            CustomizationPresets.allBodyPresets.length,
          )],
      skinTone:
          CustomizationPresets.allSkinTones[_random.nextInt(
            CustomizationPresets.allSkinTones.length,
          )],
      hairStyle:
          CustomizationPresets.allHairStyles[_random.nextInt(
            CustomizationPresets.allHairStyles.length,
          )],
      hairColor:
          CustomizationPresets.allHairColors[_random.nextInt(
            CustomizationPresets.allHairColors.length,
          )],
      faceShape:
          CustomizationPresets.allFaceShapes[_random.nextInt(
            CustomizationPresets.allFaceShapes.length,
          )],
      eyeStyle:
          CustomizationPresets.allEyeStyles[_random.nextInt(
            CustomizationPresets.allEyeStyles.length,
          )],
      eyeColor:
          CustomizationPresets.allEyeColors[_random.nextInt(
            CustomizationPresets.allEyeColors.length,
          )],
      eyebrowStyle:
          CustomizationPresets.allEyebrowStyles[_random.nextInt(
            CustomizationPresets.allEyebrowStyles.length,
          )],
      outfit: CustomizationPresets
          .allOutfits[_random.nextInt(CustomizationPresets.allOutfits.length)],
      accessory:
          CustomizationPresets.allAccessories[_random.nextInt(
            CustomizationPresets.allAccessories.length,
          )],
    );
  }

  @override
  void reset() {
    _appearance = CharacterAppearance.defaultFor(_appearance.name);
  }

  @override
  Future<void> load() async {
    if (_loaded) return;

    try {
      final box = await Hive.openBox<String>(_boxName);
      final raw = box.get(_boxKey);
      final customizedFlag = box.get(_customizedKey);
      _hasCustomized = customizedFlag == 'true';
      if (raw != null && raw.isNotEmpty) {
        final decoded = _decodeAppearanceMap(raw);
        if (decoded.isNotEmpty) {
          _appearance = CharacterAppearance.fromJson(decoded);
          _hasCustomized = true;
        }
      }
    } catch (_) {
      _appearance = CharacterAppearance.defaultFor('Farmer');
      _hasCustomized = false;
    }

    _loaded = true;
  }

  @override
  Future<void> save() async {
    if (!_loaded) await load();

    final box = await Hive.openBox<String>(_boxName);
    await box.put(_boxKey, jsonEncode(_appearance.toJson()));
    await box.put(_customizedKey, 'true');
    _hasCustomized = true;
  }

  @override
  Future<void> syncWithCloud() async {
    await save();
  }

  Map<String, dynamic> _decodeAppearanceMap(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      return _decodeLegacyMapString(raw);
    }
    return const <String, dynamic>{};
  }

  Map<String, dynamic> _decodeLegacyMapString(String raw) {
    final result = <String, dynamic>{};
    if (!raw.startsWith('{') || !raw.endsWith('}') || raw.length < 2) {
      return result;
    }
    final content = raw.substring(1, raw.length - 1);
    for (final pair in content.split(',')) {
      final idx = pair.indexOf(':');
      if (idx <= 0) continue;
      final key = pair.substring(0, idx).trim().replaceAll('"', '');
      final value = pair.substring(idx + 1).trim();
      result[key] = int.tryParse(value) ?? value;
    }
    return result;
  }
}
