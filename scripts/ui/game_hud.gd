extends CanvasLayer
## AAA DMC HUD: health, demon counter, D->SSS style meter, lock-on reticle,
## fading controls strip, pause/restart overlay, Android-only touch controls.

const RANK_COLORS := {
	"D": Color(0.78, 0.78, 0.78), "C": Color(0.55, 0.85, 1.0), "B": Color(0.45, 1.0, 0.6),
	"A": Color(1.0, 0.9, 0.32), "S": Color(1.0, 0.56, 0.2), "SS": Color(1.0, 0.3, 0.25),
	"SSS": Color(1.0, 0.16, 0.62),
}

var player: Node3D = null
var health_fill: ColorRect
var kills_label: Label
var style_label: Label
var style_score_label: Label
var controls_label: Label
var reticle: Control
var pause_overlay: Control
var touch_root: Control
var _controls_timer := 6.0
var _last_rank := ""
var _touch_move := Vector2.ZERO
var _pause_btn: Button
var _compass_labels: Dictionary = {}
var _coords_label: Label
var _blips: Array = []
const COMPASS_DIRS := {"N": 0.0, "NE": PI * 0.25, "E": PI * 0.5, "SE": PI * 0.75,
	"S": PI, "SW": PI * 1.25, "W": PI * 1.5, "NW": PI * 1.75}

var _menu_buttons: Array = []

func _ready() -> void:
	add_to_group("game_hud")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_find_player()

func toggle_pause() -> void:
	if get_tree().paused:
		_resume()
	else:
		_pause()

func _find_player() -> void:
	player = get_tree().get_first_node_in_group("hunter_player") as Node3D
	if player == null:
		await get_tree().process_frame
		player = get_tree().get_first_node_in_group("hunter_player") as Node3D
	if player != null:
		if player.has_signal("health_changed"):
			player.connect("health_changed", _on_health)
		if player.has_signal("style_changed"):
			player.connect("style_changed", _on_style)
		_on_health(player.get("hp"), player.get("max_hp"))

func _on_health(cur, mx) -> void:
	if health_fill != null:
		var w := 356.0 * clampf(float(cur) / maxf(1.0, float(mx)), 0.0, 1.0)
		health_fill.size = Vector2(w, 18)

func _on_style(rank: String, score: float) -> void:
	if style_label == null:
		return
	style_label.text = rank
	style_label.add_theme_color_override("font_color", RANK_COLORS.get(rank, Color.WHITE))
	style_score_label.text = "%d" % int(score)
	if rank != _last_rank:
		_last_rank = rank
		style_label.pivot_offset = style_label.size * 0.5
		style_label.scale = Vector2(1.45, 1.45)
		var tw := create_tween()
		tw.tween_property(style_label, "scale", Vector2(1.0, 1.0), 0.28).set_trans(Tween.TRANS_BACK)

func _mk_label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _build() -> void:
	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var title := _mk_label("DANTE", 22, Color(0.95, 0.85, 0.80))
	title.position = Vector2(26, 20)
	root.add_child(title)
	var bg := ColorRect.new()
	bg.position = Vector2(26, 50)
	bg.size = Vector2(360, 22)
	bg.color = Color(0.07, 0.02, 0.02, 0.82)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	health_fill = ColorRect.new()
	health_fill.position = Vector2(28, 52)
	health_fill.size = Vector2(356, 18)
	health_fill.color = Color(0.78, 0.06, 0.08)
	health_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(health_fill)
	kills_label = _mk_label("DEMONS VANQUISHED  0", 18, Color(1.0, 0.92, 0.72))
	kills_label.position = Vector2(26, 80)
	root.add_child(kills_label)

	style_label = _mk_label("D", 108, RANK_COLORS["D"])
	style_label.anchor_left = 1.0
	style_label.anchor_right = 1.0
	style_label.anchor_top = 0.0
	style_label.offset_left = -360
	style_label.offset_right = -26
	style_label.offset_top = 18
	style_label.offset_bottom = 160
	style_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(style_label)
	style_score_label = _mk_label("0", 22, Color(1, 0.9, 0.6))
	style_score_label.anchor_left = 1.0
	style_score_label.anchor_right = 1.0
	style_score_label.offset_left = -360
	style_score_label.offset_right = -30
	style_score_label.offset_top = 150
	style_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(style_score_label)

	controls_label = _mk_label("WASD Move | Shift Run | Space Jump | LMB Sword Combo | RMB Pistols | Ctrl Dash | Tab Lock-On | Esc Pause", 16, Color(1, 1, 1, 0.92))
	controls_label.anchor_left = 0.5
	controls_label.anchor_right = 0.5
	controls_label.anchor_top = 1.0
	controls_label.anchor_bottom = 1.0
	controls_label.offset_left = -560
	controls_label.offset_right = 560
	controls_label.offset_top = -42
	controls_label.offset_bottom = -14
	controls_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(controls_label)

	reticle = Control.new()
	reticle.name = "LockReticle"
	reticle.set_anchors_preset(Control.PRESET_FULL_RECT)
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle.visible = false
	root.add_child(reticle)
	for i in range(4):
		var corner := ColorRect.new()
		corner.name = "Corner%d" % i
		corner.size = Vector2(10, 2)
		corner.color = Color(1.0, 0.18, 0.18, 0.95)
		corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		reticle.add_child(corner)
	var dot := ColorRect.new()
	dot.name = "Dot"
	dot.size = Vector2(4, 4)
	dot.color = Color(1.0, 0.25, 0.25, 0.9)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle.add_child(dot)

	_build_compass(root)
	_build_pause(root)

func _build_compass(root: Control) -> void:
	var strip := Control.new()
	strip.name = "CompassStrip"
	strip.anchor_left = 0.5
	strip.anchor_right = 0.5
	strip.offset_left = -230
	strip.offset_right = 230
	strip.offset_top = 12
	strip.offset_bottom = 46
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(strip)
	var line := ColorRect.new()
	line.position = Vector2(0, 34)
	line.size = Vector2(460, 1)
	line.color = Color(1, 1, 1, 0.25)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(line)
	for k in COMPASS_DIRS.keys():
		var l := _mk_label(k, 16 if k.length() == 1 else 12, Color(1.0, 0.92, 0.72) if k == "N" else Color(1, 1, 1, 0.85))
		l.size = Vector2(40, 20)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		strip.add_child(l)
		_compass_labels[k] = l
	_coords_label = _mk_label("0, 0  ·  Grand Esplanade", 15, Color(1, 0.95, 0.85, 0.9))
	_coords_label.anchor_left = 0.5
	_coords_label.anchor_right = 0.5
	_coords_label.offset_left = -230
	_coords_label.offset_right = 230
	_coords_label.offset_top = 46
	_coords_label.offset_bottom = 68
	_coords_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_coords_label)
	for i in range(14):
		var b := ColorRect.new()
		b.size = Vector2(7, 7)
		b.color = Color(1, 0.25, 0.2, 0.95)
		b.visible = false
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_child(b)
		_blips.append(b)

func _district(pos: Vector3) -> String:
	if Vector2(pos.x, pos.z).length() < 65.0:
		return "Grand Esplanade"
	if pos.z < -140.0:
		return "Cathedral Overlook"
	if Vector2(pos.x, pos.z).length() > 150.0:
		return "Open Outskirts"
	return "Gothic Quarter"

func _update_compass() -> void:
	if player == null or _coords_label == null:
		return
	var pos: Vector3 = player.global_position
	_coords_label.text = "%d, %d  ·  %s" % [int(pos.x), int(pos.z), _district(pos)]
	var pivot := player.get_node_or_null("CameraPivot") as Node3D
	var cam_yaw := pivot.rotation.y if pivot != null else 0.0
	var px_per_rad := 146.0
	for k in _compass_labels.keys():
		var l: Label = _compass_labels[k]
		var delta := wrapf(float(COMPASS_DIRS[k]) + cam_yaw, -PI, PI)
		l.visible = absf(delta) < PI * 0.72
		l.position.x = 230.0 + delta * px_per_rad - 20.0
	var enemies := get_tree().get_nodes_in_group("enemies")
	var bi := 0
	for e in enemies:
		if bi >= _blips.size():
			break
		if not is_instance_valid(e) or bool(e.get("is_dead")):
			continue
		var ep: Vector3 = (e as Node3D).global_position
		var d := ep - pos
		var dist := Vector2(d.x, d.z).length()
		if dist > 85.0:
			continue
		var bearing := atan2(d.x, -d.z)
		var delta2 := wrapf(bearing + cam_yaw, -PI, PI)
		if absf(delta2) > PI * 0.72:
			continue
		var b: ColorRect = _blips[bi]
		b.visible = true
		b.position = Vector2(230.0 + delta2 * px_per_rad - 3.0, 30.0)
		b.color = Color(1, 0.25, 0.2, 0.95) if dist < 45.0 else Color(1, 0.55, 0.2, 0.75)
		bi += 1
	for j in range(bi, _blips.size()):
		(_blips[j] as ColorRect).visible = false

func _build_pause(root: Control) -> void:
	pause_overlay = Control.new()
	pause_overlay.name = "PauseOverlay"
	pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.visible = false
	root.add_child(pause_overlay)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.03, 0.72)
	pause_overlay.add_child(dim)
	var box := VBoxContainer.new()
	box.name = "Menu"
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 0.5
	box.anchor_bottom = 0.5
	box.offset_left = -170
	box.offset_right = 170
	box.offset_top = -150
	box.offset_bottom = 150
	box.add_theme_constant_override("separation", 14)
	pause_overlay.add_child(box)
	var title := _mk_label("PAUSED", 44, Color(1.0, 0.85, 0.7))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	for entry in [["Resume", _resume], ["Reset to Plaza", _reset_to_plaza], ["Quit", _quit]]:
		var b := Button.new()
		b.text = entry[0]
		b.custom_minimum_size = Vector2(0, 52)
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(entry[1])
		box.add_child(b)
		_menu_buttons.append(b)
		if entry[0] == "Resume":
			_pause_btn = b

func _build_touch(root: Control) -> void:
	touch_root = Control.new()
	touch_root.name = "TouchControls"
	touch_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_root.visible = DisplayServer.is_touchscreen_available()
	root.add_child(touch_root)
	if not touch_root.visible:
		return
	var dpad := [["Up", Vector2(90, 470), Vector2(0, -1)], ["Down", Vector2(90, 590), Vector2(0, 1)],
		["Left", Vector2(30, 530), Vector2(-1, 0)], ["Right", Vector2(150, 530), Vector2(1, 0)]]
	for d in dpad:
		var b := Button.new()
		b.text = ""
		b.position = d[1]
		b.size = Vector2(60, 60)
		b.modulate = Color(1, 1, 1, 0.35)
		b.button_down.connect(_touch_dir.bind(d[2], true))
		b.button_up.connect(_touch_dir.bind(d[2], false))
		touch_root.add_child(b)
	var acts := [["ATK", Vector2(1050, 520), "attack_melee"], ["PST", Vector2(1130, 600), "attack_ranged"],
		["JMP", Vector2(960, 600), "jump"], ["DSH", Vector2(1130, 450), "dash"], ["LCK", Vector2(1050, 390), "lock_on"]]
	for a in acts:
		var b := Button.new()
		b.text = a[0]
		b.position = a[1]
		b.size = Vector2(68, 68)
		b.add_theme_font_size_override("font_size", 16)
		b.modulate = Color(1, 1, 1, 0.45)
		b.button_down.connect(_touch_action.bind(a[2]))
		touch_root.add_child(b)

func _touch_dir(dir: Vector2, pressed: bool) -> void:
	if pressed:
		_touch_move += dir
	else:
		_touch_move -= dir
	_touch_move = _touch_move.limit_length(1.0)
	if player != null:
		player.call("set_virtual_move_input", _touch_move, _touch_move.length() > 0.9)

func _touch_action(action: String) -> void:
	if player != null:
		player.call("trigger_virtual_action", action, true)

func _unhandled_input(event: InputEvent) -> void:
	# Touch devices do not emit mouse clicks (emulate_mouse_from_touch=false),
	# so the pause menu buttons are hit-tested manually.
	if pause_overlay != null and pause_overlay.visible and event is InputEventScreenTouch and event.pressed:
		for b in _menu_buttons:
			if (b as Control).get_global_rect().has_point(event.position):
				(b as BaseButton).emit_signal("pressed")
				get_viewport().set_input_as_handled()
				return
	if event.is_action_pressed("pause"):
		if get_tree().paused:
			_resume()
		else:
			_pause()
		get_viewport().set_input_as_handled()
		return
	if _controls_timer > 0.0 and (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch):
		_controls_timer = 0.0
	if not get_tree().paused and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _pause() -> void:
	get_tree().paused = true
	pause_overlay.visible = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _pause_btn != null:
		_pause_btn.grab_focus()

func _resume() -> void:
	get_tree().paused = false
	pause_overlay.visible = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _reset_to_plaza() -> void:
	get_tree().paused = false
	pause_overlay.visible = false
	if player != null and player.has_method("respawn"):
		player.call("respawn")
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _quit() -> void:
	get_tree().quit()

func _process(delta: float) -> void:
	if player != null:
		kills_label.text = "DEMONS VANQUISHED  %d" % int(player.get("kills"))
		_on_style(str(player.get("style_rank")), float(player.get("style_score")))
		_on_health(player.get("hp"), player.get("max_hp"))
	_update_reticle()
	_update_compass()
	if _controls_timer > 0.0:
		_controls_timer -= delta
		controls_label.modulate.a = clampf(_controls_timer / 2.0, 0.0, 1.0)
		if _controls_timer <= 0.0:
			controls_label.visible = false

func _update_reticle() -> void:
	if reticle == null or player == null:
		return
	var target := player.get("lock_target") as Node3D
	if target == null or not is_instance_valid(target):
		reticle.visible = false
		return
	var cam := player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if cam == null:
		reticle.visible = false
		return
	var world_pos: Vector3 = target.global_position + Vector3.UP * 1.3
	if cam.is_position_behind(world_pos):
		reticle.visible = false
		return
	var sp := cam.unproject_position(world_pos)
	reticle.visible = true
	var r := 22.0
	var corners := [[Vector2(-r, -r), 0], [Vector2(r, -r), 1], [Vector2(-r, r), 2], [Vector2(r, r), 3]]
	for c in corners:
		var node := reticle.get_node_or_null("Corner%d" % c[1]) as ColorRect
		if node == null:
			continue
		var off: Vector2 = c[0]
		node.position = sp + off - Vector2(5, 1)
		node.rotation = 0.0
	var dot := reticle.get_node_or_null("Dot") as ColorRect
	if dot != null:
		dot.position = sp - Vector2(2, 2)
