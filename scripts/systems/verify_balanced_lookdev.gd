extends SceneTree
## Lookdev verification: Goldilocks luminance, anti-glare, contrast, saturation,
## atmospheric dust, 4 screenshots and gameplay regression. Non-headless only.

var fails: Array = []
var payload: Dictionary = {}
var main: Node = null
var player: CharacterBody3D = null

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
	await _check_2_metrics()
	_check_3_dust()
	await _check_4_extra_shots()
	await _check_5_regression()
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

func _shot(name: String) -> Image:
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
		return {"mean_luminance": 0.0, "overexposed_ratio": 1.0, "p05": 0.0, "p95": 0.0, "contrast_spread": 0.0, "mean_saturation": 0.0}
	var w := img.get_width()
	var h := img.get_height()
	var step := maxi(1, int(w / 240.0))
	var lumas: Array = []
	var sat_sum := 0.0
	var clipped := 0
	for y in range(0, h, step):
		for x in range(0, w, step):
			var c := img.get_pixel(x, y)
			var l := 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			lumas.append(l)
			var mx := maxf(c.r, maxf(c.g, c.b))
			var mn := minf(c.r, minf(c.g, c.b))
			sat_sum += 0.0 if mx <= 0.0001 else (mx - mn) / mx
			if l > 0.92:
				clipped += 1
	lumas.sort()
	var n := lumas.size()
	var mean := 0.0
	for l in lumas:
		mean += float(l)
	mean /= maxf(1.0, float(n))
	var p05 := float(lumas[int(n * 0.05)])
	var p95 := float(lumas[int(n * 0.95)])
	return {
		"mean_luminance": snappedf(mean, 0.001),
		"overexposed_ratio": snappedf(float(clipped) / maxf(1.0, float(n)), 0.001),
		"p05": snappedf(p05, 0.001),
		"p95": snappedf(p95, 0.001),
		"contrast_spread": snappedf(p95 - p05, 0.001),
		"mean_saturation": snappedf(sat_sum / maxf(1.0, float(n)), 0.001),
	}

func _audit(label: String, st: Dictionary) -> void:
	var mean := float(st["mean_luminance"])
	var over := float(st["overexposed_ratio"])
	var spread := float(st["contrast_spread"])
	var sat := float(st["mean_saturation"])
	if mean < 0.22 or mean > 0.44:
		_fail("LUMINANCE_OUT_OF_RANGE_" + label + "=" + str(mean))
	if over >= 0.04:
		_fail("OVEREXPOSED_" + label + "=" + str(over))
	if spread < 0.35:
		_fail("CONTRAST_LOW_" + label + "=" + str(spread))
	if sat < 0.17:
		_fail("SATURATION_LOW_" + label + "=" + str(sat))
	payload[label] = st

func _check_2_metrics() -> void:
	_move_view(Vector3(0.0, 0.05, 14.0), 5.6, -8.0, 0.0)
	_audit("spawn", _stats(await _shot("balanced_01_spawn_plaza")))
	_move_view(Vector3(0.0, 0.05, -12.0), 5.5, -6.0, 0.0)
	_audit("avenue", _stats(await _shot("balanced_02_avenue_dust")))

func _check_3_dust() -> void:
	var dust := main.get_node_or_null("WorldDustSystem")
	if dust == null:
		_fail("WORLD_DUST_SYSTEM_MISSING")
		return
	var found := {}
	for layer_name in ["SunlitDustMotes", "GroundDustWisps"]:
		var layer := dust.get_node_or_null(layer_name) as CPUParticles3D
		if layer == null:
			_fail("DUST_LAYER_MISSING=" + layer_name)
			continue
		if not layer.visible:
			_fail("DUST_LAYER_INVISIBLE=" + layer_name)
		if not layer.emitting:
			_fail("DUST_LAYER_NOT_EMITTING=" + layer_name)
		var q := layer.mesh as QuadMesh
		var m := q.material as StandardMaterial3D if q != null else null
		var tex := m.albedo_texture if m != null else null
		if tex == null:
			_fail("DUST_TEXTURE_MISSING=" + layer_name)
		else:
			var img := tex.get_image()
			if img == null or img.detect_alpha() == Image.ALPHA_NONE:
				_fail("DUST_TEXTURE_NO_ALPHA=" + layer_name)
		found[layer_name] = {"visible": layer.visible, "emitting": layer.emitting,
			"amount": layer.amount, "texture": tex != null}
	payload["dust"] = found

func _check_4_extra_shots() -> void:
	_move_view(Vector3(-19.9, 0.05, -9.3), 3.2, -2.0, 65.0)
	await _shot("balanced_03_materials_closeup")
	var enemies := get_nodes_in_group("enemies")
	if enemies.size() > 4:
		var target = enemies[4]
		_move_view((target as Node3D).global_position + Vector3(0, 0.05, 2.8), 5.0, -8.0, 0.0)
		player.call("face_toward", (target as Node3D).global_position)
		player.call("attack")
		for i in range(5):
			await process_frame
		await _shot("balanced_04_combat_lookdev")
	payload["screenshots"] = ["balanced_01_spawn_plaza", "balanced_02_avenue_dust",
		"balanced_03_materials_closeup", "balanced_04_combat_lookdev"]

func _check_5_regression() -> void:
	var meshes: Array = []
	_meshes(player, meshes)
	var skel: Skeleton3D = null
	var skinned := 0
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi.skin == null:
			_fail("REGRESSION_SKIN_NULL=" + mi.name)
			continue
		skinned += 1
		if skel == null:
			skel = _resolve_skel(mi)
	if skel == null or skel.get_bone_count() < 20:
		_fail("REGRESSION_SKELETON")
	var thigh := skel.find_bone("Thigh.L") if skel != null else -1
	if thigh < 0:
		_fail("REGRESSION_THIGH_BONE")
	player.global_position = Vector3(8, 0.05, 10)
	player.velocity = Vector3.ZERO
	for i in range(6):
		await process_frame
	player.call("set_virtual_move_input", Vector2(0.0, -1.0), true)
	var first := Quaternion.IDENTITY
	var max_delta := 0.0
	for i in range(26):
		await process_frame
		var q := skel.get_bone_pose_rotation(thigh)
		if i == 0:
			first = q
		max_delta = maxf(max_delta, first.angle_to(q))
	player.call("set_virtual_move_input", Vector2.ZERO, false)
	if max_delta < 0.40:
		_fail("REGRESSION_THIGH_DELTA=" + str(max_delta))
	var p0 := player.global_position
	var miny := 99.0
	var maxy := -99.0
	player.global_position = Vector3(8, 0.05, 10)
	player.velocity = Vector3.ZERO
	for i in range(4):
		await process_frame
	p0 = player.global_position
	player.call("set_virtual_move_input", Vector2(0.0, -1.0), true)
	for i in range(160):
		await process_frame
		var p := player.global_position
		miny = minf(miny, p.y)
		maxy = maxf(maxy, p.y)
		if Vector2(p.x - p0.x, p.z - p0.z).length() >= 12.0:
			break
	player.call("set_virtual_move_input", Vector2.ZERO, false)
	var walked := Vector2(player.global_position.x - p0.x, player.global_position.z - p0.z).length()
	if walked < 10.0:
		_fail("REGRESSION_WALK_DIST=" + str(walked))
	if miny < -0.15 or maxy > 0.45:
		_fail("REGRESSION_WALK_Y=" + str(miny) + ".." + str(maxy))
	var f := FileAccess.open("res://project.godot", FileAccess.READ)
	var cfg := f.get_as_text()
	f.close()
	if not cfg.contains("rendering_method.mobile=\"gl_compatibility\""):
		_fail("REGRESSION_GL_COMPAT")
	payload["regression"] = {"skinned_meshes": skinned, "bones": skel.get_bone_count() if skel != null else 0,
		"thigh_delta": snappedf(max_delta, 0.001), "walk_distance": snappedf(walked, 0.01),
		"walk_y": [snappedf(miny, 0.02), snappedf(maxy, 0.02)], "gl_compatibility": true}

func _finish() -> void:
	Engine.time_scale = 1.0
	payload["status"] = "PASS" if fails.is_empty() else "FAIL"
	payload["failures"] = fails
	print("=== BALANCED_LOOKDEV_QA_START ===")
	print(JSON.stringify(payload, "  "))
	print("=== BALANCED_LOOKDEV_QA_END ===")
	if main != null:
		get_root().remove_child(main)
		main.free()
	await process_frame
	await process_frame
	quit(0 if fails.is_empty() else 1)
