# AGENTS.md — My Little Town: Pixel Days

Permanent project rules and instructions for every AI coding agent working on this repository. Read this before making changes.

## 1. Project identity

- Name: My Little Town: Pixel Days
- Package: `dev.mylittletown.my_little_town`
- Root: `D:\Little_Town` (the workspace). Do NOT create a separate `MyLittleTown_Rebuilt` folder — this repo IS the rebuilt project.
- Preserve existing folders: `C:\Users\DELL\Desktop\game` and `D:\my_little_town` if they ever appear (currently absent). Never delete/overwrite them.

## 2. Technology stack (do not change without approval)

- Flutter (stable) + Dart
- Flame 1.38.2 (2D game engine)
- Hive 2.2.3 + hive_flutter 1.1.0 (local persistence)
- firebase_core / firebase_auth / cloud_firestore (prepared, NOT connected; no billing)
- flutter_lints 6.0.0
- Target: Android API 30 (Android 11), Infinix X6812, ~1080x2460, 4 GB RAM
- Orientation: responsive (inspect config before locking); touch input + safe areas

## 3. Flutter/Dart toolchain (NOT on PATH)

Flutter SDK lives at `D:\flutter`. Always invoke with the full path:

```
D:\flutter\bin\flutter.bat <command>
D:\flutter\bin\dart.bat <command>
```

Do not rely on `flutter`/`dart` being on PATH.

## 4. Layered architecture (keep responsibilities separate)

```
presentation (screens/widgets)
  -> game (Flame: game, world, renderer, camera, time)
  -> data (models, repositories, synchronizer) -> storage (Hive / Firebase)
  -> core (constants, exceptions, logger, result, service locator)
  -> features (farming, inventory, economy, npc, quests, ...)
```

Dependency direction: screens/gameplay depend on core + data interfaces only. Game code depends on Flame. Data depends on Hive/Firebase interfaces only. Firebase is never referenced directly from gameplay.

Layer folder map under `lib/`:
- `app/` — app config, theme, router, root widget
- `core/` — constants, errors, logging, services (locator), utils (result)
- `game/` — FlameGame, GameWorld, WorldRenderer, CameraController, GameTimeSystem
- `data/` — models (player_save), repositories (local/cloud), synchronization
- `features/` — one folder per feature (farming, inventory, economy, npc, player, quests, animals, buildings, cooking, crafting, fishing, seasons, weather, settings, achievements, exploration, character_customization)
- `presentation/screens/` — splash, start menu, game
- `assets/` — asset manifest

Each feature folder has a `<feature>.dart` contract/barrel file.

## 5. Coding conventions

- Dart 3, SDK constraint `^3.13.7`
- Follow `package:flutter_lints/flutter.yaml` (see `analysis_options.yaml`)
- Run `D:\flutter\bin\flutter.bat format .` before committing
- Run `D:\flutter\bin\flutter.bat analyze` — must be clean (no issues)
- Run `D:\flutter\bin\flutter.bat test` — all tests must pass
- Descriptive class names, meaningful doc comments on public APIs
- No comments inside function bodies unless asked (project rule: do not add comments)
- Avoid huge files; one responsibility per file
- Data-driven design: item/NPC/quest data in models, not hardcoded in UI
- No placeholders disguised as finished features
- Error handling: use `AppException` hierarchy + `AppErrorHandler` + `Result` type
- Service locator: `ServiceLocator.instance` in `lib/core/services/service_locator.dart`
- Never commit secrets, API keys, passwords, private certificates, Firebase service-account files

## 6. Safety rules

- Do not enable paid billing or Firebase without explicit user permission.
- Cloud saves must be user-specific, protected by auth + security rules; never overwrite a newer save with an older one.
- Handle offline play, failed sync, and save conflicts safely.
- No destructive operations without permission.
- Initialize Git; make logical commits after stable milestones.
- Do not change the tech stack without explaining why.

## 7. Commands

```
D:\flutter\bin\flutter.bat pub get
D:\flutter\bin\flutter.bat analyze
D:\flutter\bin\flutter.bat test
D:\flutter\bin\flutter.bat format .
D:\flutter\bin\flutter.bat build apk --debug
```

Note: `flutter build apk --debug` first run is slow (~15-20 min on 4 GB RAM) due to Gradle setup; subsequent runs are faster.

## 8. Documentation (keep updated after every phase)

- `docs/GAME_DESIGN_DOCUMENT.md` — game concept, loops, world, systems
- `docs/TECHNICAL_ARCHITECTURE.md` — architecture, modules, data models
- `docs/ASSET_PIPELINE.md` — asset naming, sprite dims, animation, licensing
- `docs/VISUAL_STYLE_GUIDE.md` — color palettes, visual identity
- `docs/SAVE_DATA_DESIGN.md` — save schema
- `docs/FIREBASE_ARCHITECTURE.md` — cloud save design
- `docs/PERFORMANCE_PLAN.md` — performance targets
- `docs/TESTING_STRATEGY.md` — tests, validation, limitations
- `docs/DECISIONS_LOG.md` — architectural decisions
- `docs/PHASE_REPORTS/` — per-phase reports
- `docs/PROJECT_STATUS.md` — current status (update after each phase)
- `docs/PHASE_1_FOUNDATION_REPORT.md` — Phase 1 record

## 9. Continuity files

- `AGENTS.md` — this file (permanent rules)
- `HANDOFF.md` — latest status, next tasks, continuation instructions (update after each phase)

## 10. Definition of done for a feature

Implemented AND connected to real game state, AND tested, AND analyze clean, AND format applied, AND docs updated, AND git commit created. Never report a feature complete unless verified.
