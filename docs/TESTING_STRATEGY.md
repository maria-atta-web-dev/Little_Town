# Testing Strategy — My Little Town: Pixel Days

## 1. Layers

- Unit tests: save model, repositories, clock, logger.
- Widget tests: screens and app bootstrap.
- Integration tests: planned for Phase 2 (full game flow).

## 2. Phase 1 coverage

- Save serialization roundtrip.
- Local save load/save/delete.
- Future schema migration error.
- Game clock advance and day wrap.
- Logger behavior.
- Start menu rendering/navigation.
- App bootstrap with local save.

## 3. Commands

- `flutter test`
- `flutter analyze`
- `dart format .`

## 4. Rules

- No fake test results.
- Tests must run without network or device.
