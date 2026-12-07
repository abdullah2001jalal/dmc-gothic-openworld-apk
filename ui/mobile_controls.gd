extends CanvasLayer
## Complete responsive Android touch controls:
##  - bottom-left virtual joystick (analog, drives Dante's virtual_move)
##  - right-half touch drag camera orbit
##  - bottom-right gothic combat buttons mapped to real Input actions
## Multi-touch: every finger index is tracked independently.

@export var force_show_in_editor: bool = false
@export var camera_sensitivity: float = 1.7
@export var joystick_radius: float = 60.0

const JOY_BASE_SIZE := 180.0
const JOY_KNOB_SIZE := 72.0
const BUTTONS := [
	{"action": "attack_melee", "label": "SWORD", "size": Vector2(132, 132), "offset": Vector2(-218, -212), "corner": "br"},
	{"action": "attack_ranged", "label": "GUN", "size": Vector2(96, 96), "offset": Vector2(-330, -150), "corner": "br"},
	{"action": "jump", "label": "JUMP", "size": Vector2(96, 96), "offset": Vector2(-180, -318), "corner": "br"},
	{"action": "dash", "label": "DASH", "size": Vector2(96, 96), "offset": Vector2(-342, -292), "corner": "br"},
	{"action": "lock_on", "label": "LOCK", "size": Vector2(84, 84), "offset": Vector2(-100, -120), "corner": "br"},
	{"action": "pause", "label": "MENU", "size": Vector2(64, 64), "offset": Vector2(-84, 16), "corner": "tr"},
]

var _root: Control
var _joy_base: Panel
var _joy_knob: Panel
var _joy_center := Vector2.ZERO
var _joy_index := -1
var _joy_vec := Vector2.ZERO
var _cam_index := -1
var _buttons: Array = []
var _player: Node = null
var _hud: Node = null

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_player = get_tree().get_first_node_in_group("hunter_player")
	_hud = get_tree().get_first_node_in_group("game_hud")
	if _hud == null:
		_hud = _find_hud(get_tree().root)
	_root.visible = _should_show()
	get_viewport().size_changed.connect(_layout)

func _find_hud(n: Node) -> Node:
	if n is CanvasLayer and n.get_script() != null and str(n.get_script().resource_path).ends_with("game_hud.gd"):
		return n
	for c in n.get_children():
		var h := _find_hud(c)
		if h != null:
			return h
	return null

func _should_show() -> bool:
	return force_show_in_editor or OS.has_feature("android") or OS.has_feature("mobile") \
		or DisplayServer.is_touchscreen_available()

func force_show(on: bool) -> void:
	force_show_in_editor = on
	if _root != null:
		_root.visible = _should_show()

func _style(bg: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	return s

func _panel(bg: Color, border: Color, width: int, radius: int) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", _style(bg, border, width, radius))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _build() -> void:
	_root = Control.new()
	_root.name = "TouchRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_joy_base = _panel(Color(0.05, 0.05, 0.07, 0.30), Color(0.78, 0.20, 0.22, 0.55), 2, 90)
	_joy_base.size = Vector2(JOY_BASE_SIZE, JOY_BASE_SIZE)
	_root.add_child(_joy_base)
	var inner := _panel(Color(0.10, 0.03, 0.04, 0.25), Color(0.55, 0.12, 0.14, 0.45), 1, 70)
	inner.size = Vector2(JOY_BASE_SIZE - 56, JOY_BASE_SIZE - 56)
	inner.position = Vector2(28, 28)
	_joy_base.add_child(inner)
	_joy_knob = _panel(Color(0.62, 0.12, 0.15, 0.55), Color(1.0, 0.45, 0.45, 0.85), 2, 36)
	_joy_knob.size = Vector2(JOY_KNOB_SIZE, JOY_KNOB_SIZE)
	_root.add_child(_joy_knob)
	for def in BUTTONS:
		var b := {}
		b["action"] = def["action"]
		b["corner"] = def["corner"]
		b["offset"] = def["offset"]
		b["size"] = def["size"]
		b["index"] = -1
		var primary: bool = def["action"] == "attack_melee"
		var panel := _panel(Color(0.10, 0.03, 0.04, 0.50) if not primary else Color(0.30, 0.04, 0.05, 0.55),
			Color(0.80, 0.17, 0.19, 0.80), 2, 20)
		panel.size = def["size"]
		b["panel"] = panel
		var label := Label.new()
		label.text = def["label"]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.set_anchors_preset(Control.PRESET_FULL_RECT)
		label.add_theme_font_size_override("font_size", 20 if primary else 15)
		label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.9, 0.95))
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		label.add_theme_constant_override("shadow_offset_x", 2)
		label.add_theme_constant_override("shadow_offset_y", 2)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(label)
		b["label"] = label
		b["rect"] = Rect2()
		_buttons.append(b)
		_root.add_child(panel)
	_layout()

func _layout() -> void:
	if _root == null:
		return
	var sz := get_viewport().get_visible_rect().size
	_joy_base.position = Vector2(56, sz.y - 250)
	_joy_center = _joy_base.position + Vector2(JOY_BASE_SIZE, JOY_BASE_SIZE) * 0.5
	_joy_knob.position = _joy_center - Vector2(JOY_KNOB_SIZE, JOY_KNOB_SIZE) * 0.5
	for b in _buttons:
		var base := Vector2(sz.x, sz.y) if b["corner"] == "br" else Vector2(sz.x, 0)
		var rect := Rect2(base + (b["offset"] as Vector2), b["size"] as Vector2)
		b["rect"] = rect
		var panel: Panel = b["panel"]
		panel.position = rect.position
		panel.size = rect.size

func _input(event: InputEvent) -> void:
	if _root == null or not _root.visible:
		return
	if event is InputEventScreenTouch:
		_handle_touch(event.position, event.index, event.pressed)
	elif event is InputEventScreenDrag:
		_handle_drag(event.position, event.index, event.relative)
	elif force_show_in_editor and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_touch(event.position, 0, event.pressed)
	elif force_show_in_editor and event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_handle_drag(event.position, 0, event.relative)

func _handle_touch(pos: Vector2, index: int, pressed: bool) -> void:
	if pressed:
		if _joy_index == -1 and Rect2(_joy_base.position, Vector2(JOY_BASE_SIZE, JOY_BASE_SIZE)).has_point(pos):
			_joy_index = index
			_update_joy(pos)
			return
		for b in _buttons:
			if int(b["index"]) == -1 and (b["rect"] as Rect2).has_point(pos):
				b["index"] = index
				_feedback(b, true)
				if b["action"] == "pause":
					if _hud != null and _hud.has_method("toggle_pause"):
						_hud.call("toggle_pause")
				else:
					Input.action_press(b["action"])
				return
		if _cam_index == -1 and pos.x > get_viewport().get_visible_rect().size.x * 0.42:
			_cam_index = index
	else:
		if index == _joy_index:
			_joy_index = -1
			_joy_vec = Vector2.ZERO
			_joy_knob.position = _joy_center - Vector2(JOY_KNOB_SIZE, JOY_KNOB_SIZE) * 0.5
			if _player != null:
				_player.call("set_virtual_move_input", Vector2.ZERO, false)
		for b in _buttons:
			if int(b["index"]) == index:
				b["index"] = -1
				_feedback(b, false)
				if b["action"] != "pause":
					Input.action_release(b["action"])
		if index == _cam_index:
			_cam_index = -1

func _handle_drag(pos: Vector2, index: int, rel: Vector2) -> void:
	if index == _joy_index:
		_update_joy(pos)
	elif index == _cam_index and _player != null:
		_player.call("apply_virtual_camera_look", rel * camera_sensitivity)

func _update_joy(pos: Vector2) -> void:
	var v := (pos - _joy_center).limit_length(joystick_radius)
	_joy_vec = v / joystick_radius
	_joy_knob.position = _joy_center + v - Vector2(JOY_KNOB_SIZE, JOY_KNOB_SIZE) * 0.5

func _feedback(b: Dictionary, pressed: bool) -> void:
	var panel: Panel = b["panel"]
	panel.modulate = Color(1.35, 1.25, 1.2) if pressed else Color.WHITE
	panel.scale = Vector2(0.94, 0.94) if pressed else Vector2.ONE

func _process(_delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if _joy_index != -1:
		_player.call("set_virtual_move_input", Vector2(_joy_vec.x, _joy_vec.y), _joy_vec.length() > 0.85)

func button_center(action: String) -> Vector2:
	for b in _buttons:
		if b["action"] == action:
			return (b["rect"] as Rect2).get_center()
	return Vector2.ZERO

func joystick_center() -> Vector2:
	return _joy_center
