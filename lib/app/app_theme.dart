import 'package:flutter/material.dart';

/// Shared cozy farming-game color palette and surface styling tokens.
abstract final class CozyPalette {
  static const Color parchment = Color(0xFFF6EFE0);
  static const Color cardCream = Color(0xFFFFFCF5);
  static const Color creamWarm = Color(0xFFFAF3E3);
  static const Color warmSand = Color(0xFFE9DFC8);
  static const Color sandBorder = Color(0xFFD5C7AD);

  static const Color meadowGreen = Color(0xFF6F994D);
  static const Color forestGreen = Color(0xFF3F5E34);
  static const Color sageMist = Color(0xFFE7F0DC);
  static const Color leafHighlight = Color(0xFF8AB85C);
  static const Color mossDark = Color(0xFF233021);
  static const Color mossCard = Color(0xFF2C3B29);

  static const Color timberBrown = Color(0xFF6D4C3D);
  static const Color timberDark = Color(0xFF4A3227);
  static const Color plankLight = Color(0xFF8C624D);
  static const Color honeyGold = Color(0xFFD89A24);
  static const Color honeyBright = Color(0xFFFFD54F);
  static const Color terracotta = Color(0xFFC86446);
  static const Color skyLight = Color(0xFFA9D6E5);
  static const Color skyDawn = Color(0xFFF7D7B5);

  static const Color inkDark = Color(0xFF2E2922);
  static const Color inkMuted = Color(0xFF686054);
  static const Color hudGlass = Color(0xC41E271C);
  static const Color hudBorder = Color(0x5CFFF8E7);
}

/// Application theme definitions for My Little Town: Pixel Days.
abstract final class AppTheme {
  static ThemeData get light => _buildTheme(Brightness.light);
  static ThemeData get dark => _buildTheme(Brightness.dark);

  static const Map<String, String> _knownDisplayNames = {
    'npc_mayor_mara': 'Mayor Mara',
    'npc_farmer_tom': 'Farmer Tom',
    'npc_gardener_elsa': 'Gardener Elsa',
    'npc_fisher_leo': 'Fisher Leo',
    'npc_carpenter_sam': 'Carpenter Sam',
    'npc_resident_luna': 'Neighbor Luna',
    'material_wood': 'Wood',
    'material_stone': 'Stone',
    'material_fiber': 'Plant Fiber',
    'material_clay': 'Clay',
    'fish_minnow': 'Minnow',
    'fish_trout': 'Brook Trout',
    'fish_carp': 'Golden Carp',
    'fish_bass': 'River Bass',
    'fish_catfish': 'Pond Catfish',
    'animal_product_egg': 'Fresh Egg',
    'animal_product_duck_egg': 'Duck Egg',
    'animal_product_milk': 'Fresh Milk',
    'animal_product_goat_milk': 'Goat Milk',
    'animal_product_wool': 'Soft Wool',
    'animal_product_rabbit_wool': 'Angora Wool',
  };

  /// Converts internal snake_case identifiers into readable cozy UI labels.
  static String formatDisplayId(String rawId) {
    final trimmed = rawId.trim();
    if (trimmed.isEmpty) return '';
    final known = _knownDisplayNames[trimmed];
    if (known != null) return known;
    var normalized = trimmed;
    for (final prefix in const [
      'npc_',
      'material_',
      'fish_',
      'animal_product_',
      'food_',
      'tool_',
      'craft_',
    ]) {
      if (normalized.startsWith(prefix)) {
        normalized = normalized.substring(prefix.length);
        break;
      }
    }
    if (normalized.startsWith('seed_') && normalized.length > 5) {
      normalized = '${normalized.substring(5)}_seeds';
    }
    final words = normalized
        .split('_')
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .toList();
    return words.join(' ');
  }

  static BoxDecoration cozyHudPanel({
    double radius = 16,
    Color? color,
    Color? borderColor,
  }) {
    return BoxDecoration(
      color: color ?? CozyPalette.hudGlass,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? CozyPalette.hudBorder),
      boxShadow: const [
        BoxShadow(
          color: Color(0x36000000),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ],
    );
  }

  static BoxDecoration cozyCard({
    bool dark = false,
    bool selected = false,
    double radius = 14,
  }) {
    return BoxDecoration(
      color: dark
          ? (selected ? const Color(0xFF394F35) : CozyPalette.mossCard)
          : (selected ? const Color(0xFFEEF5E4) : CozyPalette.cardCream),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: selected
            ? CozyPalette.meadowGreen
            : (dark ? const Color(0x45FFF8E7) : CozyPalette.sandBorder),
        width: selected ? 2 : 1.2,
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x18000000),
          blurRadius: 7,
          offset: Offset(0, 2),
        ),
      ],
    );
  }

  static BoxDecoration cozyBanner({bool dark = false, double radius = 18}) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: dark
            ? const [Color(0xFF32432E), Color(0xFF233021)]
            : const [CozyPalette.cardCream, CozyPalette.creamWarm],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: dark ? const Color(0x52FFF8E7) : CozyPalette.sandBorder,
        width: 1.4,
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1E000000),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    );
  }

  static BoxDecoration cozyPill({
    Color? color,
    Color? borderColor,
    double radius = 999,
  }) {
    return BoxDecoration(
      color: color ?? CozyPalette.sageMist,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? const Color(0x406F994D)),
    );
  }

  static ThemeData _buildTheme(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: CozyPalette.meadowGreen,
      brightness: brightness,
      primary: CozyPalette.meadowGreen,
      secondary: CozyPalette.honeyGold,
      surface: isLight ? CozyPalette.cardCream : CozyPalette.mossCard,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isLight
          ? CozyPalette.parchment
          : CozyPalette.mossDark,
      appBarTheme: AppBarTheme(
        backgroundColor: isLight ? CozyPalette.parchment : CozyPalette.mossDark,
        foregroundColor: isLight ? CozyPalette.inkDark : Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: isLight ? CozyPalette.inkDark : Colors.white,
          letterSpacing: 0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: isLight ? CozyPalette.cardCream : CozyPalette.mossCard,
        elevation: 1,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isLight ? CozyPalette.sandBorder : const Color(0x33FFF8E7),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isLight ? CozyPalette.cardCream : CozyPalette.mossCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: isLight ? CozyPalette.sandBorder : const Color(0x40FFF8E7),
            width: 1.4,
          ),
        ),
        titleTextStyle: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: isLight ? CozyPalette.forestGreen : CozyPalette.honeyBright,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: CozyPalette.meadowGreen,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 44),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isLight
              ? CozyPalette.forestGreen
              : CozyPalette.honeyBright,
          side: BorderSide(
            color: isLight ? CozyPalette.sandBorder : const Color(0x52FFF8E7),
            width: 1.3,
          ),
          minimumSize: const Size(64, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isLight
              ? CozyPalette.forestGreen
              : CozyPalette.honeyBright,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isLight ? CozyPalette.warmSand : CozyPalette.mossCard,
        selectedColor: CozyPalette.meadowGreen,
        side: BorderSide(
          color: isLight ? CozyPalette.sandBorder : const Color(0x40FFF8E7),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: TextStyle(
          color: isLight ? CozyPalette.inkDark : Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: isLight ? CozyPalette.sandBorder : const Color(0x28FFF8E7),
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: CozyPalette.mossDark,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
