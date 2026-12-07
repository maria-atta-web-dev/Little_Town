import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:my_little_town/app/app_router.dart';
import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/core/services/service_locator.dart';
import 'package:my_little_town/features/character_customization/character_customization.dart';
import 'package:my_little_town/features/player/character_renderer.dart';
import 'package:my_little_town/features/player/player_model.dart';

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
                        title: 'Face & Eyes',
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: [
                                    for (final color
                                        in CustomizationPresets.allEyeColors)
                                      _buildColorSwatch(
                                        color:
                                            StylizedCharacterRenderer.eyeColorFor(
                                              color,
                                            ),
                                        selected: appearance.eyeColor == color,
                                        onTap: () => _updateAppearance(
                                          appearance.copyWith(eyeColor: color),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: CustomizationPresets.allFaceShapes
                                      .map(
                                        (shape) => _buildOptionChip(
                                          value: shape,
                                          selected: appearance.faceShape,
                                          label:
                                              CustomizationPresets.faceShapeLabel(
                                                shape,
                                              ),
                                          onSelected: (v) => _updateAppearance(
                                            appearance.copyWith(faceShape: v),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: CustomizationPresets.allEyeStyles
                                      .map(
                                        (style) => _buildOptionChip(
                                          value: style,
                                          selected: appearance.eyeStyle,
                                          label:
                                              CustomizationPresets.eyeStyleLabel(
                                                style,
                                              ),
                                          onSelected: (v) => _updateAppearance(
                                            appearance.copyWith(eyeStyle: v),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: CustomizationPresets
                                      .allEyebrowStyles
                                      .map(
                                        (brow) => _buildOptionChip(
                                          value: brow,
                                          selected: appearance.eyebrowStyle,
                                          label:
                                              CustomizationPresets.eyebrowStyleLabel(
                                                brow,
                                              ),
                                          onSelected: (v) => _updateAppearance(
                                            appearance.copyWith(
                                              eyebrowStyle: v,
                                            ),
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

  Color _skinToneColor(SkinTone tone) =>
      StylizedCharacterRenderer.skinToneColor(tone);

  Color _hairColorColor(HairColor color) =>
      StylizedCharacterRenderer.hairColorFor(color);
}

class _CharacterPainter extends CustomPainter {
  _CharacterPainter(this.appearance);

  final CharacterAppearance appearance;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = (size.height / 11.2).clamp(10.0, 18.0);
    StylizedCharacterRenderer.renderCharacter(
      canvas: canvas,
      cx: size.width / 2,
      baseY: size.height - 6.0,
      unit: unit,
      appearance: appearance,
      direction: PlayerDirection.down,
      state: PlayerAnimationState.idle,
      animationTimer: 0.4,
    );
  }

  @override
  bool shouldRepaint(covariant _CharacterPainter oldDelegate) =>
      oldDelegate.appearance != appearance;
}
