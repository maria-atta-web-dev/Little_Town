# Current Working Features and Visual Audit

**Project:** My Little Town: Pixel Days  
**Audit Date:** 2026-12-02  
**Target Device Verified:** Infinix Hot 11S (`Infinix_X6812`), Android 11 (API 30), 4 GB RAM, physical `1080 × 2460` (`480 dpi`, `devicePixelRatio = 3.0`, Flutter logical dimensions `360 × 820` dp)  
**Pre-Polish Backup:** `C:\Users\DELL\.gemini\antigravity\brain\008bf994-6ace-452a-8343-7f08630697fd\scratch\backup_pre_visual_polish.zip`

---

## 1. Feature Inventory & Visual Audit

| Feature | Works? | Screen / Component | Current Visual Quality | Visual Improvements Needed | Safe to Modify? |
|---|---|---|---|---|---|
| **Splash & Boot** | Yes (verified on device) | `lib/presentation/screens/splash_screen.dart` | Clean minimal splash with progress indicator and retry state on error. | Align backdrop, emblem framing, and typography with unified cozy parchment/meadow palette. | Yes |
| **Start Menu** | Yes (tested & verified on device) | `lib/presentation/screens/start_menu_screen.dart` | Plain flat `#F6EFE0` parchment screen with small leaf box and basic buttons (`New Game`, `Continue Game`, `Customize Character`, `Settings`, `Credits`). | Add lightweight custom-painted cozy sky/hills/farmhouse backdrop, wooden/parchment title plaque, richer button hierarchy, while keeping exact test labels (`My Little Town: Pixel Days`, `New Game`) and `360 × 820` safe-area fit. | Yes (preserve widget test strings) |
| **Character Customization** | Yes (verified on device; persists via repository) | `lib/presentation/screens/character_customization_screen.dart` | Functional live `CustomPainter` preview + color/hair/outfit selectors; however, `Customize Character` title truncates to `Customize ...` on `360` dp width because `Random` & `Reset` text buttons crowd the AppBar. | Fix AppBar overflow on `360` dp (compact icon buttons with tooltips or shorter title), frame preview on a cozy meadow card, refine option chip styling. | Yes (preserve tests & controller calls) |
| **Gameplay World & Camera** | Yes (verified live movement & `DefaultCameraController`) | `lib/game/my_little_town_game.dart`, `lib/game/world/game_world.dart`, `lib/game/camera/camera_controller.dart`, `lib/game/rendering/world_renderer.dart` | Uniform `32×32` checkerboard grass grid feels artificial; flat color day/night overlay. | Bake organic grass tufts, subtle wildflowers/pebbles, warm clearing, and perimeter timber/hedge border into `_cachedTerrain` (`ui.Picture`, zero per-frame draw overhead); add lightweight rain streak visual when raining. | Yes |
| **Environment, Buildings & Pond** | Yes (shop door, farmhouse sleep, pond fishing, village layout verified) | `lib/features/farming/environment.dart` | Buildings (`FarmhouseComponent`, `BarnComponent`, `GeneralStoreComponent`, `VillagerHouseComponent`) are flat geometric polygons; all 6 villager houses look identical; pond (`WaterComponent`) is a plain rounded rectangle; path intersections show dark border boxes. | Add roof shingle/timber beams, porch/window details, General Store awning/sign, per-villager roof/trim accents, organic pond shoreline + reeds, seamless paths, layered tree foliage highlights, and subtle shadow depth. | Yes (keep bounds & `Interactable` areas unchanged) |
| **Farming Plots & Crops** | Yes (till, plant, water, grow, harvest verified live) | `lib/features/farming/farm_plot.dart` | Soil states and crop icons are recognizable, but borders/furrows look flat and ready-to-harvest ring is static. | Add warm wooden plot border, richer furrow shading, layered leaf/fruit highlights, and gentle ready-crop bob/sparkle + brief tool splash ring. | Yes |
| **Player Character & Animations** | Yes (360° joystick walk, idle, tool use, appearance sync) | `lib/features/player/player_component.dart` | Basic procedural shapes for limbs/head/body/tool; limited shading/outline contrast against grass. | Improve proportions, subtle outline contrast, hat/hair/tool shading, smooth walk bob & tool swing arc visual. | Yes |
| **NPCs & Dialogue / Gifting** | Yes (Mayor Mara, etc., talk + gift dialog verified) | `lib/features/npc/npc_component.dart`, `lib/presentation/screens/game_screen.dart` (`_NPCInteractionDialog`) | Simple procedural NPC body/head; dialogue dialog uses basic styling and shows raw snake_case item IDs in gift chips. | Refine NPC sprite silhouette/details & Cozy HUD dialog card; format gift item names nicely. | Yes |
| **Animals & Pets** | Yes (Chicken, Cow, Sheep, Dog, Cat; feed, collect, follow verified) | `lib/features/animals/animal_component.dart`, `lib/presentation/screens/game_screen.dart` (`_AnimalInteractionDialog`) | Recognizable simple geometric shapes; interaction dialog is plain. | Add subtle ear/eye/coat highlights, ground shadow, and cohesive cozy card styling in `_AnimalInteractionDialog`. | Yes |
| **Gameplay HUD & Touch Controls** | Yes (verified live on `360 × 820`) | `lib/presentation/screens/widgets/game_hud.dart`, `virtual_joystick.dart`, `action_buttons.dart` | Readable dark glass theme, but top bar lacks weather icon & visual energy bar; feedback bar spans full bottom width over farm plots; right-side rail (7 buttons) is always expanded; joystick & buttons look utilitarian. | Add compact weather icon & energy fill gauge in top bar, collapsible right rail toggle, sleek centered feedback pill, tactile cozy-styled joystick & tool/action buttons with zero overflow on `360 × 820`. | Yes (preserve `responsive_ui_test.dart` contracts) |
| **Inventory Screen** | Yes (verified on device) | `lib/presentation/screens/inventory_screen/inventory_screen.dart` | 4-column grid on `360` dp squishes item labels (`Strawberry ...`, `Wooden Fe...`), leaving dead space above the bottom details/sell panel. | Use 3 columns below `390` dp with `maxLines: 2` readable names, richer cozy item tiles & badge counts, polished details & Sell All footer. | Yes |
| **Shop Screen** | Yes (via General Store door) | `lib/presentation/screens/shop_screen/shop_screen.dart` | Decent `CozyPalette.cardCream` styling, basic quantity modal/panel. | Unify header banner, item cards, gold chip, and purchase button polish. | Yes |
| **Quest Journal** | Yes (verified on device) | `lib/presentation/screens/quest_screen/quest_screen.dart` | Clean card structure, but displays raw IDs like `npc_mayor_mara: 0 / 1`, `wooden_fence: 0 / 1`, `fish_minnow: 0 / 2`. | Format IDs to readable display names, add status pill badges & cozy parchment/progress bars. | Yes |
| **Crafting & Cooking Screens** | Yes (verified on device) | `lib/presentation/screens/crafting_screen/crafting_screen.dart`, `lib/presentation/screens/cooking_screen/cooking_screen.dart` | Shows raw IDs (`material_wood: 0 / 5`, `Output: wooden_fence x1`, `turnip: 0 / 1`, `Output: vegetable_soup x1`). | Format ingredient/output names nicely, style availability chips, unify cozy workshop/kitchen cards. | Yes |
| **Settings Screen** | Yes (verified on device) | `lib/presentation/screens/settings_screen.dart` | Well-organized grouped cards (`Audio`, `Gameplay`, `Language`, `Save & Cloud`, `About`). | Minor visual alignment with updated `AppTheme` card/section header styles. | Yes |
| **Farmhouse Sleep & Pond Fishing Dialogs** | Yes | `lib/presentation/screens/game_screen.dart` | Standard `AlertDialog` styling. | Apply cohesive cozy parchment card, clear icons, and formatted catch/rest feedback. | Yes |
| **Local Save (Hive) & Offline-Safe Firebase** | Yes (Hive save/load verified; Firebase offline fallback verified) | `lib/data/` | Functional persistence and safe offline handling. | Do not alter schema or cloud sync safety rules. | Do not alter logic |

---

## 2. Incomplete / Stubbed Features (Explicitly Out of Scope — Do Not Expose Fake UI)

- **Achievements (`lib/features/achievements/achievements.dart`)**: Interface/model stub only, not wired to a screen. Leave untouched.
- **Buildings Construction System (`lib/features/buildings/buildings.dart`)**: Interface stub only (pre-placed buildings exist in `EnvironmentManager`). Leave untouched.
- **Exploration Zones (`lib/features/exploration/exploration.dart`)**: Interface stub only. Leave untouched.
- **Audio (`hasAudioAssets => false`)**: No bundled `.mp3`/`.wav`/`.ogg` audio files; settings toggles persist preferences safely without crashing. Leave untouched.
- **Onboarding (`OnboardingScreen`)**: Route exists but unused in main boot flow. Leave untouched.
- **Live Firebase Cloud Sync**: `google-services` / `firebase_options.dart` intentionally unconfigured (no paid Firebase setup). Keep offline-safe handling intact.

---

## 3. Summary of Target Device Constraints (`Infinix_X6812`)

- **Physical Resolution:** `1080 × 2460` (`480 dpi`, `devicePixelRatio = 3.0`)
- **Flutter Logical Dimensions:** `360 × 820` dp (narrow portrait layout requires `<= 3` grid columns in Inventory and compact AppBar actions to prevent ellipsis truncation).
- **RAM Budget (4 GB device):** Baseline verified memory before polish is `Total PSS: 95,419 KB` (`SwapPSS: 190 KB`). All visual upgrades in `WorldRenderer` / `EnvironmentManager` / Flame components must use pre-cached `ui.Picture` / cached `Paint` / cached `Path` objects without per-frame object allocations or heavy particle bursts.
