# Decision Log — My Little Town: Pixel Days

## 2026-12-01 — Phase 1 decisions

- **Flame version**: 1.38.2 (stable via pub).
- **Local persistence**: Hive 2.2.3 + hive_flutter 1.1.0; JSON string in Hive
  box; data model owns serialization.
- **Firebase packages**: firebase_core, firebase_auth, cloud_firestore.
- **Result type**: custom sealed `Result<T>` with helper functions (generic
  factories caused analyzer issues in current Dart version).
- **Camera**: custom `DefaultCameraController` wrapping Flame camera.
- **Feature modules**: interface boundaries created for Phase 2+.
- **Firebase**: prepared only; no config files or credentials added.

## 2026-12-01 — Environment notes

- Flutter 3.47.9, Dart 3.13.7.
- JDK 17, Android SDK at `D:\Android\Sdk`.
- No GitHub CLI / no git repository yet.
