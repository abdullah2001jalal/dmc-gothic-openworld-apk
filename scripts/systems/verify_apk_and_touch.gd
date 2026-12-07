extends SceneTree
## Phase 4: proves the world loads under gl_compatibility AND the mobile overlay
## really drives the player through simulated multi-touch input.

const SPAWN := Vector3(0.0, 0.05, 14.0)

var fails: Array = []
var payload: Dictionary = {}
var main: Node = null
var player: CharacterBody3D = null
var mc: CanvasLayer = null

func _init() -> void:
	var ps := ResourceLoader.load("res://scenes/world/open_world_main.tscn") as PackedScene
	if ps == null:
		_fail("MAIN_LOAD_FAILED")
		_finish()
		return
	main = ps.instantiate()
	get_root().add_child(main)
	for i in range(20):
		await process_frame
	player = main.get_node_or_null("HunterPlayer") as CharacterBody3D
	mc = main.get_node_or_null("MobileControls") as CanvasLayer
	await _check_overlay()
	await _check_world_regression()
	await _screenshot()
	_finish()

func _fail(m: String) -> void:
	fails.append(m)

func _check_overlay() -> void:
	if mc == null:
		_fail("MOBILE_CONTROLS_MISSING")
		return
	if mc.layer != 100:
		_fail("MOBILE_LAYER=" + str(mc.layer))
	mc.call("force_show", true)
	for i in range(3):
		await process_frame
	# 1) Sword button -> attack_melee action + real attack
	var sword_pos: Vector2 = mc.call("button_center", "attack_melee")
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = sword_pos
	touch.pressed = true
	Input.parse_input_event(touch)
	for i in range(3):
		await process_frame
	var sword_pressed := Input.is_action_pressed("attack_melee")
	var anim_after: String = str(player.get("current_anim"))
	touch = InputEventScreenTouch.new()
	touch.index = 0
	touch.position = sword_pos
	touch.pressed = false
	Input.parse_input_event(touch)
	for i in range(2):
		await process_frame
	if not sword_pressed:
		_fail("SWORD_BUTTON_NO_ACTION")
	if not anim_after.begins_with("Slash"):
		_fail("SWORD_BUTTON_NO_ATTACK=" + anim_after)
	# 2) Joystick analog movement
	var joy: Vector2 = mc.call("joystick_center")
	touch = InputEventScreenTouch.new()
	touch.index = 1
	touch.position = joy
	touch.pressed = true
	Input.parse_input_event(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = joy + Vector2(42, -42)
	drag.relative = Vector2(42, -42)
	Input.parse_input_event(drag)
	for i in range(3):
		await process_frame
	var vmove: Vector2 = player.get("virtual_move")
	if vmove.length() < 0.4:
		_fail("JOYSTICK_NO_MOVE=" + str(vmove))
	touch = InputEventScreenTouch.new()
	touch.index = 1
	touch.position = joy + Vector2(42, -42)
	touch.pressed = false
	Input.parse_input_event(touch)
	for i in range(2):
		await process_frame
	# 3) Right-half camera orbit
	var pivot := player.get_node_or_null("CameraPivot") as Node3D
	var yaw0 := pivot.rotation.y if pivot != null else 0.0
	var cam_start := Vector2(get_root().get_visible_rect().size.x * 0.55, get_root().get_visible_rect().size.y * 0.30)
	touch = InputEventScreenTouch.new()
	touch.index = 2
	touch.position = cam_start
	touch.pressed = true
	Input.parse_input_event(touch)
	drag = InputEventScreenDrag.new()
	drag.index = 2
	drag.position = cam_start + Vector2(90, 0)
	drag.relative = Vector2(90, 0)
	Input.parse_input_event(drag)
	for i in range(3):
		await process_frame
	var yaw1 := pivot.rotation.y if pivot != null else 0.0
	if absf(yaw1 - yaw0) < 0.10:
		_fail("CAMERA_ORBIT_NO_ROTATION=" + str(absf(yaw1 - yaw0)))
	touch = InputEventScreenTouch.new()
	touch.index = 2
	touch.position = cam_start + Vector2(90, 0)
	touch.pressed = false
	Input.parse_input_event(touch)
	payload["touch_controls"] = {"sword_action": sword_pressed, "attack_anim": anim_after,
		"joystick_vector": [snappedf(vmove.x, 0.01), snappedf(vmove.y, 0.01)],
		"camera_yaw_delta": snappedf(absf(yaw1 - yaw0), 0.001)}

func _check_world_regression() -> void:
	if player == null:
		_fail("PLAYER_MISSING")
		return
	var meshes: Array = []
	_meshes(player, meshes)
	var skinned := 0
	var tris := 0
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi.skin != null:
			skinned += 1
		for s in range(mi.mesh.get_surface_count()):
			var a: Array = mi.mesh.surface_get_arrays(s)
			var idx: Array = a[Mesh.ARRAY_INDEX]
			tris += idx.size() / 3 if idx.size() > 0 else (a[Mesh.ARRAY_VERTEX] as Array).size() / 3
	if skinned == 0 or tris < 3000:
		_fail("DANTE_REGRESSION skinned=%d tris=%d" % [skinned, tris])
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var origin := SPAWN + Vector3(0, 1.2, 0)
	var dirs := [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0),
		Vector3(0.707, 0, -0.707), Vector3(-0.707, 0, 0.707)]
	var clear := 0
	for d in dirs:
		var q := PhysicsRayQueryParameters3D.create(origin, origin + d * 100.0, 1)
		var h: Dictionary = space.intersect_ray(q)
		var dist := 100.0 if h.is_empty() else (h["position"] as Vector3).distance_to(origin)
		if dist >= 35.0:
			clear += 1
	if clear < 4:
		_fail("CLEARANCE_REGRESSION=" + str(clear))
	player.global_position = SPAWN
	player.velocity = Vector3.ZERO
	for i in range(4):
		await process_frame
	var p0 := player.global_position
	player.call("set_virtual_move_input", Vector2(0, -1), true)
	for i in range(150):
		await process_frame
		if Vector2(player.global_position.x - p0.x, player.global_position.z - p0.z).length() >= 50.0:
			break
	player.call("set_virtual_move_input", Vector2.ZERO, false)
	var traveled := Vector2(player.global_position.x - p0.x, player.global_position.z - p0.z).length()
	if traveled < 45.0:
		_fail("SPRINT_REGRESSION=" + str(traveled))
	payload["world_regression"] = {"skinned_meshes": skinned, "dante_triangles": tris,
		"clear_dirs": clear, "sprint_distance": snappedf(traveled, 0.01)}

func _screenshot() -> void:
	if player == null:
		return
	player.global_position = SPAWN
	player.velocity = Vector3.ZERO
	for i in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := get_root().get_viewport().get_texture().get_image()
	var dir := ProjectSettings.globalize_path("res://debug_screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	if img != null:
		img.save_png(dir + "/v4_01_mobile_controls_gl_compat.png")
	payload["screenshot"] = "debug_screenshots/v4_01_mobile_controls_gl_compat.png"

func _meshes(n: Node, arr: Array) -> void:
	if n is MeshInstance3D:
		arr.append(n)
	for c in n.get_children():
		_meshes(c, arr)

func _finish() -> void:
	Engine.time_scale = 1.0
	payload["status"] = "PASS" if fails.is_empty() else "FAIL"
	payload["failures"] = fails
	print("=== APK_TOUCH_QA_START ===")
	print(JSON.stringify(payload, "  "))
	print("=== APK_TOUCH_QA_END ===")
	if main != null:
		get_root().remove_child(main)
		main.free()
	await process_frame
	await process_frame
	quit(0 if fails.is_empty() else 1)
