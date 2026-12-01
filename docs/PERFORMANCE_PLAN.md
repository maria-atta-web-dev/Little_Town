# Performance Plan — My Little Town: Pixel Days

## 1. Targets

- 30 FPS on Infinix X6812 (4 GB RAM, Android 11 / API 30).
- Keep frame budget under 16 ms.

## 2. Phase 1 measures

- Minimal Flame world (one renderer, default camera).
- No heavy textures loaded yet.

## 3. Phase 2+ work

- Sprite batching, object pooling, parallax layers.
- Reduced texture sizes.

## 4. Device notes

- Physical display 1080x2460; logical resolution handled by Flutter/Flame.
- Avoid per-frame allocations in render methods.
