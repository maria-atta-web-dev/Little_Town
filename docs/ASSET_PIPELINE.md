# Asset Pipeline — My Little Town: Pixel Days

## 1. Goal

A controlled, reviewable path from source artwork to game-ready assets.

## 2. Stages

1. **Source artwork** — original sketches/pixels in design tools (Aseprite,
   Photoshop, Krita). Must be original work or properly licensed.
2. **Approved assets** — curated folder, reviewed, versioned.
3. **Intermediate files** — layered/source exports.
4. **Exported game assets** — runtime formats (JSON atlas / PNG).
5. **Visual references** — final look references (folder: `assets/reference`).

## 3. Naming convention

`<category>/<name>/<name>_<variant>.png`, e.g. `farm/plot_wheat_ready_1.png`.

## 4. Rules

- Never replace an approved asset automatically with a placeholder.
- Placeholders are only for runtime scaffolding, clearly marked.
- Runtime code references assets via `lib/assets/assets_manifest.dart`.

## 5. Phase 1 status

No runtime assets yet. Pipeline documentation prepared; implementation starts
with Phase 2 art pass.
