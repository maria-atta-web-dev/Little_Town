import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:my_little_town/app/app_theme.dart';
import 'package:my_little_town/core/services/service_locator.dart';
import 'package:my_little_town/data/models/player_save.dart';
import 'package:my_little_town/data/repositories/player_save_repository.dart';
import 'package:my_little_town/features/farming/farming_system.dart';
import 'package:my_little_town/features/inventory/inventory.dart';
import 'package:my_little_town/features/player/player_model.dart';
import 'package:my_little_town/features/settings/settings.dart';
import 'package:my_little_town/game/world/game_world.dart'
    show InteractionKind, InteractionPrompt;
import 'package:my_little_town/presentation/screens/settings_screen.dart';
import 'package:my_little_town/presentation/screens/start_menu_screen.dart';
import 'package:my_little_town/presentation/screens/widgets/game_hud.dart';
import 'package:my_little_town/presentation/screens/widgets/virtual_joystick.dart';

class _MemRepo implements PlayerSaveRepository {
  @override
  Future<void> delete() async {}

  @override
  Future<PlayerSave?> load() async => null;

  @override
  Future<PlayerSave> loadOrCreate() async => PlayerSave.initial('local_player');

  @override
  Future<void> save(PlayerSave save) async {}
}

void main() {
  testWidgets(
    'VirtualJoystick HUD pad supports press, hold, diagonal normalization, release, cancel & resetToken',
    (WidgetTester tester) async {
      final emitted = <MovementInput>[];
      var resetToken = 0;

      late StateSetter outerSetState;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                outerSetState = setState;
                return Center(
                  child: VirtualJoystick(
                    resetToken: resetToken,
                    onDirectionChanged: emitted.add,
                  ),
                );
              },
            ),
          ),
        ),
      );

      final center = tester.getCenter(find.byType(VirtualJoystick));
      final g1 = await tester.startGesture(
        center + const Offset(0, -24),
        pointer: 1,
      );
      await tester.pump();
      expect(emitted.last.isMoving, isTrue);
      expect(emitted.last.direction!.y, lessThan(-0.5));
      expect(emitted.last.direction!.x, closeTo(0.0, 0.05));

      await g1.moveTo(center + const Offset(40, -40));
      await tester.pump();
      expect(emitted.last.direction!.length, closeTo(1.0, 0.05));
      expect(emitted.last.direction!.x, greaterThan(0.6));
      expect(emitted.last.direction!.y, lessThan(-0.6));

      await g1.up();
      await tester.pump();
      expect(emitted.last.isMoving, isFalse);

      final g2 = await tester.startGesture(
        center + const Offset(-26, 0),
        pointer: 2,
      );
      await tester.pump();
      expect(emitted.last.isMoving, isTrue);

      await g2.cancel();
      await tester.pump();
      expect(emitted.last.isMoving, isFalse);

      final g3 = await tester.startGesture(
        center + const Offset(24, 0),
        pointer: 3,
      );
      await tester.pump();
      expect(emitted.last.isMoving, isTrue);

      outerSetState(() => resetToken++);
      await tester.pump();
      expect(emitted.last.isMoving, isFalse);
      await g3.up();
    },
  );

  testWidgets(
    'GameHUD shows nearby target selector chips and switches active target',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2460);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      InteractionPrompt? chosen;
      const targets = <InteractionPrompt>[
        InteractionPrompt(
          label: 'Till Soil',
          kind: InteractionKind.farmPlot,
          targetId: 'plot_0_0',
        ),
        InteractionPrompt(
          label: 'Talk to Mara',
          kind: InteractionKind.npc,
          targetId: 'npc_mayor_mara',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: GameHUD(
              coins: 100,
              day: 1,
              timeOfDay: '08:00',
              energy: 100,
              onDirectionChanged: (_) {},
              onInteract: () {},
              onInventory: () {},
              onSettings: () {},
              onPause: () {},
              onQuests: () {},
              onCrafting: () {},
              onCooking: () {},
              onSelectHoe: () {},
              onSelectWateringCan: () {},
              onSelectHarvest: () {},
              onSelectSeed: (_) {},
              selectedTool: SelectedTool(type: ToolType.hoe),
              seedQuantities: const {'seed_turnip': 3},
              feedbackMessage: 'Ready',
              interactionLabel: 'Till Soil',
              interactionKind: InteractionKind.farmPlot,
              nearbyTargets: targets,
              onSelectTarget: (t) => chosen = t,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Talk to Mara'), findsOneWidget);
      await tester.tap(find.text('Talk to Mara'));
      await tester.pumpAndSettle();
      expect(chosen?.kind, InteractionKind.npc);
    },
  );

  testWidgets(
    'Credits show Maria, Azka, and Jumaira in StartMenu and Settings',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2460);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      ServiceLocator.instance.registerSingleton<PlayerSaveRepository>(
        _MemRepo(),
      );

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const StartMenuScreen()),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Credits'));
      await tester.tap(find.text('Credits'));
      await tester.pumpAndSettle();

      expect(find.text('Developed by:'), findsOneWidget);
      expect(find.text('• Maria'), findsOneWidget);
      expect(find.text('• Azka'), findsOneWidget);
      expect(find.text('• Jumaira'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: SettingsScreen(settings: SettingsFeatureImpl(), onClose: () {}),
        ),
      );
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Credits'));
      await tester.pumpAndSettle();

      expect(find.text('Developed by:'), findsOneWidget);
      expect(find.text('• Maria'), findsOneWidget);
      expect(find.text('• Azka'), findsOneWidget);
      expect(find.text('• Jumaira'), findsOneWidget);
    },
  );
}
