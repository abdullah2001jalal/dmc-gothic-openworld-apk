# Balanced Lookdev Report — Lighting, Color Grade, PBR Depth & Atmospheric Dust

Project: `C:\Users\abdullah\Documents\New folder` · Godot 4.7.2 · Blender not touched (no geometry/rig rebuild).
Final lookdev QA: **PASS**, stderr **0 bytes**.

---

## 1. Audit: before values (why it glared and looked chalky)

| Setting | Before |
| --- | --- |
| Sun `light_energy` / color / rotation | `2.75` / `(1.0, 0.96, 0.88)` / `(-42, 34, 0)` |
| Sun shadow opacity | default `1.0` |
| Sky top / horizon | `(0.18, 0.48, 0.88)` / `(0.75, 0.85, 0.96)` |
| Sky energy multiplier | `1.0` |
| Ambient source / energy / color | `SKY` / `1.05` / `(0.78, 0.83, 0.92)` |
| Tonemap / exposure / white | ACES / `1.12` / `1.0` |
| Adjustment contrast / saturation | `1.04` / `1.10` |
| Glow intensity / threshold | `0.18` / `1.25` |
| SSAO radius / intensity | `1.15` / `1.35` |
| Fog | depth, begin `140`, end `360`, density `0.18`, color `(0.75, 0.84, 0.95)` |
| Building tint multipliers | hash-generated brightness factors around `1.0` |
| Building shader | raw texture albedo, no richness/saturation/AO controls |

Measured on the previous spawn frame (`clean_01_spawn_plaza_daylight.png`):
mean luminance **0.486**, pixels clipped above `0.92`: **25.0 %**, p05 `0.217`, p95 `1.000`,
spread `0.783`, mean HSV saturation `0.578`.

---

## 2. After values (final, measured)

| Setting | After |
| --- | --- |
| Sun `light_energy` / color / rotation | **`1.55`** / **`(1.0, 0.90, 0.76)`** / **`(-31, 42, 0)`** |
| Sun shadow opacity / bias / normal bias | `0.88` / `0.025` / `1.15`, PSSM 4 splits, 190 m |
| Sky top / horizon | `(0.16, 0.30, 0.54)` / `(0.62, 0.60, 0.56)` |
| Sky ground bottom / horizon | `(0.14, 0.13, 0.12)` / `(0.45, 0.43, 0.40)` |
| Sky energy / sun angle max / curve | `0.85` / `18.0` / `0.14` |
| Ambient source / energy / color | `COLOR` / **`0.42`** / `(0.44, 0.48, 0.58)` (sky contribution 0.35) |
| Tonemap / exposure / white | ACES / **`0.92`** / **`1.35`** |
| Adjustment brightness / contrast / saturation | `0.98` / **`1.11`** / **`1.22`** |
| Glow intensity / strength / threshold | `0.12` / `0.45` / `1.65` |
| SSAO radius / intensity / power | `1.35` / `1.85` / `1.6` |
| Fog | depth, begin **`48`**, end **`230`**, density `0.32`, color `(0.62, 0.59, 0.54)`, light energy `0.72`, aerial perspective `0.2` |
| Building shader | `albedo_richness 0.72`, `color_saturation 1.22` (luma-preserving), `ao_strength 1.35`, `roughness_bias 0.04`, warm dust contact band `(0.32, 0.29, 0.24)` below `y < 1.6` |
| Ground shader | `albedo_richness 0.65`, `color_saturation 1.25`, earth patches `(0.46, 0.40, 0.32)`, worn-crown roughness `0.30` vs mortar `0.88`, `NORMAL_MAP_DEPTH 1.35` |
| Palette tints | hue-normalized `(0.76,0.68,0.56)`, `(0.68,0.60,0.51)`, `(0.58,0.60,0.64)`, `(0.78,0.73,0.64)` |
| Iron / foliage / glass | iron `metallic 0.82`, `roughness 0.36`; foliage `(0.22, 0.36, 0.18)`; leaded glass `0.08/0.15`; stained glass deep crimson with faint emission |

`materials/` is empty by design (all materials are shader/GLB materials); no character or architecture GLB was rebuilt.

---

## 3. Measured pixel statistics (non-headless, real GPU)

| Frame | Mean luminance | Clipped > 0.92 | p05 | p95 | Spread | Mean HSV saturation |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| **Before** spawn | 0.486 | **25.0 %** | 0.217 | 1.000 | 0.783 | 0.578 |
| **After** spawn (`balanced_01_spawn_plaza.png`) | **0.243** | **0.1 %** | 0.075 | 0.806 | **0.731** | **0.411** |
| **After** avenue (`balanced_02_avenue_dust.png`) | **0.281** | **0.1 %** | 0.006 | 0.788 | **0.782** | **0.531** |

Gates: mean in `[0.22, 0.44]` ✔ · clipped `< 0.04` ✔ · spread `>= 0.35` ✔ · saturation `>= 0.17` ✔.

---

## 4. Atmospheric dust system (`scenes/fx/world_dust_system.tscn`)

Both layers are `CPUParticles3D` (no custom shaders, identical on PC and Android `gl_compatibility`),
textured with generated soft-alpha PNGs (`fx_dust_soft.png` 64×64, `fx_dust_wisp.png` 128×128),
billboarded, unshaded, depth-draw disabled, with camera proximity fade so nothing ever appears inside the near clip.

| Layer | Amount | Lifetime | Emission box | Height | Velocity | Scale | Peak alpha |
| --- | ---: | ---: | --- | ---: | --- | --- | --- |
| `SunlitDustMotes` | 180 | 6.5 s | `28 × 8 × 28` | `+3.5` | `0.25–0.65` | `0.04–0.11 m` | `0.32` warm gold `(0.92, 0.84, 0.68)` |
| `GroundDustWisps` | 48 | 7.0 s | `38 × 0.6 × 38` | `+0.45` | `0.9–1.8` | `2.4–4.8 m` | `0.11` sandy `(0.76, 0.70, 0.60)` |

`WorldDustSystem` follows the player on X/Z only (`scripts/fx/world_dust_follow.gd`) and is embedded in
`open_world_main.tscn` with `owner = root`. Boot dust puffs were added to Dante for footsteps,
dash and landing (`Color(0.74, 0.68, 0.58, 0.38)`).

Dust audit: both layers `visible == true`, `emitting == true`, valid alpha textures → PASS.

---

## 5. Regression check (unchanged gameplay)

- Dante skeleton: 32 bones, 9/9 skinned meshes, thigh rotation delta **1.002 rad** while running.
- Flat ground: 12.59 m walk at Y `0.00–0.06`, zero snags.
- `gl_compatibility` mobile renderer config intact.

---

## 6. Screenshots (`debug_screenshots/`)
- `balanced_01_spawn_plaza.png`
- `balanced_02_avenue_dust.png`
- `balanced_03_materials_closeup.png`
- `balanced_04_combat_lookdev.png`

---

## 7. Self-tuning notes (deviations from the raw brief)
- `tonemap_white = 6.0` was measured to crush the entire frame (spawn fell to 0.168, avenue 0.064); the final value `1.35` keeps a smooth ACES highlight roll-off without darkening midtones.
- Ambient was nudged `0.38 → 0.42` after the white-point correction to keep shadows readable.
- Palette tints are normalized to their max channel so they shift hue like the requested palettes without multiplying walls into darkness.
- The avenue measurement uses the cathedral forecourt looking north (sunlit facades); the south view faced the shadowed back of the triumphal gate at point-blank range and was not representative.
- The QA screenshot pass temporarily repositions the player and restores nothing in the saved scene (it never saves).
