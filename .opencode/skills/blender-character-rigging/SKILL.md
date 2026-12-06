---
name: blender-character-rigging
description: Build and verify a complete humanoid Blender character rig with normalized weights, socket bones, and expressive athletic NLA animations for Godot GLB export.
---

# Blender Character Rigging (DanteRig)

## Skeleton hierarchy (exact names)
`Root` -> `Pelvis` -> `Spine` -> `Spine1` -> `Chest` -> `Neck` -> `Head`;
`Shoulder.L/R` -> `UpperArm.L/R` -> `Forearm.L/R` -> `Hand.L/R`;
`Thigh.L/R` -> `Shin.L/R` -> `Foot.L/R` -> `Toe.L/R`;
`CoatTail.L/R/Back`; `WeaponSocket.R` (child of `Hand.R`); `PistolSocket.R/L` (children of hands).

## Deformation checklist (every mesh, no exceptions)
- Active `ARMATURE` modifier pointing to `DanteRig` with `use_vertex_groups=True`.
- Non-zero vertex groups whose names EXACTLY match bone names; no unskinned vertices.
- Run `vertex_group_limit_total(limit=4)` then `vertex_group_normalize_all()`.
- Character height 1.78–1.88 m; feet bottom at Y/Z = 0.0; outward normals; uniform scale (1,1,1).
- Weapons parented/skinned to their socket bones so they follow hands during attacks.

## Animation specs (NLA tracks, 30 FPS)
- `Idle`: breathing, subtle stance shift, coat inertia.
- `Walk`: thigh swing ±35°, knee bend 45°, opposite arm swing, hip bob.
- `Run`: thigh swing ±55°, knee bend 75°, forward lean, dynamic coat sway.
- `Jump`, `Fall`, `Dash`, `Slash_1`, `Slash_2`, `Slash_3`, `Aerial_Slash`, `Stinger`, `Pistol_Fire`, `Hurt` — all with anticipation, follow-through, and Bezier easing.

## GLB export flags
`export_skins=True`, `export_animations=True`, `export_nla_strips=True`, `export_def_bones=False`, `export_cameras=False`, `export_lights=False`, `export_yup=True`, `export_format='GLB'`.
