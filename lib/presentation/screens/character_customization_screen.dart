import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:my_little_town/app/app_router.dart';
import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/core/services/service_locator.dart';
import 'package:my_little_town/features/character_customization/character_customization.dart';

/// Responsive character creation & customization screen with live procedural
/// preview and immediate state persistence via Hive.
class CharacterCustomizationScreen extends StatefulWidget {
  const CharacterCustomizationScreen({super.key, this.startGameOnSave = false});

  final bool startGameOnSave;

  @override
  State<CharacterCustomizationScreen> createState() =>
      _CharacterCustomizationScreenState();
}

class _CharacterCustomizationScreenState
    extends State<CharacterCustomizationScreen> {
  late final CharacterCustomizationFeature _customization;
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _customization = ServiceLocator.instance
        .singleton<CharacterCustomizationFeature>();
    _nameController = TextEditingController(
      text: _customization.appearance.name,
    );
    _nameController.addListener(_onNameChanged);
  }

  @override
  void dispose() {
    _nameController.removeListener(_onNameChanged);
    _nameController.dispose();
    super.dispose();
  }

  void _onNameChanged() {
    final text = _nameController.text;
    setState(() {
      _customization.setAppearance(
        _customization.appearance.copyWith(name: text),
      );
    });
  }

  void _updateAppearance(CharacterAppearance updated) {
    setState(() {
      _customization.setAppearance(updated);
    });
  }

  Future<void> _confirm(BuildContext context) async {
    final trimmed = _nameController.text.trim();
    if (trimmed.isEmpty) {
      final fallback = _customization.randomizeName();
      _nameController.text = fallback;
    } else {
      _customization.setAppearance(
        _customization.appearance.copyWith(name: trimmed),
      );
    }
    await _customization.save();
    if (!context.mounted) return;
    if (widget.startGameOnSave) {
      Navigator.of(context).pushReplacementNamed(
        AppRouter.gameRoute,
        arguments: const {'loadExistingSave': false},
      );
    } else {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appearance = _customization.appearance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Character'),
        actions: [
          IconButton(
            tooltip: 'Randomize',
            icon: const Icon(Icons.casino_outlined),
            onPressed: () {
              setState(() {
                _customization.randomize();
                final nextName = _customization.randomizeName();
                _nameController.text = nextName;
              });
            },
          ),
          IconButton(
            tooltip: 'Reset',
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: () {
              setState(() {
                _customization.reset();
                if (_nameController.text != _customization.appearance.name) {
                  _nameController.text = _customization.appearance.name;
                }
              });
            },
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 600;
            return SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isNarrow ? constraints.maxWidth : 700,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildPreviewSection(appearance, context, isNarrow),
                      _buildSection(
                        context,
                        title: 'Character Name',
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: TextField(
                              controller: _nameController,
                              decoration: InputDecoration(
                                labelText: 'Name',
                                hintText: 'Enter your character name',
                                border: const OutlineInputBorder(),
                                suffixIcon: IconButton(
                                  tooltip: 'Random Name',
                                  icon: const Icon(Icons.auto_awesome),
                                  onPressed: () {
                                    final nextName = _customization
                                        .randomizeName();
                                    _nameController.text = nextName;
                                    _nameController.selection =
                                        TextSelection.collapsed(
                                          offset: nextName.length,
                                        );
                                    setState(() {});
                                  },
                                ),
                              ),
                              maxLength: 20,
                              inputFormatters: [
                                LengthLimitingTextInputFormatter(20),
                              ],
                            ),
                          ),
                        ],
                      ),
                      _buildSection(
                        context,
                        title: 'Character Style (Male / Female)',
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: CustomizationPresets.allBodyPresets
                                  .map(
                                    (preset) => _buildOptionChip(
                                      value: preset,
                                      selected: appearance.bodyPreset,
                                      label:
                                          CustomizationPresets.bodyPresetLabel(
                                            preset,
                                          ),
                                      onSelected: (v) => _updateAppearance(
                                        appearance.copyWith(bodyPreset: v),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                        ],
                      ),
                      _buildSection(
                        context,
                        title: 'Skin Tone',
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                for (final tone
                                    in CustomizationPresets.allSkinTones)
                                  _buildColorSwatch(
                                    color: _skinToneColor(tone),
                                    selected: appearance.skinTone == tone,
                                    onTap: () => _updateAppearance(
                                      appearance.copyWith(skinTone: tone),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      _buildSection(
                        context,
                        title: 'Hair Style & Color',
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: CustomizationPresets.allHairStyles
                                      .map(
                                        (style) => _buildOptionChip(
                                          value: style,
                                          selected: appearance.hairStyle,
                                          label:
                                              CustomizationPresets.hairStyleLabel(
                                                style,
                                              ),
                                          onSelected: (v) => _updateAppearance(
                                            appearance.copyWith(hairStyle: v),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: [
                                    for (final color
                                        in CustomizationPresets.allHairColors)
                                      _buildColorSwatch(
                                        color: _hairColorColor(color),
                                        selected: appearance.hairColor == color,
                                        onTap: () => _updateAppearance(
                                          appearance.copyWith(hairColor: color),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      _buildSection(
                        context,
                        title: 'Eye Color',
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                for (final color
                                    in CustomizationPresets.allEyeColors)
                                  _buildColorSwatch(
                                    color: _eyeColorColor(color),
                                    selected: appearance.eyeColor == color,
                                    onTap: () => _updateAppearance(
                                      appearance.copyWith(eyeColor: color),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      _buildSection(
                        context,
                        title: 'Outfit & Accessory',
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: CustomizationPresets.allOutfits
                                      .map(
                                        (outfit) => _buildOptionChip(
                                          value: outfit,
                                          selected: appearance.outfit,
                                          label:
                                              CustomizationPresets.outfitLabel(
                                                outfit,
                                              ),
                                          onSelected: (v) => _updateAppearance(
                                            appearance.copyWith(outfit: v),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: CustomizationPresets.allAccessories
                                      .map(
                                        (acc) => _buildOptionChip(
                                          value: acc,
                                          selected: appearance.accessory,
                                          label:
                                              CustomizationPresets.accessoryLabel(
                                                acc,
                                              ),
                                          onSelected: (v) => _updateAppearance(
                                            appearance.copyWith(accessory: v),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                        child: SizedBox(
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: () => _confirm(context),
                            icon: const Icon(
                              Icons.check_circle_outline,
                              size: 22,
                            ),
                            label: Text(
                              widget.startGameOnSave
                                  ? 'Start Adventure'
                                  : 'Save Character',
                              style: const TextStyle(fontSize: 17),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: CozyPalette.meadowGreen,
                              foregroundColor: Colors.white,
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildOptionChip<T>({
    required T value,
    required T selected,
    required String label,
    required void Function(T) onSelected,
  }) {
    final isSelected = value == selected;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(value),
      showCheckmark: false,
      backgroundColor: CozyPalette.cardCream,
      selectedColor: CozyPalette.meadowGreen,
      side: BorderSide(
        color: isSelected ? CozyPalette.forestGreen : CozyPalette.sandBorder,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : CozyPalette.inkDark,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 14),
      decoration: AppTheme.cozyCard(radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: CozyPalette.forestGreen,
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _buildColorSwatch({
    required Color color,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? CozyPalette.forestGreen : CozyPalette.sandBorder,
            width: selected ? 3 : 1.5,
          ),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x333F5E34),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: selected
            ? const Icon(Icons.check, color: Colors.white, size: 18)
            : null,
      ),
    );
  }

  Widget _buildPreviewSection(
    CharacterAppearance appearance,
    BuildContext context,
    bool isNarrow,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [CozyPalette.warmSand, CozyPalette.parchment],
        ),
      ),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
          decoration: AppTheme.cozyBanner(radius: 22),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: AppTheme.cozyPill(),
                child: const Text(
                  'Live Preview',
                  style: TextStyle(
                    color: CozyPalette.forestGreen,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFE7F3F7), Color(0xFFCDE2BA)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: CozyPalette.sandBorder),
                ),
                child: CustomPaint(
                  size: Size(120, isNarrow ? 142 : 170),
                  painter: _CharacterPainter(appearance),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                appearance.name.isNotEmpty ? appearance.name : 'Farmer',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: CozyPalette.forestGreen,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _skinToneColor(SkinTone tone) {
    switch (tone) {
      case SkinTone.fair:
        return const Color(0xFFFAE3D0);
      case SkinTone.light:
        return const Color(0xFFE8BEA0);
      case SkinTone.medium:
        return const Color(0xFFD4A373);
      case SkinTone.tan:
        return const Color(0xFFBC875C);
      case SkinTone.deep:
        return const Color(0xFF8D5543);
    }
  }

  Color _hairColorColor(HairColor color) {
    switch (color) {
      case HairColor.black:
        return const Color(0xFF1A1A1A);
      case HairColor.brown:
        return const Color(0xFF5C3A21);
      case HairColor.blonde:
        return const Color(0xFFE8C56A);
      case HairColor.red:
        return const Color(0xFFC04838);
      case HairColor.gray:
        return const Color(0xFFA8A8A8);
      case HairColor.auburn:
        return const Color(0xFF8B4513);
    }
  }

  Color _eyeColorColor(EyeColor color) {
    switch (color) {
      case EyeColor.brown:
        return const Color(0xFF5C3A21);
      case EyeColor.blue:
        return const Color(0xFF4A90D9);
      case EyeColor.green:
        return const Color(0xFF4CAF50);
      case EyeColor.hazel:
        return const Color(0xFF8B6B2E);
      case EyeColor.gray:
        return const Color(0xFF808080);
      case EyeColor.amber:
        return const Color(0xFFFFBF00);
    }
  }
}

class _CharacterPainter extends CustomPainter {
  _CharacterPainter(this.appearance);

  final CharacterAppearance appearance;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final bodyPaint = Paint();
    final hairPaint = Paint();
    final outfitPaint = Paint();
    final facePaint = Paint();
    final eyePaint = Paint();

    final bodyScale = switch (appearance.bodyPreset) {
      BodyPreset.masculine => 1.1,
      BodyPreset.feminine => 0.9,
      BodyPreset.neutral => 1.0,
    };

    final skin = _skinColor(appearance.skinTone);
    final hair = _hairColor(appearance.hairColor);
    final outfit = _outfitColor(appearance.outfit);

    bodyPaint.color = const Color(0xFF2B3A5A);
    canvas.drawRect(
      Rect.fromLTWH(cx - 14, size.height - 34, 12, 28),
      bodyPaint,
    );
    canvas.drawRect(Rect.fromLTWH(cx + 2, size.height - 34, 12, 28), bodyPaint);

    final torsoW = 36 * bodyScale;
    outfitPaint.color = outfit;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, size.height - 54),
          width: torsoW,
          height: 44,
        ),
        const Radius.circular(6),
      ),
      outfitPaint,
    );

    if (appearance.outfit == Outfit.dress) {
      canvas.drawRect(
        Rect.fromLTWH(cx - 20, size.height - 40, 40, 16),
        outfitPaint,
      );
    }

    bodyPaint.color = skin;
    canvas.drawRect(
      Rect.fromLTWH(cx - torsoW / 2 - 10, size.height - 72, 10, 32),
      bodyPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(cx + torsoW / 2, size.height - 72, 10, 32),
      bodyPaint,
    );

    const headR = 20.0;
    final headCy = size.height - 98;
    canvas.drawCircle(Offset(cx, headCy), headR, bodyPaint);

    hairPaint.color = hair;
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, headCy - 2), radius: headR + 2),
      3.14159,
      3.14159,
      true,
      hairPaint,
    );
    if (appearance.hairStyle == HairStyle.long ||
        appearance.hairStyle == HairStyle.medium) {
      final h = appearance.hairStyle == HairStyle.long ? 40.0 : 24.0;
      canvas.drawRect(
        Rect.fromLTWH(cx - headR - 3, headCy - 6, 6, h),
        hairPaint,
      );
      canvas.drawRect(
        Rect.fromLTWH(cx + headR - 3, headCy - 6, 6, h),
        hairPaint,
      );
    } else if (appearance.hairStyle == HairStyle.bun ||
        appearance.hairStyle == HairStyle.ponytail) {
      canvas.drawCircle(Offset(cx, headCy - headR - 5), 8, hairPaint);
    }

    eyePaint.color = _eyeColor(appearance.eyeColor);
    canvas.drawCircle(Offset(cx - 7, headCy + 1), 2.8, eyePaint);
    canvas.drawCircle(Offset(cx + 7, headCy + 1), 2.8, eyePaint);
    eyePaint.color = Colors.white;
    canvas.drawCircle(Offset(cx - 8, headCy), 1.0, eyePaint);
    canvas.drawCircle(Offset(cx + 6, headCy), 1.0, eyePaint);
    canvas.drawCircle(
      Offset(cx - 12, headCy + 5),
      2.6,
      Paint()..color = const Color(0x44E57373),
    );
    canvas.drawCircle(
      Offset(cx + 12, headCy + 5),
      2.6,
      Paint()..color = const Color(0x44E57373),
    );

    facePaint
      ..color = const Color(0xFF3E2723)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawArc(
      Rect.fromLTWH(cx - 5, headCy + 7, 10, 5),
      0,
      3.14159,
      false,
      facePaint,
    );

    if (appearance.accessory == Accessory.cap) {
      hairPaint.color = const Color(0xFF4A6741);
      canvas.drawRect(Rect.fromLTWH(cx - 20, headCy - 22, 40, 12), hairPaint);
    } else if (appearance.accessory == Accessory.headband) {
      hairPaint.color = const Color(0xFFE53935);
      canvas.drawRect(Rect.fromLTWH(cx - 19, headCy - 12, 38, 5), hairPaint);
    } else if (appearance.accessory == Accessory.glasses) {
      canvas.drawCircle(Offset(cx - 7, headCy + 1), 4.5, facePaint);
      canvas.drawCircle(Offset(cx + 7, headCy + 1), 4.5, facePaint);
      canvas.drawLine(
        Offset(cx - 2.5, headCy + 1),
        Offset(cx + 2.5, headCy + 1),
        facePaint,
      );
    } else if (appearance.accessory == Accessory.scarf) {
      outfitPaint.color = const Color(0xFFD84315);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(cx, size.height - 74),
          width: torsoW + 4,
          height: 9,
        ),
        outfitPaint,
      );
    }
  }

  Color _skinColor(SkinTone tone) {
    switch (tone) {
      case SkinTone.fair:
        return const Color(0xFFFAE3D0);
      case SkinTone.light:
        return const Color(0xFFE8BEA0);
      case SkinTone.medium:
        return const Color(0xFFD4A373);
      case SkinTone.tan:
        return const Color(0xFFBC875C);
      case SkinTone.deep:
        return const Color(0xFF8D5543);
    }
  }

  Color _hairColor(HairColor color) {
    switch (color) {
      case HairColor.black:
        return const Color(0xFF1A1A1A);
      case HairColor.brown:
        return const Color(0xFF5C3A21);
      case HairColor.blonde:
        return const Color(0xFFE8C56A);
      case HairColor.red:
        return const Color(0xFFC04838);
      case HairColor.gray:
        return const Color(0xFFA8A8A8);
      case HairColor.auburn:
        return const Color(0xFF8B4513);
    }
  }

  Color _eyeColor(EyeColor color) {
    switch (color) {
      case EyeColor.brown:
        return const Color(0xFF5C3A21);
      case EyeColor.blue:
        return const Color(0xFF4A90D9);
      case EyeColor.green:
        return const Color(0xFF4CAF50);
      case EyeColor.hazel:
        return const Color(0xFF8B6B2E);
      case EyeColor.gray:
        return const Color(0xFF808080);
      case EyeColor.amber:
        return const Color(0xFFFFBF00);
    }
  }

  Color _outfitColor(Outfit outfit) {
    switch (outfit) {
      case Outfit.farmerShirt:
        return const Color(0xFF79A05B);
      case Outfit.casualTee:
        return const Color(0xFF5C9EAD);
      case Outfit.dress:
        return const Color(0xFF8E7CC3);
      case Outfit.overalls:
        return const Color(0xFF3E5F8A);
      case Outfit.sweater:
        return const Color(0xFFC04838);
    }
  }

  @override
  bool shouldRepaint(covariant _CharacterPainter oldDelegate) =>
      oldDelegate.appearance != appearance;
}
