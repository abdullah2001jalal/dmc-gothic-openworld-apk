extends SceneTree
## PART C: models + true open-world freedom + lookdev preservation.
## Non-headless: godot_console.exe --path . --script res://scripts/systems/verify_openworld_and_models.gd

const SPAWN := Vector3(0.0, 0.05, 14.0)

var fails: Array = []
var payload: Dictionary = {}
var main: Node = null
var player: CharacterBody3D = null
var enemies: Array = []
var dante_skel: Skeleton3D = null

func _init() -> void:
	var ps := ResourceLoader.load("res://scenes/world/open_world_main.tscn") as PackedScene
	if ps == null:
		_fail("MAIN_LOAD_FAILED")
		_finish()
		return
	main = ps.instantiate()
	get_root().add_child(main)
	for i in range(35):
		await process_frame
	player = main.get_node_or_null("HunterPlayer") as CharacterBody3D
	enemies = get_nodes_in_group("enemies")
	await _check_2_models()
	await _check_3_freedom()
	await _check_4_lookdev()
	await _check_5_screenshots()
	_finish()

func _fail(m: String) -> void:
	fails.append(m)

func _meshes(n: Node, arr: Array) -> void:
	if n is MeshInstance3D:
		arr.append(n)
	for c in n.get_children():
		_meshes(c, arr)

func _resolve_skel(mi: MeshInstance3D) -> Skeleton3D:
	var s := mi.get_node_or_null(mi.skeleton)
	if s == null:
		var w := mi
		while w.get_parent() != null and s == null:
			w = w.get_parent()
			s = w.get_node_or_null(mi.skeleton)
	return s as Skeleton3D

func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n as AnimationPlayer
	for c in n.get_children():
		var a := _find_anim(c)
		if a != null:
			return a
	return null

func _mesh_tris(mi: MeshInstance3D) -> int:
	var t := 0
	for s in range(mi.mesh.get_surface_count()):
		var a: Array = mi.mesh.surface_get_arrays(s)
		var idx: Array = a[Mesh.ARRAY_INDEX]
		t += idx.size() / 3 if idx.size() > 0 else (a[Mesh.ARRAY_VERTEX] as Array).size() / 3
	return t

# ------------------------------------------------------------------ CHECK 2
func _check_2_models() -> void:
	if player == null:
		_fail("PLAYER_MISSING")
		return
	var meshes: Array = []
	_meshes(player, meshes)
	var tris := 0
	var skinned := 0
	var pbr := 0
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi.skin == null:
			_fail("DANTE_PLACEHOLDER_UNSKINNED=" + mi.name)
			continue
		skinned += 1
		tris += _mesh_tris(mi)
		if dante_skel == null:
			dante_skel = _resolve_skel(mi)
		var mat := mi.get_active_material(0) as BaseMaterial3D
		if mat != null and mat.albedo_texture != null:
			pbr += 1
	if tris < 3000:
		_fail("DANTE_TRIS_LOW=" + str(tris))
	if dante_skel == null or dante_skel.get_bone_count() < 20:
		_fail("DANTE_SKELETON_WEAK")
	if pbr == 0:
		_fail("DANTE_NO_PBR_TEXTURES")
	if dante_skel != null and dante_skel.find_bone("WeaponSocket.R") < 0:
		_fail("DANTE_WEAPON_SOCKET_MISSING")
	payload["dante_model"] = {"triangles": tris, "skinned_meshes": skinned,
		"bones": dante_skel.get_bone_count() if dante_skel != null else 0, "pbr_textured": pbr}

	# Dante animation really moves bones.
	player.global_position = SPAWN
	for i in range(6):
		await process_frame
	player.call("set_virtual_move_input", Vector2(0.0, -1.0), true)
	var first := Quaternion.IDENTITY
	var max_delta := 0.0
	if dante_skel != null:
		var bi := dante_skel.find_bone("Thigh.L")
		for i in range(28):
			await process_frame
			var q := dante_skel.get_bone_pose_rotation(bi)
			if i == 0:
				first = q
			max_delta = maxf(max_delta, first.angle_to(q))
	player.call("set_virtual_move_input", Vector2.ZERO, false)
	if max_delta < 0.40:
		_fail("DANTE_FROZEN_T_POSE thigh_delta=" + str(max_delta))
	payload["dante_animation_delta"] = snappedf(max_delta, 0.001)

	# Each demon type: distinct model, skeleton, capsule, animated.
	var kinds := {}
	for e in enemies:
		var kind := str(e.get("enemy_kind"))
		if kinds.has(kind):
			continue
		kinds[kind] = true
		var dm: Array = []
		_meshes(e, dm)
		var et := 0
		var eskel: Skeleton3D = null
		for m in dm:
			var mi := m as MeshInstance3D
			if mi.skin == null:
				_fail("DEMON_UNSKINNED=" + kind)
				continue
			et += _mesh_tris(mi)
			if eskel == null:
				eskel = _resolve_skel(mi)
		var col := e.get_node_or_null("CollisionShape3D") as CollisionShape3D
		var cap_ok := col != null and col.shape is CapsuleShape3D
		var model := e.get_node_or_null("DemonModel") as Node3D
		var src := model.scene_file_path if model != null else ""
		if et < 1500:
			_fail("DEMON_TRIS_LOW=" + kind + ":" + str(et))
		if eskel == null:
			_fail("DEMON_SKELETON_MISSING=" + kind)
		if not cap_ok:
			_fail("DEMON_CAPSULE_MISSING=" + kind)
		if src == "":
			_fail("DEMON_MODEL_NOT_INSTANCED=" + kind)
		# animation proof
		var ap := _find_anim(e)
		var delta := 0.0
		if ap != null and eskel != null:
			ap.play("Attack", 0.05)
			var bone := eskel.find_bone("UpperArm.R")
			var q0 := Quaternion.IDENTITY
			for i in range(14):
				await process_frame
				var qq := eskel.get_bone_pose_rotation(bone)
				if i == 0:
					q0 = qq
				delta = maxf(delta, q0.angle_to(qq))
			ap.play("Idle", 0.1)
		if delta < 0.10:
			_fail("DEMON_FROZEN=" + kind + ":" + str(delta))
		payload["demon_" + kind] = {"triangles": et, "skeleton": eskel != null,
			"capsule": cap_ok, "source": src.get_file(), "anim_delta": snappedf(delta, 0.001)}
	if kinds.size() < 3:
		_fail("DEMON_TYPES=" + str(kinds.size()))

# ------------------------------------------------------------------ CHECK 3
func _ray_clearance() -> Dictionary:
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var origin := SPAWN + Vector3(0, 1.2, 0)
	var dirs := {"N": Vector3(0, 0, -1), "NE": Vector3(0.707, 0, -0.707), "E": Vector3(1, 0, 0),
		"SE": Vector3(0.707, 0, 0.707), "S": Vector3(0, 0, 1), "SW": Vector3(-0.707, 0, 0.707),
		"W": Vector3(-1, 0, 0), "NW": Vector3(-0.707, 0, -0.707)}
	var out := {}
	var clear := 0
	for k in dirs.keys():
		var q := PhysicsRayQueryParameters3D.create(origin, origin + dirs[k] * 100.0, 1)
		var h: Dictionary = space.intersect_ray(q)
		var d := 100.0 if h.is_empty() else (h["position"] as Vector3).distance_to(origin)
		out[k] = snappedf(d, 0.1)
		if d >= 35.0:
			clear += 1
	out["clear_dirs_35m"] = clear
	if clear < 6:
		_fail("BOXED_IN clear_dirs=%d" % clear)
	return out

func _check_3_freedom() -> void:
	payload["clearance"] = _ray_clearance()
	for e in enemies:
		e.set_physics_process(false)
		e.set("collision_layer", 0)
	var runs := {
		"north": [SPAWN, Vector2(0, -1), 160.0],
		"south": [Vector3(0, 0.05, 8), Vector2(0, 1), 150.0],
		"east": [Vector3(0, 0.05, 12), Vector2(1, 0), 150.0],
		"west": [Vector3(0, 0.05, 12), Vector2(-1, 0), 150.0],
	}
	var results := {}
	for key in runs.keys():
		var start: Vector3 = runs[key][0]
		var dir: Vector2 = runs[key][1]
		var need: float = runs[key][2]
		player.global_position = start
		player.velocity = Vector3.ZERO
		for i in range(5):
			await process_frame
		var p0 := player.global_position
		var last := p0
		var miny := 99.0
		var maxy := -99.0
		var stalls := 0
		player.call("set_virtual_move_input", dir, true)
		for i in range(600):
			await process_frame
			var p := player.global_position
			miny = minf(miny, p.y)
			maxy = maxf(maxy, p.y)
			if i > 30 and Vector2(p.x - last.x, p.z - last.z).length() < 0.004:
				stalls += 1
			last = p
			if Vector2(p.x - p0.x, p.z - p0.z).length() >= 175.0:
				break
		player.call("set_virtual_move_input", Vector2.ZERO, false)
		var traveled := Vector2(player.global_position.x - p0.x, player.global_position.z - p0.z).length()
		var radius := Vector2(player.global_position.x - SPAWN.x, player.global_position.z - SPAWN.z).length()
		if key == "north" and traveled < need:
			_fail("TRAVEL_NORTH_LOW=" + str(traveled))
		if key != "north" and radius < need:
			_fail("TRAVEL_RADIUS_LOW_" + key + "=" + str(radius))
		if stalls > 6:
			_fail("TRAVEL_SNAG_" + key + "=" + str(stalls))
		if miny < -1.0 or maxy > 0.45:
			_fail("TRAVEL_Y_" + key + "=" + str(miny) + ".." + str(maxy))
		results[key] = {"traveled": snappedf(traveled, 0.01), "radius_from_spawn": snappedf(radius, 0.01),
			"min_y": snappedf(miny, 0.02), "max_y": snappedf(maxy, 0.02), "stall_frames": stalls}
	for e in enemies:
		if is_instance_valid(e):
			e.set_physics_process(true)
			e.set("collision_layer", 4)
	payload["traversal"] = results

# ------------------------------------------------------------------ CHECK 4
func _move_view(pos: Vector3, length: float, pitch_deg: float, yaw_deg: float) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	var arm := player.get_node_or_null("CameraPivot/SpringArm3D") as SpringArm3D
	if arm != null:
		arm.spring_length = length
		arm.rotation_degrees.x = pitch_deg
	var pivot := player.get_node_or_null("CameraPivot") as Node3D
	if pivot != null:
		pivot.rotation_degrees.y = yaw_deg

func _capture(name: String) -> Image:
	for i in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := get_root().get_viewport().get_texture().get_image()
	var dir := ProjectSettings.globalize_path("res://debug_screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	if img != null:
		img.save_png(dir + "/" + name + ".png")
	return img

func _stats(img: Image) -> Dictionary:
	if img == null:
		return {"mean": 0.0, "clipped": 1.0, "sat": 0.0}
	var w := img.get_width()
	var h := img.get_height()
	var step := maxi(1, int(w / 220.0))
	var lumas: Array = []
	var sat := 0.0
	var clipped := 0
	for y in range(0, h, step):
		for x in range(0, w, step):
			var c := img.get_pixel(x, y)
			var l := 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			lumas.append(l)
			var mx := maxf(c.r, maxf(c.g, c.b))
			var mn := minf(c.r, minf(c.g, c.b))
			sat += 0.0 if mx <= 0.0001 else (mx - mn) / mx
			if l > 0.92:
				clipped += 1
	var n := lumas.size()
	var mean := 0.0
	for l in lumas:
		mean += float(l)
	mean /= maxf(1.0, float(n))
	return {"mean": snappedf(mean, 0.001), "clipped": snappedf(float(clipped) / maxf(1.0, float(n)), 0.001),
		"sat": snappedf(sat / maxf(1.0, float(n)), 0.001)}

func _check_4_lookdev() -> void:
	_move_view(SPAWN, 5.6, -8.0, 0.0)
	var st := _stats(await _capture("v2_03_open_spawn_vista"))
	if float(st["mean"]) < 0.22 or float(st["mean"]) > 0.45:
		_fail("LUMINANCE_OUT=" + str(st["mean"]))
	if float(st["clipped"]) >= 0.04:
		_fail("OVEREXPOSED=" + str(st["clipped"]))
	if float(st["sat"]) < 0.17:
		_fail("SATURATION_LOW=" + str(st["sat"]))
	var dust := main.get_node_or_null("WorldDustSystem")
	var dust_ok := dust != null
	if dust_ok:
		for layer_name in ["SunlitDustMotes", "GroundDustWisps"]:
			var layer := dust.get_node_or_null(layer_name) as CPUParticles3D
			if layer == null or not layer.visible or not layer.emitting:
				dust_ok = false
	if not dust_ok:
		_fail("DUST_INACTIVE")
	payload["lookdev"] = {"spawn": st, "dust_active": dust_ok}

# ------------------------------------------------------------------ CHECK 5
func _check_5_screenshots() -> void:
	var shots: Array = []
	# 01 - Dante front close-up
	_move_view(SPAWN, 2.4, -3.0, 180.0)
	await _capture("v2_01_dante_real_model")
	shots.append("v2_01_dante_real_model")
	# 02 - three demon types side by side
	var wanted := ["empusa", "hell_caina", "proto_angelo"]
	var slots := [Vector3(-4.5, 0.05, -2.0), Vector3(0.0, 0.05, -3.0), Vector3(4.5, 0.05, -2.0)]
	var moved := 0
	for k in wanted:
		for e in enemies:
			if str(e.get("enemy_kind")) == k and is_instance_valid(e):
				e.set_physics_process(false)
				(e as Node3D).global_position = slots[moved]
				moved += 1
				break
	_move_view(Vector3(0, 0.05, 4.0), 3.4, -3.0, 0.0)
	await _capture("v2_02_demon_enemies_closeup")
	shots.append("v2_02_demon_enemies_closeup")
	# 04 - running the boulevard
	_move_view(Vector3(0, 0.05, -30.0), 4.6, -6.0, 0.0)
	player.call("set_virtual_move_input", Vector2(0.0, -1.0), true)
	for i in range(16):
		await process_frame
	await _capture("v2_04_grand_boulevard_run")
	player.call("set_virtual_move_input", Vector2.ZERO, false)
	shots.append("v2_04_grand_boulevard_run")
	# 05 - outskirts battle
	var target = enemies[10] if enemies.size() > 10 else (enemies[0] if not enemies.is_empty() else null)
	if target != null:
		var tp: Vector3 = (target as Node3D).global_position
		_move_view(tp + Vector3(0, 0.05, 4.0), 5.0, -6.0, 0.0)
		player.call("face_toward", tp)
		player.call("attack")
		for i in range(5):
			await process_frame
		await _capture("v2_05_open_outskirts_battle")
		shots.append("v2_05_open_outskirts_battle")
	# 06 - aerial overview
	var arm := player.get_node_or_null("CameraPivot/SpringArm3D") as SpringArm3D
	if arm != null:
		arm.collision_mask = 0
	_move_view(Vector3(0, 0.05, 0), 250.0, -58.0, 0.0)
	await _capture("v2_06_aerial_openworld_overview")
	shots.append("v2_06_aerial_openworld_overview")
	if arm != null:
		arm.collision_mask = 1
	payload["screenshots"] = shots

# ------------------------------------------------------------------ finish
func _finish() -> void:
	Engine.time_scale = 1.0
	payload["status"] = "PASS" if fails.is_empty() else "FAIL"
	payload["failures"] = fails
	print("=== OPENWORLD_QA_START ===")
	print(JSON.stringify(payload, "  "))
	print("=== OPENWORLD_QA_END ===")
	if main != null:
		get_root().remove_child(main)
		main.free()
	await process_frame
	await process_frame
	quit(0 if fails.is_empty() else 1)
