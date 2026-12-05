/// Character appearance data models for My Little Town: Pixel Days.
///
/// Defines the complete character customization configuration: body preset,
/// skin tone, hair style and color, facial features, outfit, and accessories.
/// All models support JSON serialization for local and cloud persistence.
library;

/// Body appearance presets available during character creation.
enum BodyPreset { masculine, feminine, neutral }

/// Skin tone options for character customization.
enum SkinTone { fair, light, medium, tan, deep }

/// Hair style options for character customization.
enum HairStyle { short, medium, long, ponytail, bun, pixie }

/// Hair color options for character customization.
enum HairColor { black, brown, blonde, red, gray, auburn }

/// Facial feature style options.
enum FaceShape { round, oval, square, heart, diamond }

/// Eye style options for character customization.
enum EyeStyle { soft, sharp, gentle, bright, calm }

/// Eye color options for character customization.
enum EyeColor { brown, blue, green, hazel, gray, amber }

/// Eyebrow style options.
enum EyebrowStyle { natural, arched, soft, bold, thin }

/// Clothing outfit options for character customization.
enum Outfit { farmerShirt, casualTee, dress, overalls, sweater }

/// Accessory options for character customization.
enum Accessory { none, cap, headband, glasses, scarf }

/// Default character appearance used before customization.
const CharacterAppearance kDefaultAppearance = CharacterAppearance(
  name: 'Farmer',
  bodyPreset: BodyPreset.neutral,
  skinTone: SkinTone.medium,
  hairStyle: HairStyle.short,
  hairColor: HairColor.brown,
  faceShape: FaceShape.oval,
  eyeStyle: EyeStyle.soft,
  eyeColor: EyeColor.brown,
  eyebrowStyle: EyebrowStyle.natural,
  outfit: Outfit.farmerShirt,
  accessory: Accessory.none,
);

/// Complete character appearance configuration.
///
/// All fields are serializable to JSON for local (Hive) and cloud (Firestore)
/// persistence. The schema version supports future migration.
class CharacterAppearance {
  const CharacterAppearance({
    required this.name,
    required this.bodyPreset,
    required this.skinTone,
    required this.hairStyle,
    required this.hairColor,
    required this.faceShape,
    required this.eyeStyle,
    required this.eyeColor,
    required this.eyebrowStyle,
    required this.outfit,
    required this.accessory,
    this.schemaVersion = 1,
  });

  final String name;
  final BodyPreset bodyPreset;
  final SkinTone skinTone;
  final HairStyle hairStyle;
  final HairColor hairColor;
  final FaceShape faceShape;
  final EyeStyle eyeStyle;
  final EyeColor eyeColor;
  final EyebrowStyle eyebrowStyle;
  final Outfit outfit;
  final Accessory accessory;
  final int schemaVersion;

  /// Creates a default appearance for a new player.
  factory CharacterAppearance.defaultFor(String playerName) {
    return kDefaultAppearance.copyWith(name: playerName);
  }

  /// Deserializes from a JSON map.
  factory CharacterAppearance.fromJson(Map<String, dynamic> json) {
    return CharacterAppearance(
      name: json['name'] as String? ?? 'Farmer',
      bodyPreset: _readEnum<BodyPreset>(
        json,
        'bodyPreset',
        BodyPreset.values,
        BodyPreset.neutral,
      ),
      skinTone: _readEnum<SkinTone>(
        json,
        'skinTone',
        SkinTone.values,
        SkinTone.medium,
      ),
      hairStyle: _readEnum<HairStyle>(
        json,
        'hairStyle',
        HairStyle.values,
        HairStyle.short,
      ),
      hairColor: _readEnum<HairColor>(
        json,
        'hairColor',
        HairColor.values,
        HairColor.brown,
      ),
      faceShape: _readEnum<FaceShape>(
        json,
        'faceShape',
        FaceShape.values,
        FaceShape.oval,
      ),
      eyeStyle: _readEnum<EyeStyle>(
        json,
        'eyeStyle',
        EyeStyle.values,
        EyeStyle.soft,
      ),
      eyeColor: _readEnum<EyeColor>(
        json,
        'eyeColor',
        EyeColor.values,
        EyeColor.brown,
      ),
      eyebrowStyle: _readEnum<EyebrowStyle>(
        json,
        'eyebrowStyle',
        EyebrowStyle.values,
        EyebrowStyle.natural,
      ),
      outfit: _readEnum<Outfit>(
        json,
        'outfit',
        Outfit.values,
        Outfit.farmerShirt,
      ),
      accessory: _readEnum<Accessory>(
        json,
        'accessory',
        Accessory.values,
        Accessory.none,
      ),
      schemaVersion: json['schemaVersion'] as int? ?? 1,
    );
  }

  /// Serializes to a JSON compatible map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'name': name,
      'bodyPreset': bodyPreset.index,
      'skinTone': skinTone.index,
      'hairStyle': hairStyle.index,
      'hairColor': hairColor.index,
      'faceShape': faceShape.index,
      'eyeStyle': eyeStyle.index,
      'eyeColor': eyeColor.index,
      'eyebrowStyle': eyebrowStyle.index,
      'outfit': outfit.index,
      'accessory': accessory.index,
      'schemaVersion': schemaVersion,
    };
  }

  /// Returns a copy with the provided overrides.
  CharacterAppearance copyWith({
    String? name,
    BodyPreset? bodyPreset,
    SkinTone? skinTone,
    HairStyle? hairStyle,
    HairColor? hairColor,
    FaceShape? faceShape,
    EyeStyle? eyeStyle,
    EyeColor? eyeColor,
    EyebrowStyle? eyebrowStyle,
    Outfit? outfit,
    Accessory? accessory,
    int? schemaVersion,
  }) {
    return CharacterAppearance(
      name: name ?? this.name,
      bodyPreset: bodyPreset ?? this.bodyPreset,
      skinTone: skinTone ?? this.skinTone,
      hairStyle: hairStyle ?? this.hairStyle,
      hairColor: hairColor ?? this.hairColor,
      faceShape: faceShape ?? this.faceShape,
      eyeStyle: eyeStyle ?? this.eyeStyle,
      eyeColor: eyeColor ?? this.eyeColor,
      eyebrowStyle: eyebrowStyle ?? this.eyebrowStyle,
      outfit: outfit ?? this.outfit,
      accessory: accessory ?? this.accessory,
      schemaVersion: schemaVersion ?? this.schemaVersion,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CharacterAppearance &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          bodyPreset == other.bodyPreset &&
          skinTone == other.skinTone &&
          hairStyle == other.hairStyle &&
          hairColor == other.hairColor &&
          faceShape == other.faceShape &&
          eyeStyle == other.eyeStyle &&
          eyeColor == other.eyeColor &&
          eyebrowStyle == other.eyebrowStyle &&
          outfit == other.outfit &&
          accessory == other.accessory;

  @override
  int get hashCode => Object.hash(
    name,
    bodyPreset,
    skinTone,
    hairStyle,
    hairColor,
    faceShape,
    eyeStyle,
    eyeColor,
    eyebrowStyle,
    outfit,
    accessory,
  );

  static T _readEnum<T>(
    Map<String, dynamic> json,
    String key,
    List<T> values,
    T defaultValue,
  ) {
    final dynamic value = json[key];
    if (value is int && value >= 0 && value < values.length) {
      return values[value];
    }
    return defaultValue;
  }
}

/// Default customization presets and option labels for the UI.
class CustomizationPresets {
  CustomizationPresets._();

  static String bodyPresetLabel(BodyPreset preset) {
    switch (preset) {
      case BodyPreset.masculine:
        return 'Masculine';
      case BodyPreset.feminine:
        return 'Feminine';
      case BodyPreset.neutral:
        return 'Neutral';
    }
  }

  static String skinToneLabel(SkinTone tone) {
    switch (tone) {
      case SkinTone.fair:
        return 'Fair';
      case SkinTone.light:
        return 'Light';
      case SkinTone.medium:
        return 'Medium';
      case SkinTone.tan:
        return 'Tan';
      case SkinTone.deep:
        return 'Deep';
    }
  }

  static String hairStyleLabel(HairStyle style) {
    switch (style) {
      case HairStyle.short:
        return 'Short';
      case HairStyle.medium:
        return 'Medium';
      case HairStyle.long:
        return 'Long';
      case HairStyle.ponytail:
        return 'Ponytail';
      case HairStyle.bun:
        return 'Bun';
      case HairStyle.pixie:
        return 'Pixie';
    }
  }

  static String hairColorLabel(HairColor color) {
    switch (color) {
      case HairColor.black:
        return 'Black';
      case HairColor.brown:
        return 'Brown';
      case HairColor.blonde:
        return 'Blonde';
      case HairColor.red:
        return 'Red';
      case HairColor.gray:
        return 'Gray';
      case HairColor.auburn:
        return 'Auburn';
    }
  }

  static String faceShapeLabel(FaceShape shape) {
    switch (shape) {
      case FaceShape.round:
        return 'Round';
      case FaceShape.oval:
        return 'Oval';
      case FaceShape.square:
        return 'Square';
      case FaceShape.heart:
        return 'Heart';
      case FaceShape.diamond:
        return 'Diamond';
    }
  }

  static String eyeStyleLabel(EyeStyle style) {
    switch (style) {
      case EyeStyle.soft:
        return 'Soft';
      case EyeStyle.sharp:
        return 'Sharp';
      case EyeStyle.gentle:
        return 'Gentle';
      case EyeStyle.bright:
        return 'Bright';
      case EyeStyle.calm:
        return 'Calm';
    }
  }

  static String eyeColorLabel(EyeColor color) {
    switch (color) {
      case EyeColor.brown:
        return 'Brown';
      case EyeColor.blue:
        return 'Blue';
      case EyeColor.green:
        return 'Green';
      case EyeColor.hazel:
        return 'Hazel';
      case EyeColor.gray:
        return 'Gray';
      case EyeColor.amber:
        return 'Amber';
    }
  }

  static String eyebrowStyleLabel(EyebrowStyle style) {
    switch (style) {
      case EyebrowStyle.natural:
        return 'Natural';
      case EyebrowStyle.arched:
        return 'Arched';
      case EyebrowStyle.soft:
        return 'Soft';
      case EyebrowStyle.bold:
        return 'Bold';
      case EyebrowStyle.thin:
        return 'Thin';
    }
  }

  static String outfitLabel(Outfit outfit) {
    switch (outfit) {
      case Outfit.farmerShirt:
        return 'Farmer Shirt';
      case Outfit.casualTee:
        return 'Casual Tee';
      case Outfit.dress:
        return 'Dress';
      case Outfit.overalls:
        return 'Overalls';
      case Outfit.sweater:
        return 'Sweater';
    }
  }

  static String accessoryLabel(Accessory accessory) {
    switch (accessory) {
      case Accessory.none:
        return 'None';
      case Accessory.cap:
        return 'Cap';
      case Accessory.headband:
        return 'Headband';
      case Accessory.glasses:
        return 'Glasses';
      case Accessory.scarf:
        return 'Scarf';
    }
  }

  static List<BodyPreset> get allBodyPresets => BodyPreset.values;
  static List<SkinTone> get allSkinTones => SkinTone.values;
  static List<HairStyle> get allHairStyles => HairStyle.values;
  static List<HairColor> get allHairColors => HairColor.values;
  static List<FaceShape> get allFaceShapes => FaceShape.values;
  static List<EyeStyle> get allEyeStyles => EyeStyle.values;
  static List<EyeColor> get allEyeColors => EyeColor.values;
  static List<EyebrowStyle> get allEyebrowStyles => EyebrowStyle.values;
  static List<Outfit> get allOutfits => Outfit.values;
  static List<Accessory> get allAccessories => Accessory.values;
}
