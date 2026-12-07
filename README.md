# My Little Town: Pixel Days

Original cozy 2.5D farming and daily life-simulation mobile game built with **Flutter**, **Dart**, **Flame**, and **Hive**.

## Project Overview

- **Package:** `dev.mylittletown.my_little_town` (`v1.0.0+1`)
- **Engine & UI:** Flutter (Material 3) + Flame `1.38.2` (2.5D procedural rendering, zero external binary image/audio assets required)
- **Local Persistence:** Hive `2.2.3` + `hive_flutter` `1.1.0` (schema v1 `PlayerSave`)
- **Cloud Readiness:** `firebase_core` / `firebase_auth` / `cloud_firestore` wired cleanly behind offline-safe guards (`FirebaseService` falls back gracefully to local Hive storage when unconfigured)
- **Target Device Class:** Android 11 (API 30+), tested layout profile `360 x 820` dp (`1080 x 2460` @ 3.0x), 4 GB RAM (`Infinix X6812`)

## Implemented Gameplay Systems

- **Farming & Orchard:** Tillable farm plots, 5 seasonal crops, 5 fruit tree species across 7 growth stages, watering & harvest loops
- **Animals & Town Services:** 10 animal/pet species with enclosure boundaries, feeding & production; 8 enterable buildings with town services (Farmhouse, General Store, Supermarket, Restaurant, Hiring Office, Town Bank, Town Hospital, Police Station)
- **Living Neighbourhood:** 11 villagers (adult men, women, and children) with daily schedules, social interactions, daily friendship caps, cycled dialogue, and quests
- **Daily Life & Home Routine:** Player `energy`, `hunger`, `hygiene`, and `sleep` progression; farmhouse cooking, fridge/storage, sink/shower, and overnight sleep day-advancement
- **Customization & Settings:** Procedural character appearance editor, local preferences persistence, responsive touch joystick & HUD

## Toolchain Commands (Windows Workspace)

```powershell
D:\flutter\bin\flutter.bat pub get
D:\flutter\bin\dart.bat format .
D:\flutter\bin\flutter.bat analyze
D:\flutter\bin\flutter.bat test test/unit/ test/widget/
D:\flutter\bin\flutter.bat build apk --release
```

## Documentation

- **Project Report:** [docs/report.md](file:///D:/Little_Town/docs/report.md)
- **Presentation Slides:** [docs/ppt.md](file:///D:/Little_Town/docs/ppt.md)
- **Viva Preparation Guide:** [viva.md](file:///D:/Little_Town/viva.md)
