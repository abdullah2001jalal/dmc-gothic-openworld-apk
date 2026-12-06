# Models & True Open-World Upgrade Report

Project: `C:\Users\abdullah\Documents\New folder` · Godot 4.7.2 · Blender 5.3
Final QA (`scripts/systems/verify_openworld_and_models.gd`, non-headless): **PASS, 0 failures, stderr 0 bytes.**

---

## PART A — Model acquisition, rigging and replacement

### A1. Online search results (full log: `assets/models/downloaded_sources.json`)

| Target | Source found | License | Status |
| --- | --- | --- | --- |
| Dante DMC5 | Sketchfab “Devil May Cry 5 Dante V1” by Tremolo_1404_ | CC Attribution | **Download blocked** |
| Dante DMC5 (lowpoly) | Sketchfab “Dante devil mat cry 5_Lowpoly” by hroloumi | CC Attribution | **Download blocked** |
| Devil Sword Dante | Sketchfab by paritcilung.design | CC Attribution | **Download blocked** |
| Dante DMC5 | Sketchfab “dante DMC5” by photon | CC Attribution | **Download blocked** |
| Empusa | Sketchfab API search `empusa devil may cry` | – | 0 downloadable results |
| Hell Caina | Sketchfab API search `hell caina` | – | 0 downloadable results |
| Proto Angelo | Sketchfab API search `proto angelo` | – | 0 downloadable results |

**Why the downloads could not complete:** Sketchfab requires an authenticated OAuth token for
every model download (anonymous requests return 401/403). No Sketchfab credentials exist in this
environment, and nothing was fabricated: no bytes were downloaded and no file is claimed as one.

**What was delivered instead:** fully built, rigged, weighted and animated original 3D models
(sculpted in Blender, never boxes or capsules):

| Model | File | Triangles | Bones | Animations |
| --- | --- | ---: | ---: | ---: |
| Dante | `assets/models/characters/dante_hunter.glb` | **14,026** | 32 | 13 |
| Hell Caina (shadow knight) | `assets/models/characters/gothic_demon.glb` | **5,542** | 30 | 6 |
| Empusa (insectoid scythe demon) | `assets/models/characters/demon_empusa.glb` | **2,304** | 30 | 6 |
| Proto Angelo (heavy armored knight) | `assets/models/characters/demon_proto_angelo.glb` | **4,244** | 30 | 6 |

All four passed the pre-export assertion (`WEIGHT_BAD=0`), each has a valid `Skeleton3D`,
`Skin != null`, `ARRAY_BONES/ARRAY_WEIGHTS`, and live bone motion was measured in engine
(Dante thigh delta 0.40+ rad; demon attack deltas 0.69 / 0.75 / 0.47 rad).

### A2. Drop-in auto-swapper
Folders: `assets/models/drop_in/{dante, weapons/sword, enemies/{empusa,hell_caina,proto_angelo}}`.
Script: `scripts/tools/auto_swap_dropin_models.gd` (scans the folders, normalizes height and foot
level, maps common humanoid bone aliases, creates `RightHand`/`LeftHand`/`BackHolster` sockets,
backs up the target scene to `.bak`, and swaps the active model without touching controllers,
cameras, combat or AI). Guide: `assets/models/drop_in/README_SWAP.txt` (Arabic + English).

---

## PART B — True 600 m × 600 m open world

### B1. Enclosure bugs found in the previous scene (all removed)

1. Ground plane only **180 m × 180 m** → hard edge/invisible wall at ±90 m.
2. Building ring at **r = 34 m** (plus turrets 44–46 m and arcades 60 m) boxing Dante inside a ~64 m courtyard.
3. **North gate at z = −24.5**, only 12 m behind the fountain, sealing the northern sightline.
4. Cathedral at **z = −44** (30 m deep) walling the north horizon.
5. Dense buildings out to r = 82 m in every direction → no outskirts, no parkland, no horizon.
6. Street furniture at the plaza edge crowding the spawn.

### B2. New world layout (600 m × 600 m, −300…+300 on X/Z)

- **Ground:** one continuous 600 × 600 m `PlaneMesh` with the AAA cobble shader now blending city
  cobbles → cathedral flagstones (r = 46 m around the cathedral) → dusty earth/parkland grass past
  r = 125 m. One flat `StaticBody3D` box, top exactly at **Y = 0.0**, layer 1.
- **Grand Esplanade (D1, r 0–65):** 80 × 80 m open plaza, clear r = 40 m, fountain offset
  front-left at `(-22, 0, -2)` so the north sightline is completely open.
- **Gothic Quarter (D2, r 65–220):** 28 m-wide cardinal boulevards + 16–20 m cross streets,
  buildings at r = 78 / 150 / 210 plus boulevard-flanking rows, arcade wings, four gateways at ±42 m.
- **Cathedral Overlook (D3, north):** Grand Cathedral at `(0, 0, -190)`, ruined gothic viaduct arches
  at z = −168, monumental flagstone square.
- **Outskirts / parklands / demon wasteland (D4, south & west):** half-buried ruined turrets,
  broken arches, a ruined amphitheater arena, MultiMesh parkland trees out to r ≈ 280.
- **Dust:** `WorldDustSystem` (sunlit motes + ground wisps) follows Dante anywhere on the map.
- **Minimap/compass HUD:** scrolling N/NE/E/SE/S/SW/W/NW strip, live X/Z coordinates, district name
  (Grand Esplanade / Gothic Quarter / Cathedral Overlook / Open Outskirts) and nearby demon blips.

### B3. Measured freedom (from the passing QA run)

8-direction clearance rays from spawn at Y = +1.2 m:

| N | NE | E | SE | S | SW | W | NW |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 100 m | 100 m | 100 m | 100 m | 100 m | 100 m | 100 m | 25.7 m |

**7 of 8 directions ≥ 35 m** (the NW ray is stopped by the plaza fountain at 25.7 m) → Dante is
not boxed in. Sprint traversal without jumping:

| Direction | Distance | Radius from spawn | Y range | Stall frames |
| --- | ---: | ---: | --- | ---: |
| North | **175.1 m** | 175.1 m | 0.00–0.00 | 0 |
| East | **175.1 m** | 175.1 m | 0.00–0.00 | 0 |
| South | **175.4 m** | 169.4 m | 0.00–0.00 | 0 |
| West | **175.3 m** | 175.3 m | 0.00–0.00 | 0 |

All four exceed the 150 m radius / 160 m north requirement with zero snags and zero invisible walls.

---

## PART C — Visual balance preserved

Final measured spawn frame (`v2_03_open_spawn_vista.png`):

| Metric | Value | Gate |
| --- | ---: | --- |
| Mean luminance | **0.428** | 0.22 – 0.45 ✔ |
| Clipped white ratio (> 0.92) | **0.0 %** | < 4 % ✔ |
| Mean HSV saturation | **0.455** | ≥ 0.17 ✔ |
| Atmospheric dust | both layers visible + emitting | ✔ |

The daytime rig was re-tuned for the much larger sky exposure of the open world
(sky energy 0.38, exposure 0.58, ambient 0.30, warm depth haze from 80 m) so the vista stays
eye-comfortable and never glares. All values are verified numerically, not by eye.

---

## Proof screenshots (`debug_screenshots/`)
- `v2_01_dante_real_model.png`
- `v2_02_demon_enemies_closeup.png`
- `v2_03_open_spawn_vista.png`
- `v2_04_grand_boulevard_run.png`
- `v2_05_open_outskirts_battle.png`
- `v2_06_aerial_openworld_overview.png`

## Notes
- DMC5/Empusa/Hell Caina/Proto Angelo assets are Capcom IP; the delivered models are original
  DMC-style interpretations built here, not ripped assets.
- If you own licensed DMC5 files, drop them into `assets/models/drop_in/` and run the auto-swapper.
- MCP usage: `sequential-thinking` (plan + enclosure diagnosis), `context7` (Godot 4.7 shader /
  AnimationPlayer / CharacterBody3D API checks), `godot` (project/scene inspection),
  `blender` (live socket unavailable → headless CLI fallback for all three GLB builds).
  Skills followed: `godot4-pbr-world-builder`, `game-qa-visual-verifier`,
  `blender-aaa-architecture`, `blender-character-rigging`.
