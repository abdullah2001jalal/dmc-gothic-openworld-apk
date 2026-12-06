extends SceneTree
## v3 lookdev verification: anti-white ground, anti-yellow architecture,
## open-world freedom regression, screenshots. Non-headless only.

const SPAWN := Vector3(0.0, 0.05, 14.0)

var fails: Array = []
var payload: Dictionary = {}
var main: Node = null
var player: CharacterBody3D = null
var enemies: Array = []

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
	await _check_2_ground()
	await _check_3_buildings()
	await _check_4_freedom()
	await _check_5_screenshots()
	_finish()

func _fail(m: String) -> void:
	fails.append(m)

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

# ------------------------------------------------------------------ pixel analysis
func _crop_stats(img: Image, crop: Rect2i, want_hue: bool) -> Dictionary:
	var w := crop.size.x
	var h := crop.size.y
	var step := 2
	var lumas: Array = []
	var sat_sum := 0.0
	var white := 0
	var yellow := 0
	var dark := 0
	var hue_bins := {}
	var n := 0
	for y in range(crop.position.y, crop.position.y + h, step):
		for x in range(crop.position.x, crop.position.x + w, step):
			var c := img.get_pixel(x, y)
			var l := 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			lumas.append(l)
			var mx := maxf(c.r, maxf(c.g, c.b))
			var mn := minf(c.r, minf(c.g, c.b))
			var s := 0.0 if mx <= 0.0001 else (mx - mn) / mx
			sat_sum += s
			if c.r > 0.80 and c.g > 0.80 and c.b > 0.80:
				white += 1
			if l < 0.18:
				dark += 1
			if want_hue and mx > mn:
				var hue := 0.0
				if mx == c.r:
					hue = 60.0 * fmod((c.g - c.b) / (mx - mn), 6.0)
				elif mx == c.g:
					hue = 60.0 * ((c.b - c.r) / (mx - mn) + 2.0)
				else:
					hue = 60.0 * ((c.r - c.g) / (mx - mn) + 4.0)
				if hue < 0.0:
					hue += 360.0
				if hue >= 38.0 and hue <= 65.0 and l > 0.55:
					yellow += 1
				var bin := int(hue / 30.0)
				hue_bins[bin] = int(hue_bins.get(bin, 0)) + 1
			n += 1
	var mean := 0.0
	for l in lumas:
		mean += float(l)
	mean /= maxf(1.0, float(n))
	var var_sum := 0.0
	for l in lumas:
		var_sum += (float(l) - mean) * (float(l) - mean)
	var sd := sqrt(var_sum / maxf(1.0, float(n)))
	var edge := _edge_energy(img, crop, step)
	var hue_count := 0
	for k in hue_bins.keys():
		if int(hue_bins[k]) > n * 0.02:
			hue_count += 1
	return {"mean": snappedf(mean, 0.001), "stddev": snappedf(sd, 0.001),
		"edge_energy": snappedf(edge, 0.001), "white_ratio": snappedf(float(white) / maxf(1.0, float(n)), 0.001),
		"yellow_ratio": snappedf(float(yellow) / maxf(1.0, float(n)), 0.001),
		"dark_ratio": snappedf(float(dark) / maxf(1.0, float(n)), 0.001),
		"mean_saturation": snappedf(sat_sum / maxf(1.0, float(n)), 0.001), "hue_bins": hue_count}

func _edge_energy(img: Image, crop: Rect2i, step: int) -> float:
	var total := 0.0
	var n := 0
	for y in range(crop.position.y, crop.position.y + crop.size.y - step, step):
		for x in range(crop.position.x, crop.position.x + crop.size.x - step, step):
			var c := img.get_pixel(x, y)
			var l := 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			var cx := img.get_pixel(x + step, y)
			var lx := 0.299 * cx.r + 0.587 * cx.g + 0.114 * cx.b
			var cy := img.get_pixel(x, y + step)
			var ly := 0.299 * cy.r + 0.587 * cy.g + 0.114 * cy.b
			total += absf(lx - l) + absf(ly - l)
			n += 1
	return total / maxf(1.0, float(n))

# ------------------------------------------------------------------ CHECK 2
func _check_2_ground() -> void:
	var results := {}
	for entry in [["ground_closeup", Vector3(0, 0.05, 14), 2.2, -38.0, 0.0, "v3_01_ground_tiles_closeup"],
			["spawn_vista", SPAWN, 6.0, -10.0, 0.0, "v3_02_spawn_plaza_vista"]]:
		_move_view(entry[1], entry[2], entry[3], entry[4])
		var img := await _capture(entry[5])
		var crop := Rect2i(0, int(img.get_height() * 0.60), img.get_width(), int(img.get_height() * 0.40))
		var st := _crop_stats(img, crop, false)
		if float(st["mean"]) < 0.16 or float(st["mean"]) > 0.42:
			_fail("GROUND_LUMINANCE_%s=%s" % [entry[0], st["mean"]])
		if float(st["white_ratio"]) >= 0.015:
			_fail("GROUND_WHITE_%s=%s" % [entry[0], st["white_ratio"]])
		if float(st["stddev"]) < 0.045:
			_fail("GROUND_STDDEV_%s=%s" % [entry[0], st["stddev"]])
		if float(st["edge_energy"]) < 0.025:
			_fail("GROUND_EDGE_%s=%s" % [entry[0], st["edge_energy"]])
		results[entry[0]] = st
	payload["ground"] = results

# ------------------------------------------------------------------ CHECK 3
func _check_3_buildings() -> void:
	var results := {}
	for entry in [["colorful_closeup", Vector3(-19.9, 0.05, -9.3), 3.2, -2.0, 65.0, "v3_03_buildings_colorful_closeup"],
			["boulevard", Vector3(12, 0.05, -58), 6.0, -2.0, 78.0, "v3_04_boulevard_architecture"]]:
		_move_view(entry[1], entry[2], entry[3], entry[4])
		var img := await _capture(entry[5])
		var crop := Rect2i(int(img.get_width() * 0.15), int(img.get_height() * 0.22),
			int(img.get_width() * 0.70), int(img.get_height() * 0.56))
		var st := _crop_stats(img, crop, true)
		if float(st["yellow_ratio"]) >= 0.08:
			_fail("YELLOW_DOMINANCE_%s=%s" % [entry[0], st["yellow_ratio"]])
		if float(st["mean"]) < 0.16 or float(st["mean"]) > 0.40:
			_fail("BUILDING_LUMINANCE_%s=%s" % [entry[0], st["mean"]])
		if float(st["edge_energy"]) < 0.035:
			_fail("BUILDING_EDGE_%s=%s" % [entry[0], st["edge_energy"]])
		if int(st["hue_bins"]) < 3:
			_fail("BUILDING_DIVERSITY_%s=%s" % [entry[0], st["hue_bins"]])
		if float(st["dark_ratio"]) < 0.05:
			_fail("BUILDING_NO_DARK_ACCENTS_%s=%s" % [entry[0], st["dark_ratio"]])
		results[entry[0]] = st
	payload["buildings"] = results

# ------------------------------------------------------------------ CHECK 4
func _check_4_freedom() -> void:
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var origin := SPAWN + Vector3(0, 1.2, 0)
	var dirs := {"N": Vector3(0, 0, -1), "NE": Vector3(0.707, 0, -0.707), "E": Vector3(1, 0, 0),
		"SE": Vector3(0.707, 0, 0.707), "S": Vector3(0, 0, 1), "SW": Vector3(-0.707, 0, 0.707),
		"W": Vector3(-1, 0, 0), "NW": Vector3(-0.707, 0, -0.707)}
	var clear := 0
	for k in dirs.keys():
		var q := PhysicsRayQueryParameters3D.create(origin, origin + dirs[k] * 100.0, 1)
		var h: Dictionary = space.intersect_ray(q)
		var d := 100.0 if h.is_empty() else (h["position"] as Vector3).distance_to(origin)
		if d >= 35.0:
			clear += 1
	if clear < 7:
		_fail("CLEARANCE_RAYS=%d" % clear)
	for e in enemies:
		e.set_physics_process(false)
		e.set("collision_layer", 0)
	# Movement input is camera-relative: face the camera north before the run.
	var pivot := player.get_node_or_null("CameraPivot") as Node3D
	var arm := player.get_node_or_null("CameraPivot/SpringArm3D") as SpringArm3D
	if pivot != null:
		pivot.rotation_degrees.y = 0.0
	if arm != null:
		arm.rotation_degrees.x = -5.0
		arm.spring_length = 4.6
	var start := SPAWN
	player.global_position = start
	player.velocity = Vector3.ZERO
	for i in range(5):
		await process_frame
	var p0 := player.global_position
	var last := p0
	var stalls := 0
	var miny := 99.0
	player.call("set_virtual_move_input", Vector2(0, -1), true)
	for i in range(600):
		await process_frame
		var p := player.global_position
		miny = minf(miny, p.y)
		if i > 30 and Vector2(p.x - last.x, p.z - last.z).length() < 0.004:
			stalls += 1
		last = p
		if Vector2(p.x - p0.x, p.z - p0.z).length() >= 170.0:
			break
	player.call("set_virtual_move_input", Vector2.ZERO, false)
	var traveled := Vector2(player.global_position.x - p0.x, player.global_position.z - p0.z).length()
	for e in enemies:
		if is_instance_valid(e):
			e.set_physics_process(true)
			e.set("collision_layer", 4)
	if traveled < 150.0:
		_fail("TRAVERSAL_LOW=" + str(traveled))
	if stalls > 6:
		_fail("TRAVERSAL_SNAG=" + str(stalls))
	if miny < -0.15:
		_fail("TRAVERSAL_Y=" + str(miny))
	payload["freedom"] = {"clear_dirs_35m": clear, "traversed": snappedf(traveled, 0.01),
		"stall_frames": stalls, "min_y": snappedf(miny, 0.02)}

# ------------------------------------------------------------------ CHECK 5
func _check_5_screenshots() -> void:
	# v3_05 cathedral + outskirts
	_move_view(Vector3(-120, 0.05, -120), 7.0, -5.0, 300.0)
	await _capture("v3_05_cathedral_and_outskirts")
	# v3_06 aerial overview
	var arm := player.get_node_or_null("CameraPivot/SpringArm3D") as SpringArm3D
	if arm != null:
		arm.collision_mask = 0
	_move_view(Vector3(0, 0.05, 0), 260.0, -55.0, 0.0)
	await _capture("v3_06_aerial_openworld_v3")
	if arm != null:
		arm.collision_mask = 1
	payload["screenshots"] = ["v3_01_ground_tiles_closeup", "v3_02_spawn_plaza_vista",
		"v3_03_buildings_colorful_closeup", "v3_04_boulevard_architecture",
		"v3_05_cathedral_and_outskirts", "v3_06_aerial_openworld_v3"]

# ------------------------------------------------------------------ finish
func _finish() -> void:
	Engine.time_scale = 1.0
	payload["status"] = "PASS" if fails.is_empty() else "FAIL"
	payload["failures"] = fails
	print("=== V3_QA_START ===")
	print(JSON.stringify(payload, "  "))
	print("=== V3_QA_END ===")
	if main != null:
		get_root().remove_child(main)
		main.free()
	await process_frame
	await process_frame
	quit(0 if fails.is_empty() else 1)
