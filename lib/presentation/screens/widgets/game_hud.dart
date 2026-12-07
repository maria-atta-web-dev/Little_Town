import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/audio/audio_manager.dart';
import '../../../features/farming/farming_system.dart';
import '../../../features/inventory/item.dart';
import '../../../features/player/player_model.dart';
import '../../../game/world/game_world.dart'
    show InteractionKind, InteractionPrompt;
import 'action_buttons.dart';
import 'virtual_joystick.dart';

/// Responsive in-game HUD designed to fit cleanly inside safe screen bounds
/// on mobile displays (e.g. 360x820 logical dp on 1080x2460 @ 3x).
class GameHUD extends StatefulWidget {
  const GameHUD({
    super.key,
    required this.coins,
    required this.day,
    required this.timeOfDay,
    required this.energy,
    this.hunger = 100,
    this.hygiene = 100,
    required this.onDirectionChanged,
    required this.onInteract,
    required this.onInventory,
    required this.onSettings,
    required this.onPause,
    required this.onQuests,
    required this.onCrafting,
    required this.onCooking,
    required this.onSelectHoe,
    required this.onSelectWateringCan,
    required this.onSelectHarvest,
    required this.onSelectSeed,
    required this.selectedTool,
    required this.seedQuantities,
    required this.feedbackMessage,
    this.seasonLabel = 'Spring',
    this.weatherLabel = 'Sunny',
    this.interactionLabel,
    this.interactionKind,
    this.interactionEnabled = true,
    this.interactionDisabledReason,
    this.objectiveLabel,
    this.objectiveInstruction,
    this.objectiveReward,
    this.objectiveAngle,
    this.isTargetOffScreen = false,
    this.interiorTitle,
    this.onCustomize,
    this.onSave,
    this.onHelp,
    this.animalCanCollect = false,
    this.animalIsPet = false,
    this.animalIsFollowing = false,
    this.animalFeedOptions =
        const <({String itemId, String label, int quantity})>[],
    this.selectedAnimalFeedId,
    this.onSelectAnimalFeed,
    this.onQuickFeedAnimal,
    this.onQuickPetAnimal,
    this.onQuickCollectAnimal,
    this.onQuickTogglePetFollow,
    this.orchardIsPlanted = false,
    this.orchardCanWater = false,
    this.orchardCanHarvest = false,
    this.orchardSaplingOptions =
        const <({String itemId, String label, int quantity})>[],
    this.selectedOrchardSaplingId,
    this.onSelectOrchardSapling,
    this.onQuickOrchardAction,
    this.onExitBuilding,
    this.nearbyTargets = const <InteractionPrompt>[],
    this.onSelectTarget,
    this.controlResetToken = 0,
  });

  final int coins;
  final int day;
  final String timeOfDay;
  final int energy;
  final int hunger;
  final int hygiene;
  final String seasonLabel;
  final String weatherLabel;
  final String? interactionLabel;
  final InteractionKind? interactionKind;
  final bool interactionEnabled;
  final String? interactionDisabledReason;
  final String? objectiveLabel;
  final String? objectiveInstruction;
  final String? objectiveReward;
  final double? objectiveAngle;
  final bool isTargetOffScreen;
  final String? interiorTitle;

  final ValueChanged<MovementInput> onDirectionChanged;
  final VoidCallback onInteract;
  final VoidCallback onInventory;
  final VoidCallback onSettings;
  final VoidCallback onPause;
  final VoidCallback onQuests;
  final VoidCallback onCrafting;
  final VoidCallback onCooking;
  final VoidCallback? onCustomize;
  final VoidCallback? onSave;
  final VoidCallback? onHelp;
  final bool animalCanCollect;
  final bool animalIsPet;
  final bool animalIsFollowing;
  final List<({String itemId, String label, int quantity})> animalFeedOptions;
  final String? selectedAnimalFeedId;
  final ValueChanged<String>? onSelectAnimalFeed;
  final VoidCallback? onQuickFeedAnimal;
  final VoidCallback? onQuickPetAnimal;
  final VoidCallback? onQuickCollectAnimal;
  final VoidCallback? onQuickTogglePetFollow;
  final bool orchardIsPlanted;
  final bool orchardCanWater;
  final bool orchardCanHarvest;
  final List<({String itemId, String label, int quantity})>
  orchardSaplingOptions;
  final String? selectedOrchardSaplingId;
  final ValueChanged<String>? onSelectOrchardSapling;
  final VoidCallback? onQuickOrchardAction;
  final VoidCallback? onExitBuilding;
  final List<InteractionPrompt> nearbyTargets;
  final ValueChanged<InteractionPrompt>? onSelectTarget;
  final int controlResetToken;

  final VoidCallback onSelectHoe;
  final VoidCallback onSelectWateringCan;
  final VoidCallback onSelectHarvest;
  final ValueChanged<String> onSelectSeed;

  final SelectedTool selectedTool;
  final Map<String, int> seedQuantities;
  final String feedbackMessage;

  @override
  State<GameHUD> createState() => _GameHUDState();
}

class _GameHUDState extends State<GameHUD> {
  bool _railExpanded = true;

  static const Map<String, String> _seedLabels = <String, String>{
    'seed_turnip': 'Turnip',
    'seed_carrot': 'Carrot',
    'seed_tomato': 'Tomato',
    'seed_potato': 'Potato',
    'seed_strawberry': 'Berry',
  };

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          children: [
            _buildTopBar(context),
            const SizedBox(height: 5),
            _buildNeedsRow(),
            const SizedBox(height: 6),
            Expanded(
              child: Stack(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildGuidanceChip()),
                      const SizedBox(width: 8),
                      _buildSideRail(),
                    ],
                  ),
                  if (widget.isTargetOffScreen &&
                      widget.objectiveAngle != null &&
                      widget.interiorTitle == null)
                    _buildEdgeDirectionIndicator(widget.objectiveAngle!),
                ],
              ),
            ),
            if (widget.interactionLabel != null) ...[
              if (widget.nearbyTargets.length > 1) ...[
                _buildNearbyTargetSelector(),
                const SizedBox(height: 4),
              ],
              _buildInteractionPromptPill(widget.interactionLabel!),
              const SizedBox(height: 6),
            ],
            _buildBottomBar(context),
          ],
        ),
      ),
    );
  }

  static const Map<String, Color> _seedColors = <String, Color>{
    'seed_turnip': Color(0xFFC58AF9),
    'seed_carrot': Color(0xFFFF9800),
    'seed_tomato': Color(0xFFE53935),
    'seed_potato': Color(0xFFD7A86E),
    'seed_strawberry': Color(0xFFF06292),
  };

  IconData _weatherIcon() {
    switch (widget.weatherLabel.toLowerCase()) {
      case 'cloudy':
        return Icons.cloud;
      case 'rainy':
        return Icons.grain;
      case 'stormy':
        return Icons.thunderstorm;
      default:
        return Icons.wb_sunny;
    }
  }

  Widget _buildTopBar(BuildContext context) {
    final energyFraction = (widget.energy.clamp(0, 100)) / 100.0;
    final energyColor = widget.energy > 35
        ? const Color(0xFF8BC34A)
        : (widget.energy > 15
              ? CozyPalette.honeyBright
              : const Color(0xFFFF7043));

    return Row(
      children: [
        Flexible(
          child: _buildStatChip(
            icon: _weatherIcon(),
            label:
                'D${widget.day} ${widget.timeOfDay} • ${widget.seasonLabel} • ${widget.weatherLabel}',
            color: widget.weatherLabel.toLowerCase() == 'sunny'
                ? CozyPalette.honeyBright
                : CozyPalette.cardCream,
          ),
        ),
        const SizedBox(width: 6),
        _buildStatChip(
          icon: Icons.monetization_on,
          label: '${widget.coins}',
          color: CozyPalette.honeyBright,
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: AppTheme.cozyHudPanel(radius: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bolt, color: energyColor, size: 14),
              const SizedBox(width: 3),
              SizedBox(
                width: 24,
                height: 6,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: energyFraction,
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation<Color>(energyColor),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '${widget.energy}%',
                style: const TextStyle(
                  color: CozyPalette.cardCream,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNeedsRow() {
    final hungerColor = widget.hunger > 35
        ? const Color(0xFFFFB74D)
        : const Color(0xFFFF7043);
    final hygieneColor = widget.hygiene > 40
        ? const Color(0xFF4FC3F7)
        : const Color(0xFFFFB74D);

    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          _buildNeedPill(
            icon: Icons.restaurant_rounded,
            label: 'Hunger ${widget.hunger}%',
            fraction: widget.hunger.clamp(0, 100) / 100.0,
            color: hungerColor,
          ),
          _buildNeedPill(
            icon: Icons.clean_hands_rounded,
            label: 'Hygiene ${widget.hygiene}%',
            fraction: widget.hygiene.clamp(0, 100) / 100.0,
            color: hygieneColor,
          ),
        ],
      ),
    );
  }

  Widget _buildNeedPill({
    required IconData icon,
    required String label,
    required double fraction,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: AppTheme.cozyHudPanel(radius: 14),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12.5),
          const SizedBox(width: 4),
          SizedBox(
            width: 22,
            height: 5,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: fraction,
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: CozyPalette.cardCream,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuidanceChip() {
    if (widget.interiorTitle != null) {
      return Align(
        alignment: Alignment.topLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: AppTheme.cozyHudPanel(radius: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.home_rounded,
                      size: 14,
                      color: CozyPalette.honeyBright,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        widget.interiorTitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: CozyPalette.cardCream,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (widget.onExitBuilding != null) ...[
              const SizedBox(width: 6),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: widget.onExitBuilding,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: AppTheme.cozyHudPanel(
                      radius: 14,
                      color: CozyPalette.terracotta,
                      borderColor: CozyPalette.cardCream,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.exit_to_app_rounded,
                          size: 14,
                          color: CozyPalette.cardCream,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Exit',
                          style: TextStyle(
                            color: CozyPalette.cardCream,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }
    if (widget.objectiveLabel == null || widget.objectiveLabel!.isEmpty) {
      return const SizedBox.shrink();
    }
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 235),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: AppTheme.cozyHudPanel(radius: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.objectiveAngle != null)
                    Transform.rotate(
                      angle: widget.objectiveAngle! + math.pi / 2,
                      child: const Icon(
                        Icons.navigation_rounded,
                        size: 13,
                        color: CozyPalette.honeyBright,
                      ),
                    )
                  else
                    const Icon(
                      Icons.flag_rounded,
                      size: 13,
                      color: CozyPalette.honeyBright,
                    ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      widget.objectiveLabel!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CozyPalette.cardCream,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              if (widget.objectiveInstruction != null &&
                  widget.objectiveInstruction!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  widget.objectiveInstruction!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFE7DFCF),
                    fontSize: 10,
                    height: 1.2,
                  ),
                ),
              ],
              if (widget.objectiveReward != null &&
                  widget.objectiveReward!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  widget.objectiveReward!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: CozyPalette.honeyBright,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEdgeDirectionIndicator(double angle) {
    final ax = math.cos(angle).clamp(-0.90, 0.50);
    final ay = math.sin(angle).clamp(-0.62, 0.68);
    return IgnorePointer(
      child: Align(
        alignment: Alignment(ax, ay),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: AppTheme.cozyHudPanel(
            radius: 999,
            color: CozyPalette.forestGreen,
            borderColor: CozyPalette.honeyBright,
          ),
          child: Transform.rotate(
            angle: angle + math.pi / 2,
            child: const Icon(
              Icons.navigation_rounded,
              size: 16,
              color: CozyPalette.honeyBright,
            ),
          ),
        ),
      ),
    );
  }

  IconData _iconForKind(InteractionKind? kind) {
    return switch (kind) {
      InteractionKind.npc => Icons.chat_bubble_outline_rounded,
      InteractionKind.animal => Icons.pets,
      InteractionKind.feedingStation => Icons.grass,
      InteractionKind.gate => Icons.fence,
      InteractionKind.storageChest => Icons.inventory_2_outlined,
      InteractionKind.woolPacking => Icons.card_giftcard_outlined,
      InteractionKind.orchardTree => Icons.park_rounded,
      InteractionKind.marketStall => Icons.storefront_rounded,
      InteractionKind.buildingDoor => Icons.door_front_door_outlined,
      InteractionKind.parkBench => Icons.weekend_outlined,
      InteractionKind.communityGarden => Icons.local_florist_outlined,
      InteractionKind.playground => Icons.park_rounded,
      InteractionKind.pond => Icons.phishing_rounded,
      InteractionKind.farmPlot => Icons.agriculture,
      InteractionKind.interiorStation => Icons.touch_app_rounded,
      null => Icons.touch_app_rounded,
    };
  }

  Widget _buildInteractionPromptPill(String label) {
    final enabled = widget.interactionEnabled;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: widget.onInteract,
          child: Opacity(
            opacity: enabled ? 1.0 : 0.72,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: AppTheme.cozyHudPanel(
                radius: 999,
                color: enabled
                    ? CozyPalette.forestGreen
                    : const Color(0xFF5A5248),
                borderColor: enabled
                    ? CozyPalette.honeyBright
                    : CozyPalette.hudBorder,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _iconForKind(widget.interactionKind),
                    size: 15,
                    color: enabled
                        ? CozyPalette.honeyBright
                        : CozyPalette.cardCream,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CozyPalette.cardCream,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (!enabled && widget.interactionDisabledReason != null) ...[
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: AppTheme.cozyHudPanel(radius: 10),
            child: Text(
              widget.interactionDisabledReason!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: CozyPalette.honeyBright,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildNearbyTargetSelector() {
    final activeKey =
        '${widget.interactionKind?.name ?? ''}:${widget.nearbyTargets.firstWhere((t) => t.label == widget.interactionLabel, orElse: () => widget.nearbyTargets.first).targetId ?? ''}';
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final target in widget.nearbyTargets.take(3))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: GestureDetector(
                onTap: () {
                  AudioManager.instance.playClick();
                  widget.onSelectTarget?.call(target);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: AppTheme.cozyHudPanel(
                    radius: 999,
                    color: target.key == activeKey
                        ? CozyPalette.meadowGreen
                        : CozyPalette.hudGlass,
                    borderColor: target.key == activeKey
                        ? CozyPalette.honeyBright
                        : CozyPalette.hudBorder,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _iconForKind(target.kind),
                        size: 11,
                        color: CozyPalette.cardCream,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        target.label,
                        style: const TextStyle(
                          color: CozyPalette.cardCream,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSideRail() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      decoration: AppTheme.cozyHudPanel(radius: 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () => setState(() => _railExpanded = !_railExpanded),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
              child: Icon(
                _railExpanded
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.menu_rounded,
                size: 16,
                color: CozyPalette.honeyBright,
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 160),
            crossFadeState: _railExpanded
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildSideButton(Icons.pause, 'Pause', widget.onPause),
                _buildSideButton(Icons.settings, 'Settings', widget.onSettings),
                _buildSideButton(Icons.assignment, 'Quests', widget.onQuests),
                _buildSideButton(Icons.build, 'Craft', widget.onCrafting),
                _buildSideButton(Icons.restaurant, 'Cook', widget.onCooking),
                if (widget.onCustomize != null)
                  _buildSideButton(Icons.person, 'Look', widget.onCustomize!),
                if (widget.onHelp != null)
                  _buildSideButton(
                    Icons.help_outline_rounded,
                    'Help',
                    widget.onHelp!,
                  ),
                if (widget.onSave != null)
                  _buildSideButton(Icons.save, 'Save', widget.onSave!),
              ],
            ),
            secondChild: const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildSideButton(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: () {
        AudioManager.instance.playClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: CozyPalette.cardCream),
            const SizedBox(height: 1),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFFDAD2C0),
                fontSize: 9,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final showFarmTools = widget.interactionKind == InteractionKind.farmPlot;
    final showAnimalActions =
        widget.interactionKind == InteractionKind.animal &&
        widget.onQuickFeedAnimal != null;
    final showOrchardActions =
        widget.interactionKind == InteractionKind.orchardTree &&
        (widget.orchardCanHarvest ||
            widget.orchardCanWater ||
            (!widget.orchardIsPlanted &&
                widget.orchardSaplingOptions.isNotEmpty)) &&
        widget.onQuickOrchardAction != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildFeedbackBar(),
        const SizedBox(height: 6),
        if (showFarmTools) ...[
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            child: widget.selectedTool.type == ToolType.seeds
                ? Padding(
                    key: const ValueKey<String>('seed_bar_visible'),
                    padding: const EdgeInsets.only(bottom: 6),
                    child: _buildSeedSelector(),
                  )
                : const SizedBox.shrink(
                    key: ValueKey<String>('seed_bar_hidden'),
                  ),
          ),
          _buildToolBar(),
          const SizedBox(height: 8),
        ] else if (showAnimalActions) ...[
          if (widget.animalFeedOptions.isNotEmpty) ...[
            _buildAnimalFeedSelector(),
            const SizedBox(height: 6),
          ],
          _buildAnimalActionBar(),
          const SizedBox(height: 8),
        ] else if (showOrchardActions) ...[
          if (!widget.orchardIsPlanted &&
              widget.orchardSaplingOptions.isNotEmpty) ...[
            _buildOrchardSaplingSelector(),
            const SizedBox(height: 6),
          ],
          _buildOrchardActionBar(),
          const SizedBox(height: 8),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            VirtualJoystick(
              onDirectionChanged: widget.onDirectionChanged,
              resetToken: widget.controlResetToken,
            ),
            const Spacer(),
            ActionButtons(
              onInteract: () {
                AudioManager.instance.playClick();
                widget.onInteract();
              },
              onInventory: () {
                AudioManager.instance.playClick();
                widget.onInventory();
              },
              onSettings: () {
                AudioManager.instance.playClick();
                widget.onSettings();
              },
              onPause: () {
                AudioManager.instance.playClick();
                widget.onPause();
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFeedbackBar() {
    final text = widget.feedbackMessage.isNotEmpty
        ? widget.feedbackMessage
        : 'Ready';
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 290),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: AppTheme.cozyHudPanel(radius: 999),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: CozyPalette.leafHighlight,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  layoutBuilder: (currentChild, previousChildren) {
                    return Stack(
                      alignment: Alignment.centerLeft,
                      children: [...previousChildren, ?currentChild],
                    );
                  },
                  child: Text(
                    text,
                    key: ValueKey<String>(text),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: CozyPalette.cardCream,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrchardSaplingSelector() {
    final options = widget.orchardSaplingOptions;
    final activeId =
        options.any((o) => o.itemId == widget.selectedOrchardSaplingId)
        ? widget.selectedOrchardSaplingId
        : options.first.itemId;
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        shrinkWrap: true,
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final option = options[index];
          final isActive = option.itemId == activeId;
          return GestureDetector(
            onTap: () => widget.onSelectOrchardSapling?.call(option.itemId),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: AppTheme.cozyHudPanel(
                radius: 16,
                color: isActive
                    ? CozyPalette.meadowGreen
                    : CozyPalette.hudGlass,
                borderColor: isActive
                    ? CozyPalette.cardCream
                    : CozyPalette.hudBorder,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.park_rounded,
                    size: 13,
                    color: CozyPalette.honeyBright,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${option.label} (${option.quantity})',
                    style: const TextStyle(
                      color: CozyPalette.cardCream,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildOrchardActionBar() {
    if (widget.orchardCanHarvest) {
      return _buildToolButton(
        icon: Icons.shopping_basket,
        label: 'Harvest Fruit',
        selected: true,
        onPressed: widget.onQuickOrchardAction!,
      );
    }
    if (widget.orchardCanWater) {
      return _buildToolButton(
        icon: Icons.water_drop,
        label: 'Water Tree',
        selected: true,
        onPressed: widget.onQuickOrchardAction!,
      );
    }
    return _buildToolButton(
      icon: Icons.park_rounded,
      label: 'Plant Sapling',
      selected: true,
      onPressed: widget.onQuickOrchardAction!,
    );
  }

  Widget _buildAnimalFeedSelector() {
    final options = widget.animalFeedOptions;
    final activeId = options.any((o) => o.itemId == widget.selectedAnimalFeedId)
        ? widget.selectedAnimalFeedId
        : options.first.itemId;
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        shrinkWrap: true,
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final option = options[index];
          final isActive = option.itemId == activeId;
          return GestureDetector(
            onTap: () => widget.onSelectAnimalFeed?.call(option.itemId),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: AppTheme.cozyHudPanel(
                radius: 16,
                color: isActive
                    ? CozyPalette.meadowGreen
                    : CozyPalette.hudGlass,
                borderColor: isActive
                    ? CozyPalette.cardCream
                    : CozyPalette.hudBorder,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.grass,
                    size: 13,
                    color: CozyPalette.honeyBright,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${option.label} (${option.quantity})',
                    style: const TextStyle(
                      color: CozyPalette.cardCream,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAnimalActionBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildToolButton(
            icon: Icons.grass,
            label: widget.animalFeedOptions.isNotEmpty ? 'Place Food' : 'Feed',
            selected: widget.animalFeedOptions.isNotEmpty,
            onPressed: widget.onQuickFeedAnimal!,
          ),
          if (widget.onQuickPetAnimal != null) ...[
            const SizedBox(width: 8),
            _buildToolButton(
              icon: Icons.favorite_outline,
              label: 'Pet',
              selected: false,
              onPressed: widget.onQuickPetAnimal!,
            ),
          ],
          if (!widget.animalIsPet &&
              widget.animalCanCollect &&
              widget.onQuickCollectAnimal != null) ...[
            const SizedBox(width: 8),
            _buildToolButton(
              icon: Icons.inventory_2_outlined,
              label: 'Collect',
              selected: true,
              onPressed: widget.onQuickCollectAnimal!,
            ),
          ],
          if (widget.animalIsPet && widget.onQuickTogglePetFollow != null) ...[
            const SizedBox(width: 8),
            _buildToolButton(
              icon: widget.animalIsFollowing
                  ? Icons.pause
                  : Icons.directions_walk,
              label: widget.animalIsFollowing ? 'Stay' : 'Follow',
              selected: widget.animalIsFollowing,
              onPressed: widget.onQuickTogglePetFollow!,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildToolBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildToolButton(
            icon: Icons.agriculture,
            label: 'Hoe',
            selected: widget.selectedTool.type == ToolType.hoe,
            onPressed: widget.onSelectHoe,
          ),
          const SizedBox(width: 8),
          _buildToolButton(
            icon: Icons.water_drop,
            label: 'Water',
            selected: widget.selectedTool.type == ToolType.wateringCan,
            onPressed: widget.onSelectWateringCan,
          ),
          const SizedBox(width: 8),
          _buildToolButton(
            icon: Icons.grass,
            label: 'Seeds',
            selected: widget.selectedTool.type == ToolType.seeds,
            onPressed: _onSeedsPressed,
          ),
          const SizedBox(width: 8),
          _buildToolButton(
            icon: Icons.shopping_basket,
            label: 'Harvest',
            selected: widget.selectedTool.type == ToolType.harvest,
            onPressed: widget.onSelectHarvest,
          ),
        ],
      ),
    );
  }

  void _onSeedsPressed() {
    if (widget.selectedTool.type == ToolType.seeds &&
        widget.selectedTool.seedItemId != null) {
      widget.onSelectSeed(widget.selectedTool.seedItemId!);
      return;
    }
    String? fallbackSeed;
    for (final entry in widget.seedQuantities.entries) {
      if (entry.value > 0) {
        fallbackSeed = entry.key;
        break;
      }
    }
    fallbackSeed ??= widget.seedQuantities.keys.isNotEmpty
        ? widget.seedQuantities.keys.first
        : 'seed_turnip';
    widget.onSelectSeed(fallbackSeed);
  }

  Widget _buildSeedSelector() {
    final keys = widget.seedQuantities.isNotEmpty
        ? widget.seedQuantities.keys.toList()
        : _seedLabels.keys.toList();
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        shrinkWrap: true,
        itemCount: keys.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final seedId = keys[index];
          final qty = widget.seedQuantities[seedId] ?? 0;
          final isActive = widget.selectedTool.seedItemId == seedId;
          final label = _seedLabels[seedId] ?? AppTheme.formatDisplayId(seedId);
          final dotColor = _seedColors[seedId] ?? CozyPalette.meadowGreen;
          return GestureDetector(
            onTap: () => widget.onSelectSeed(seedId),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: AppTheme.cozyHudPanel(
                radius: 16,
                color: isActive
                    ? CozyPalette.meadowGreen
                    : CozyPalette.hudGlass,
                borderColor: isActive
                    ? CozyPalette.cardCream
                    : CozyPalette.hudBorder,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white54, width: 0.8),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$label ($qty)',
                    style: const TextStyle(
                      color: CozyPalette.cardCream,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildToolButton({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onPressed,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x38000000),
                  blurRadius: 5,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Material(
              color: selected ? CozyPalette.meadowGreen : CozyPalette.hudGlass,
              shape: CircleBorder(
                side: BorderSide(
                  color: selected
                      ? CozyPalette.cardCream
                      : CozyPalette.hudBorder,
                  width: selected ? 2 : 1.5,
                ),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onPressed,
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(icon, color: CozyPalette.cardCream, size: 20),
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: selected ? const Color(0xFFD5F29E) : CozyPalette.cardCream,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              shadows: const [Shadow(color: Colors.black87, blurRadius: 3)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip({
    required IconData icon,
    required String label,
    Color color = CozyPalette.cardCream,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: AppTheme.cozyHudPanel(radius: 16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: CozyPalette.cardCream,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
