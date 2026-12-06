---
name: godot4-character-controller
description: Verify Dante skinned meshes, looped locomotion animations, zero-drift third-person camera, and bulletproof CharacterBody3D step-up in Godot 4.
---

# Godot 4 Character Controller

## Skinned mesh verification
- Every `MeshInstance3D` under `DanteModel` must have `skin != null`.
- `skeleton` must resolve to the actual `Skeleton3D` node (`get_node_or_null(mesh.skeleton) is Skeleton3D`).
- Mesh surfaces must contain `Mesh.ARRAY_BONES` and `Mesh.ARRAY_WEIGHTS`.
- Set `extra_cull_margin = 6.0` and `ignore_occlusion_culling = true` on every Dante mesh.

## Animation playback
- At runtime set `loop_mode = Animation.LOOP_LINEAR` on `Idle`, `Walk`, `Run`, `Fall`.
- Drive locomotion directly from horizontal velocity (`Vector2(velocity.x, velocity.z).length()`) with clean crossfades; never leave Dante stuck in `Idle` while moving.
- Trigger `Jump`, `AirHike`, `Dash`, `Slash_1..3`, `Aerial_Slash`, `Stinger`, `Pistol_Fire`, and `Hurt` from actions/virtual input; verify real bone rotation changes (>= 0.35 rad thigh delta).

## Movement
- `floor_max_angle = 50°`, `floor_snap_length = 0.45`, `floor_stop_on_slope = true`, `floor_constant_speed = true`, `safe_margin = 0.008`.
- Implement `_try_step_up()` with `MAX_STEP_HEIGHT = 0.45`: only on wall contact, lift, advance, cast down, accept only walkable surfaces; no stepping onto tall ledges.
- Zero autonomous camera motion: mouse-look only while `MOUSE_MODE_CAPTURED` and ignoring relative vectors > 250 px; touch-look only from genuine right-side screen drags.
- `SpringArm3D.collision_mask = 1`, player on layer 2; `emulate_mouse_from_touch=false`, `emulate_touch_from_mouse=false`.
