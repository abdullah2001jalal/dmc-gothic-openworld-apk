---
name: game-qa-visual-verifier
description: Prove the Godot game works with real non-headless rendering, screenshots, camera-count checks, skeletal deformation, flat-ground traversal, and daylight luminance.
---

# Game QA Visual Verifier

## Never trust headless-only checks
Headless skips GPU rendering, projection, shader compilation, viewport framing, and real input loops. Always run:
`godot_console.exe --path . --script res://scripts/systems/<verify_script>.gd` WITHOUT `--headless`.

## Mandatory hard checks
1. Zero shader/GDScript stderr errors; exit code 0.
2. Exactly one active `Camera3D`, at `HunterPlayer/CameraPivot/SpringArm3D/Camera3D`.
3. Zero raw `BoxMesh` buildings: `raw_boxmesh_building_count == 0`; architectures reference the new AAA GLBs with substantial triangle counts.
4. Real skeletal deformation: `Thigh.L`/`Thigh.R` bone rotation delta >= 0.35 rad during simulated walk/run; every Dante mesh has `skin != null` and a valid `Skeleton3D` path.
5. Flat ground proof: 4-direction forward run >= 20 m each with ZERO jumps and ZERO snags; player Y stays near 0; dense downward raycast grid hits flat floor >= 90%.
6. Bright daylight: `mean_luminance >= 0.30` from a real rendered screenshot.
7. Save at least 4 real high-resolution PNG proof screenshots to `debug_screenshots/` (wide, building close-up, ground close-up, avenue vista).

## Final step
Launch the live Godot GUI window with `Start-Process` (no `--headless`) so a human can immediately inspect the world. Report exact screenshot paths, measured numbers, and stderr status.
