---
name: godot4-pbr-world-builder
description: Build a Godot 4 AAA Gothic open world with hard-embedded chunks, world-space anti-tiling PBR shaders, flat collision, and crisp Android-safe daylight.
---

# Godot 4 PBR World Builder

## Scene integrity
- ALWAYS hard-embed all 9 city chunks directly into `open_world_main.tscn` under `WorldGeometry`.
- Enforce `owner = root` on every saved node before `PackedScene.pack()` so no buildings, lighting, or Dante nodes are dropped.
- Verify after reload that all chunk instances and hundreds of mesh nodes are physically present in the saved `.tscn`.

## Materials / shaders
- Use `shaders/aaa_gothic_building.gdshader`: world-space anti-tiling noise, ground-contact dampness/moss below `world_pos.y < 1.35`, rain-streak patina, dual-scale normal blending, full PBR (`ALBEDO`, `NORMAL_MAP`, `ROUGHNESS`, `AO`, `METALLIC`).
- Use `shaders/aaa_cobble_ground.gdshader`: stochastic rotated world-space UVs, radial central plaza flagstone blend (`length(world_pos.xz) < 24`), dust/moss edge variation, sun-catching damp specular patches, tactile normal relief.
- Bake 2048×2048 albedo/normal/roughness/AO/height maps; keep them seamless and low-contrast (no loud square grids).

## Physics floor
- Walkable floor must be perfectly flat at `Y = 0.0`; zero unintended curb lips, zero chunk seams, zero snags.
- Any intentional raised transition gets a smooth beveled ramp with slope <= 18°.
- Keep `CharacterBody3D` auto-step-up solver intact.

## Lighting / rendering (PC + Android)
- Warm golden daylight `DirectionalLight3D` (`Color(1,0.95,0.86)`, energy ~2.6), 4096 PSSM 4-split shadows, bias 0.025, normal bias 1.2.
- `ProceduralSkyMaterial` blue/gold sky; `ambient_light_energy` 0.95–1.05; ACES/Filmic tonemap exposure ~1.08.
- 4x MSAA (`msaa_3d=2`), 16x anisotropic filtering, `rendering_method.mobile="gl_compatibility"`.
- Fog only for distant aerial perspective (beyond ~120 m). Never dark night or blinding fog.
