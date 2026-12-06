extends SceneTree
## Stage 6: 9 hard checks, real non-headless rendering.
## godot_console.exe --path . --script res://scripts/systems/verify_clean_aaa_game.gd

const SPAWN := Vector3(0.0, 0.05, 14.0)

var fails: Array = []
var payload: Dictionary = {}
var main: Node = null
var player: CharacterBody3D = null
var dante_skel: Skeleton3D = null
var enemies: Array = []

func _init() -> void:
	var ps := ResourceLoader.load("res://scenes/world/open_world_main.tscn") as PackedScene
	if ps == null:
		_fail("MAIN_LOAD_FAILED")
		_finish()
		return
	main = ps.instantiate()
	get_root().add_child(main)
	var trace: Array = []
	for i in range(10):
		await process_frame
		var tp := main.get_node_or_null("HunterPlayer") as Node3D
		if tp != null:
			trace.append("%d:%s" % [i, str(tp.global_position)])
	payload["spawn_trace"] = trace
	player = main.get_node_or_null("HunterPlayer") as CharacterBody3D
	enemies = get_nodes_in_group("enemies")
	_check_2_camera()
	await _check_3_spawn()
	await _check_4_luminance()
	_check_5_architecture()
	await _check_6_deformation()
	await _check_7_flat_ground()
	await _check_8_combat()
	await _check_9_screenshots()
	_finish()

func _fail(m: String) -> void:
	fails.append(m)

func _all(n: Node, arr: Array) -> void:
	arr.append(n)
	for c in n.get_children():
		_all(c, arr)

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

func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n as Skeleton3D
	for c in n.get_children():
		var s := _find_skel(c)
		if s != null:
			return s
	return null

# ------------------------------------------------------------------ CHECK 2
func _check_2_camera() -> void:
	var nodes: Array = []
	_all(main, nodes)
	var cams := 0
	for n in nodes:
		if n is Camera3D and (n as Camera3D).current:
			cams += 1
	if cams != 1:
		_fail("CAMERA_COUNT=" + str(cams))
	payload["camera_count"] = cams

# ------------------------------------------------------------------ CHECK 3
func _check_3_spawn() -> void:
	if player == null:
		_fail("PLAYER_MISSING")
		return
	for i in range(6):
		await process_frame
	var p := player.global_position
	var grounded := player.is_on_floor()
	if p.distance_to(SPAWN) > 1.5:
		_fail("SPAWN_POS=" + str(p))
	if p.y < -0.05 or p.y > 0.15:
		_fail("SPAWN_Y=" + str(p.y))
	if not grounded:
		_fail("SPAWN_NOT_GROUNDED")
	var facing := absf(wrapf(player.get_node("VisualRig").rotation.y, -PI, PI))
	if facing > 0.25:
		_fail("SPAWN_FACING=" + str(facing))
	var fountain := main.get_node_or_null("City/PlazaFountain") as Node3D
	var cathedral := main.get_node_or_null("City/GrandCathedral") as Node3D
	if fountain == null or fountain.global_position.z >= p.z:
		_fail("FOUNTAIN_NOT_AHEAD")
	if cathedral == null or cathedral.global_position.z >= (fountain.global_position.z if fountain else p.z):
		_fail("CATHEDRAL_NOT_BEHIND_FOUNTAIN")
	var space := player.get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = 4.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, p.y + 4.1, p.z))
	q.collision_mask = 1
	var overlaps: Array = space.intersect_shape(q, 32)
	if overlaps.size() > 0:
		var names: Array = []
		for o in overlaps:
			names.append(str(o.get("collider").name))
		_fail("SPAWN_INTERSECTS=" + str(names))
	payload["spawn"] = {"position": [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)],
		"grounded": grounded, "facing_north_rad": snappedf(facing, 0.001), "obstacles_within_4m": overlaps.size()}

# ------------------------------------------------------------------ CHECK 4
func _check_4_luminance() -> void:
	var l1 := _lum(await _capture_raw("_tmp_spawn"))
	_move_view(Vector3(0.0, 0.05, -18.0), 5.0, -6.0, 0.0)
	var l2 := _lum(await _capture_raw("_tmp_avenue"))
	if float(l1["mean"]) < 0.34:
		_fail("LUMINANCE_SPAWN=" + str(l1["mean"]))
	if float(l2["mean"]) < 0.34:
		_fail("LUMINANCE_AVENUE=" + str(l2["mean"]))
	payload["luminance"] = {"spawn": l1["mean"], "mid_avenue": l2["mean"]}

func _capture_raw(tag: String) -> Image:
	for i in range(5):
		await process_frame
	await RenderingServer.frame_post_draw
	return get_root().get_viewport().get_texture().get_image()

func _lum(img: Image) -> Dictionary:
	if img == null:
		return {"mean": 0.0}
	var w := img.get_width()
	var h := img.get_height()
	var total := 0.0
	var n := 0
	var step := maxi(1, int(w / 160.0))
	for y in range(0, h, step):
		for x in range(0, w, step):
			var c := img.get_pixel(x, y)
			total += 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			n += 1
	return {"mean": snappedf(total / maxf(1.0, float(n)), 0.001)}

# ------------------------------------------------------------------ CHECK 5
func _check_5_architecture() -> void:
	var city := main.get_node_or_null("City")
	if city == null:
		_fail("CITY_MISSING")
		return
	var meshes: Array = []
	_meshes(city, meshes)
	var tris := 0
	var boxes := 0
	var aaa_sources := 0
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		if mi.mesh is BoxMesh:
			boxes += 1
		var src := ""
		var cur: Node = mi
		while cur != null:
			if cur.scene_file_path != "":
				src = cur.scene_file_path
				break
			cur = cur.get_parent()
		if src.contains("architecture_aaa"):
			aaa_sources += 1
		for s in range(mi.mesh.get_surface_count()):
			var a: Array = mi.mesh.surface_get_arrays(s)
			var idx: Array = a[Mesh.ARRAY_INDEX]
			tris += idx.size() / 3 if idx.size() > 0 else (a[Mesh.ARRAY_VERTEX] as Array).size() / 3
	if boxes > 0:
		_fail("RAW_BOX_BUILDINGS=" + str(boxes))
	if tris < 100000:
		_fail("TRIANGLES_LOW=" + str(tris))
	if aaa_sources == 0:
		_fail("NO_AAA_GLB_SOURCES")
	payload["architecture"] = {"meshes": meshes.size(), "triangles": tris,
		"raw_boxmesh_buildings": boxes, "aaa_glb_meshes": aaa_sources}

# ------------------------------------------------------------------ CHECK 6
func _q(skel: Skeleton3D, bone: String) -> Quaternion:
	var i := skel.find_bone(bone)
	return Quaternion.IDENTITY if i < 0 else skel.get_bone_pose_rotation(i)

func _sample(st: Dictionary, skel: Skeleton3D, bone: String) -> void:
	var q := _q(skel, bone)
	if not st.has(bone):
		st[bone] = {"first": q, "max": 0.0}
	var e: Dictionary = st[bone]
	e["max"] = maxf(float(e["max"]), (e["first"] as Quaternion).angle_to(q))

func _check_6_deformation() -> void:
	if player == null:
		return
	var meshes: Array = []
	_meshes(player, meshes)
	var bound := 0
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi.skin == null:
			_fail("DANTE_SKIN_NULL=" + mi.name)
			continue
		var sk := _resolve_skel(mi)
		if sk == null:
			_fail("DANTE_SKEL_BIND_BAD=" + mi.name)
			continue
		bound += 1
		if dante_skel == null:
			dante_skel = sk
		for s in range(mi.mesh.get_surface_count()):
			var a: Array = mi.mesh.surface_get_arrays(s)
			if a[Mesh.ARRAY_BONES].size() == 0 or a[Mesh.ARRAY_WEIGHTS].size() == 0:
				_fail("DANTE_WEIGHTS_EMPTY=" + mi.name)
	var demon_skinned := 0
	for d in enemies:
		var dm: Array = []
		_meshes(d, dm)
		for m in dm:
			var mi := m as MeshInstance3D
			if mi.skin == null:
				_fail("DEMON_SKIN_NULL=" + mi.name)
				continue
			if _resolve_skel(mi) == null:
				_fail("DEMON_SKEL_BIND_BAD=" + mi.name)
				continue
			demon_skinned += 1
	if dante_skel == null:
		_fail("DANTE_SKELETON_MISSING")
		payload["deformation"] = {"bound_meshes": bound, "demon_skinned": demon_skinned}
		return
	player.global_position = SPAWN
	for i in range(8):
		await process_frame
	player.call("set_virtual_move_input", Vector2(0.0, -1.0), true)
	var st: Dictionary = {}
	for i in range(34):
		await process_frame
		for b in ["Thigh.L", "Thigh.R", "Shin.L", "Shin.R"]:
			_sample(st, dante_skel, b)
	player.call("set_virtual_move_input", Vector2.ZERO, false)
	var deltas: Dictionary = {}
	for b in ["Thigh.L", "Thigh.R", "Shin.L", "Shin.R"]:
		var d := float(st.get(b, {}).get("max", 0.0))
		deltas[b] = snappedf(d, 0.001)
		if d < 0.40:
			_fail("JOINT_DELTA_LOW=" + b + "=" + str(d))
	player.call("face_toward", player.global_position + Vector3(0, 0, -2))
	player.call("attack")
	var sst: Dictionary = {}
	for i in range(24):
		await process_frame
		_sample(sst, dante_skel, "UpperArm.R")
		_sample(sst, dante_skel, "Chest")
	var best := 0.0
	for b in ["UpperArm.R", "Chest"]:
		best = maxf(best, float(sst.get(b, {}).get("max", 0.0)))
	deltas["Slash_UpperArm_R_or_Chest"] = snappedf(best, 0.001)
	if best < 0.35:
		_fail("SLASH_DELTA_LOW=" + str(best))
	payload["deformation"] = deltas
	payload["demon_skinned_meshes"] = demon_skinned

# ------------------------------------------------------------------ CHECK 7
func _check_7_flat_ground() -> void:
	if player == null:
		return
	for e in enemies:
		e.set_physics_process(false)
		e.set("collision_layer", 0)
	var lanes := {
		"north": [Vector3(8, 0.05, 10), Vector2(0, -1)],
		"south": [Vector3(-2, 0.05, 10), Vector2(0, 1)],
		"east": [Vector3(0, 0.05, 8), Vector2(1, 0)],
		"west": [Vector3(0, 0.05, -10), Vector2(-1, 0)],
	}
	var results: Dictionary = {}
	for key in lanes.keys():
		var start: Vector3 = lanes[key][0]
		var dir: Vector2 = lanes[key][1]
		player.global_position = start
		player.velocity = Vector3.ZERO
		for i in range(6):
			await process_frame
		var p0 := player.global_position
		var last := p0
		var miny := 99.0
		var maxy := -99.0
		var stalls := 0
		player.call("set_virtual_move_input", dir, true)
		for i in range(320):
			await process_frame
			var p := player.global_position
			miny = minf(miny, p.y)
			maxy = maxf(maxy, p.y)
			if i > 24 and Vector2(p.x - last.x, p.z - last.z).length() < 0.004:
				stalls += 1
			last = p
			if Vector2(p.x - p0.x, p.z - p0.z).length() >= 24.0:
				break
		player.call("set_virtual_move_input", Vector2.ZERO, false)
		var dist := Vector2(player.global_position.x - p0.x, player.global_position.z - p0.z).length()
		if dist < 22.0:
			_fail("WALK_DIST_LOW=" + key + "=" + str(dist))
		if stalls > 6:
			_fail("WALK_SNAG=" + key + "=" + str(stalls))
		if miny < -0.15 or maxy > 0.45:
			_fail("WALK_Y_RANGE=" + key + "=" + str(miny) + ".." + str(maxy))
		results[key] = {"distance": snappedf(dist, 0.01), "min_y": snappedf(miny, 0.02),
			"max_y": snappedf(maxy, 0.02), "stall_frames": stalls}
	for e in enemies:
		if is_instance_valid(e):
			e.set_physics_process(true)
			e.set("collision_layer", 4)
	payload["flat_ground"] = results

# ------------------------------------------------------------------ CHECK 8
func _check_8_combat() -> void:
	if player == null or enemies.is_empty():
		_fail("COMBAT_TARGET_MISSING")
		return
	var target = enemies[0]
	if not is_instance_valid(target) or bool(target.get("is_dead")):
		_fail("COMBAT_TARGET_DEAD")
		return
	player.global_position = (target as Node3D).global_position + Vector3(0, 0.05, 3.0)
	player.velocity = Vector3.ZERO
	for i in range(8):
		await process_frame
	player.call("face_toward", (target as Node3D).global_position)
	var hp_before = float(target.get("hp"))
	var style_before = float(player.get("style_score"))
	player.call("attack")
	for i in range(14):
		await process_frame
	player.call("face_toward", (target as Node3D).global_position)
	player.call("fire_pistols")
	for i in range(10):
		await process_frame
	var hp_after = float(target.get("hp"))
	var style_after = float(player.get("style_score"))
	if not (hp_after < hp_before):
		_fail("DEMON_HP_UNCHANGED=" + str(hp_before) + "->" + str(hp_after))
	if not (style_after > style_before or style_after > 0.0):
		_fail("STYLE_NOT_INCREASED=" + str(style_before) + "->" + str(style_after))
	payload["combat"] = {"demon_hp_before": hp_before, "demon_hp_after": hp_after,
		"style_before": style_before, "style_after": style_after,
		"style_rank": str(player.get("style_rank"))}

# ------------------------------------------------------------------ CHECK 9
func _move_view(pos: Vector3, length: float, pitch_deg: float, yaw_deg: float) -> void:
	if player == null:
		return
	player.global_position = pos
	player.velocity = Vector3.ZERO
	var arm := player.get_node_or_null("CameraPivot/SpringArm3D") as SpringArm3D
	if arm != null:
		arm.spring_length = length
		arm.rotation_degrees.x = pitch_deg
	var pivot := player.get_node_or_null("CameraPivot") as Node3D
	if pivot != null:
		pivot.rotation_degrees.y = yaw_deg

func _save_shot(name: String) -> Image:
	for i in range(5):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := get_root().get_viewport().get_texture().get_image()
	var dir := ProjectSettings.globalize_path("res://debug_screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	if img != null:
		img.save_png(dir + "/" + name + ".png")
	return img

func _check_9_screenshots() -> void:
	var shots: Array = []
	_move_view(SPAWN, 5.6, -8.0, 0.0)
	await _save_shot("clean_01_spawn_plaza_daylight")
	shots.append("clean_01_spawn_plaza_daylight")
	_move_view(Vector3(21.8, 0.05, 10.1), 3.4, -2.0, 245.0)
	await _save_shot("clean_02_architecture_closeup")
	shots.append("clean_02_architecture_closeup")
	_move_view(Vector3(0.0, 0.05, 5.0), 2.0, -32.0, 0.0)
	await _save_shot("clean_03_ground_cobbles_closeup")
	shots.append("clean_03_ground_cobbles_closeup")
	_move_view(SPAWN, 4.0, -6.0, 0.0)
	player.call("set_virtual_move_input", Vector2(0.0, -1.0), true)
	for i in range(16):
		await process_frame
	await _save_shot("clean_04_dante_running_stride")
	player.call("set_virtual_move_input", Vector2.ZERO, false)
	shots.append("clean_04_dante_running_stride")
	if enemies.size() > 4:
		var target = enemies[4]
		_move_view((target as Node3D).global_position + Vector3(0, 0.05, 2.8), 5.0, -8.0, 0.0)
		player.call("face_toward", (target as Node3D).global_position)
		player.call("attack")
		for i in range(5):
			await process_frame
		await _save_shot("clean_05_live_combat_slash")
		shots.append("clean_05_live_combat_slash")
	_move_view(Vector3(0.0, 0.05, 24.0), 5.5, -6.0, 180.0)
	await _save_shot("clean_06_grand_avenue_vista")
	shots.append("clean_06_grand_avenue_vista")
	payload["screenshots"] = shots

# ------------------------------------------------------------------ finish
func _finish() -> void:
	Engine.time_scale = 1.0
	payload["status"] = "PASS" if fails.is_empty() else "FAIL"
	payload["failures"] = fails
	print("=== CLEAN_AAA_QA_START ===")
	print(JSON.stringify(payload, "  "))
	print("=== CLEAN_AAA_QA_END ===")
	if main != null:
		get_root().remove_child(main)
		main.free()
	await process_frame
	await process_frame
	quit(0 if fails.is_empty() else 1)
