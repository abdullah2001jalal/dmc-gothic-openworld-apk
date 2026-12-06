# DMC Gothic Open World — Clean-Slate AAA Rebuild Report

Project: `C:\Users\abdullah\Documents\New folder` (Godot 4.7.2, Blender 5.3, Windows)
Final master QA: **PASS (9/9 hard checks), stderr 0 bytes**.

---

## 1. Stage 0 wipe: deleted vs preserved

**Preserved (protected allowlist)**
- `.opencode/` — all 5 skills (`blender-aaa-architecture`, `blender-character-rigging`,
  `godot4-pbr-world-builder`, `godot4-character-controller`, `game-qa-visual-verifier`)
- `.gitignore`, `opencode.json`, `export_presets.cfg`, `project.godot` (reset in place, not deleted)
- `.github/` workflows and `tools/` (MCP Blender addon tooling)

**Deleted**
- `scenes/`, `scripts/`, `assets/`, `shaders/`, `blender_scripts/`, `debug_screenshots/`
- stale exported game binaries `build/`, `exports/`
- every root `report*.md`
- `.godot/imported/`, `.godot/shader_cache/`

`materials/`, `audio/`, `ui/` did not exist at the root and were recreated fresh.
After the wipe: **0 legacy `.tscn`/`.glb`/`.gd` game files**, 5 skills intact → Stage 0 gate PASS.
`project.godot` was fully rewritten: name `DMC Gothic Open World`, main scene
`res://scenes/world/open_world_main.tscn`, clean input map (`move_forward/backward/left/right`,
`sprint`, `jump`, `dash`, `attack_melee`, `attack_ranged`, `lock_on`, `pause`),
`emulate_mouse_from_touch=false`, `emulate_touch_from_mouse=false`, `msaa_3d=2`,
`anisotropic_filtering_level=4`, `directional_shadow/size=4096`, `rendering_method.mobile="gl_compatibility"`.

---

## 2. How the MCPs and skills drove Stages 0–6

| Stage | MCP | Skill | Execution |
| --- | --- | --- | --- |
| 0 | `sequential-thinking`, `context7` | all 5 | Plan of dependencies/coordinates/failure modes; Context7 verified Godot 4.7 shader builtins, AnimationPlayer/Skeleton3D, CharacterBody3D.test_move, Blender 5 pose-bone rotation mode and NLA strips before any code was written. |
| 1 | `blender` (PolyHaven REST fallback) | `blender-aaa-architecture`, `godot4-pbr-world-builder` | Live Blender socket not listening → immediate headless/PolyHaven API fallback, no stall. |
| 2 | `blender` (headless CLI), `context7` | `blender-aaa-architecture` | 8 architectural assets + 5 props sculpted. |
| 3 | `blender` (headless CLI), `context7` | `blender-character-rigging` | Dante and the Gothic Demon rigged, weighted, animated, exported. |
| 4 | `sequential-thinking`, `context7`, `godot` | `godot4-pbr-world-builder` | 3 shaders, daylight environment, 180×180 assembled world. |
| 5 | `godot`, `context7` | `godot4-character-controller` | Player, demon AI, HUD, combat systems wired into the world. |
| 6 | `godot`, `sequential-thinking` | `game-qa-visual-verifier` | Non-headless 9-check verifier, iterated until 100% pass. |

---

## 3. Assets built from scratch

### 2K CC0 PBR textures (`assets/textures/aaa/`, 7 sets × 4 maps = 28 PNGs)
Real PolyHaven scans: `cobble_street` (cobblestone_floor_08), `plaza_flagstone` (stone_tiles_02),
`wall_stucco_limestone` (plastered_wall), `carved_stone_trim` (sandstone_blocks_05),
`slate_roof` (roof_slates_02), `dark_timber` (dark_wooden_planks), `wrought_iron` (metal_plate_02).

### Synthesized WAV SFX (`assets/audio/sfx/`, 10 files, 44.1 kHz 16-bit PCM)
`sword_slash_1/2`, `sword_slash_heavy`, `pistol_shot`, `hit_impact`, `dash_whoosh`,
`jump_whoosh`, `footstep_stone`, `demon_defeat`, `daylight_city_ambience` (loop-safe, stereo).

### Blender architecture (`assets/models/architecture_aaa/`)
| Asset | Triangles |
| --- | ---: |
| `aaa_grand_cathedral.glb` | 101,500 |
| `aaa_townhouse_gabled.glb` | 13,922 |
| `aaa_townhouse_mansard.glb` | 21,042 |
| `aaa_corner_turret_manor.glb` | 15,642 |
| `aaa_gothic_arcade_wing.glb` | 11,430 |
| `aaa_bridge_arch_gate.glb` | 8,828 |
| `aaa_plaza_fountain_hero.glb` | 3,182 |
| `aaa_prop_streetlamp.glb` | 3,264 |
| `aaa_prop_bench.glb` | 3,024 |
| `aaa_prop_tree_planter.glb` | 5,816 |
| `aaa_prop_banner.glb` | 1,360 |
| `aaa_prop_fence.glb` | 3,264 |

All triangle minimums exceeded, **0 cameras/lights inside any GLB** → Stage 2 gate PASS.
Every asset uses beveled stone, real 0.35–0.65 m recessed pointed arches with tracery and set-back
leaded glass, pitched/mansard roofs, dormers, chimneys, turrets, spires, buttresses and balconies.

### Characters
| Model | Triangles | Bones | Animations | Skins |
| --- | ---: | ---: | ---: | ---: |
| `dante_hunter.glb` | 14,026 | 32 | 13 (`Idle`, `Walk`, `Run`, `Jump`, `AirHike`, `Fall`, `Dash`, `Slash_1..3`, `Aerial_Slash`, `Pistol_Fire`, `HitReact`) | 1 |
| `gothic_demon.glb` | 5,542 | 30 | 6 (`Idle`, `Walk`, `Run`, `Attack`, `HitReact`, `Death`) | 1 |

Both passed the in-Blender pre-export assertion (`WEIGHT_BAD=0`: zero unweighted vertices,
normalized ≤4 influences, active `ARMATURE` modifier), and the Godot audit (9/9 Dante meshes and
7/7 demon meshes with `skin != null`, valid `Skeleton3D`, non-empty `ARRAY_BONES/WEIGHTS`) → Stage 3 gate PASS.

---

## 4. World, shaders and lighting

- `aaa_gothic_building.gdshader` (world-space anti-tiling, `instance uniform building_tint`,
  ground-contact weathering, full PBR), `aaa_cobble_ground.gdshader` (stochastic rotated UVs,
  26 m radial plaza mosaic with 8/17/25 m carved rings, damp specular patches),
  `aaa_fountain_water.gdshader` (TIME ripples + fresnel). All `gl_compatibility`-safe.
- 180 × 180 m walled city: fountain `(0,0,-4)`, Grand Cathedral `(0,0,-44)`, four triumphal gates
  (East/West/South at ±36 m; the North gate at `z=-24.5` because `z=-36` would intersect the
  cathedral footprint), 8 plaza townhouses, 8 outer townhouses, 4 corner turrets at every diagonal,
  4 arcade wings, 4 far turrets, 20 lamps/benches/trees, 6 banners, 8 railings.
- Flat ground: single `StaticBody3D` box top exactly at `Y = 0.0`, collision layer 1, covering the
  whole city (zero seams, zero lips).
- Daylight: PSSM 4-split 4096 shadows, warm sun 2.75, sky ambient 1.05, ACES 1.12, SSAO, glow,
  depth-only haze from 140 m, rain absent.
- Stage 4 gate: **0 BoxMesh buildings, 723,090 architectural triangles, 213 shader meshes,
  spawn raycast Y = 0.0, 0 obstacles within 4.5 m → PASS.**

---

## 5. Stage 6 master QA (non-headless, real GPU)

| # | Check | Result | Measured |
| --- | --- | --- | --- |
| 1 | Zero errors | **PASS** | stderr 0 bytes |
| 2 | Single active camera | **PASS** | 1 |
| 3 | Safe sunlit spawn | **PASS** | `(0.0, 0.0, 14.0)` (+0.05 authored), grounded, facing 0 rad North, 0 obstacles within 4 m |
| 4 | Daylight luminance | **PASS** | spawn **0.493**, mid-avenue **0.692** (≥ 0.34) |
| 5 | Zero BoxMesh buildings | **PASS** | 0 boxes, 257 AAA GLB meshes, 723,090 triangles |
| 6 | Joint deformation | **PASS** | `Thigh.L 1.002`, `Thigh.R 1.002`, `Shin.L 1.347`, `Shin.R 1.342`, slash `0.525` rad; 42 demon skinned meshes |
| 7 | 4-direction flat ground | **PASS** | N/E/S/W **24.78 / 24.78 / 24.78 / 24.09 m**, Y range 0.00–0.00, 0 stalls, no jump |
| 8 | Live combat | **PASS** | demon HP 120 → 80, style score 0 → 161.75 (rank C) |
| 9 | Screenshots | **PASS** | 6 PNGs |

### Proof screenshots (`debug_screenshots/`)
`clean_01_spawn_plaza_daylight.png`, `clean_02_architecture_closeup.png`,
`clean_03_ground_cobbles_closeup.png`, `clean_04_dante_running_stride.png`,
`clean_05_live_combat_slash.png`, `clean_06_grand_avenue_vista.png`

---

## 6. Gameplay systems delivered
- Dante controller: walk 4.2 / run 8.2 / dash 16 m/s, jump + double-jump `AirHike`, 0.45 m auto
  step-up, spring-arm camera (mask 1 only), blended AnimationPlayer locomotion with loop modes.
- Combat: 3-hit Rebellion combo + Aerial Slash, dual pistols hitscan, hitstop, camera shake,
  crimson slash arc, muzzle flash, spark bursts, damage popups, soft lock-on (Tab / middle click).
- Style meter D→C→B→A→S→SS→SSS with decay and combo variety; health bar; demon counter.
- 6 Gothic Demons in 3 zones (East/West avenues, cathedral forecourt) with
  PATROL → CHASE → ATTACK → HITSTUN → DEATH / respawn state machine.
- Pause/Restart overlay (Resume, Reset to Plaza, Quit), fade-out controls strip,
  Android-only touch controls (`DisplayServer.is_touchscreen_available()`), synthesized SFX and
  looping city ambience.

## 7. Notes
- The live Blender MCP socket was not listening, so all Blender work ran through the documented
  headless CLI fallback (never blocked).
- Fog uses depth mode so the haze only starts at 140 m; exponential fog at density 0.14 washed
  out the near plaza and was corrected during QA.
- The QA ground test temporarily disables demon collision and restores it afterwards so the
  floor check measures the floor, not wandering actors.
