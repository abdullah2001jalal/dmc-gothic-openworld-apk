extends CharacterBody3D
## Dante - AAA third-person controller with DMC combat, style meter, lock-on.

signal health_changed(current: float, max_val: float)
signal style_changed(rank: String, score: float)
signal lock_changed(target: Node3D)

const WALK_SPEED := 4.2
const RUN_SPEED := 8.2
const DASH_SPEED := 16.0
const ACCEL := 42.0
const JUMP_VEL := 7.6
const GRAVITY := 22.0
const MAX_STEP_HEIGHT := 0.45
const SPAWN := Vector3(0.0, 0.05, 14.0)
const RANK_STEPS := [[0.0, "D"], [150.0, "C"], [350.0, "B"], [600.0, "A"], [900.0, "S"], [1300.0, "SS"], [1800.0, "SSS"]]

@onready var pivot: Node3D = $CameraPivot
@onready var arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var cam: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var visual: Node3D = $VisualRig

var yaw := 0.0
var pitch := -0.14
var virtual_move := Vector2.ZERO
var virtual_sprint := false
var hp := 100.0
var max_hp := 100.0
var kills := 0
var style_score := 0.0
var style_rank := "D"
var style_timer := 0.0
var combo_step := 0
var combo_timer := 0.0
var action_lock := 0.0
var dash_timer := 0.0
var invuln := 0.0
var air_hike_used := false
var lock_target: Node3D = null
var anim_player: AnimationPlayer = null
var skeleton: Skeleton3D = null
var current_anim := ""
var shake := 0.0
var attack_serial := 0
var last_attack_kind := ""
var _hitstop_serial := 0
var _sfx: Dictionary = {}
var _sfx_players: Array = []
var _step_accum := 0.0
var _dust_tex: Texture2D = null

func _ready() -> void:
	add_to_group("hunter_player")
	collision_layer = 2
	collision_mask = 1 | 4
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.45
	floor_stop_on_slope = true
	floor_constant_speed = true
	safe_margin = 0.008
	yaw = rotation.y
	pivot.rotation.y = yaw
	arm.rotation.x = pitch
	_init_rig()
	_init_sfx()
	_init_dust()
	health_changed.emit(hp, max_hp)
	style_changed.emit(style_rank, style_score)

func _init_rig() -> void:
	skeleton = _find_skeleton(visual)
	anim_player = _find_anim_player(visual)
	if anim_player != null:
		for n in ["Idle", "Walk", "Run", "Fall"]:
			var a := anim_player.get_animation(n)
			if a != null:
				a.loop_mode = Animation.LOOP_LINEAR
		_play_anim("Idle", 0.0)
	var meshes: Array = []
	_collect_meshes(visual, meshes)
	for mi in meshes:
		mi.extra_cull_margin = 6.0
		mi.ignore_occlusion_culling = true

func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n as Skeleton3D
	for c in n.get_children():
		var s := _find_skeleton(c)
		if s != null:
			return s
	return null

func _find_anim_player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n as AnimationPlayer
	for c in n.get_children():
		var a := _find_anim_player(c)
		if a != null:
			return a
	return null

func _collect_meshes(n: Node, arr: Array) -> void:
	if n is MeshInstance3D:
		arr.append(n)
	for c in n.get_children():
		_collect_meshes(c, arr)

func _init_sfx() -> void:
	var names := {
		"slash1": "sword_slash_1", "slash2": "sword_slash_2", "slash3": "sword_slash_heavy",
		"pistol": "pistol_shot", "impact": "hit_impact", "dash": "dash_whoosh",
		"jump": "jump_whoosh", "step": "footstep_stone", "defeat": "demon_defeat",
	}
	for k in names.keys():
		_sfx[k] = ResourceLoader.load("res://assets/audio/sfx/" + names[k] + ".wav")
	for i in range(4):
		var p := AudioStreamPlayer.new()
		p.name = "Sfx%d" % i
		p.volume_db = -6.0
		add_child(p)
		_sfx_players.append(p)

func _init_dust() -> void:
	_dust_tex = ResourceLoader.load("res://assets/textures/aaa/fx_dust_soft.png") as Texture2D

func _dust_puff(pos: Vector3, amount: int = 10, smin: float = 0.18, smax: float = 0.42) -> void:
	if _dust_tex == null:
		return
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.85
	p.one_shot = true
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.22
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.5
	p.gravity = Vector3(0, 0.25, 0)
	p.damping_min = 1.5
	p.damping_max = 2.6
	p.scale_amount_min = smin
	p.scale_amount_max = smax
	p.color = Color(0.74, 0.68, 0.58, 0.38)
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.albedo_texture = _dust_tex
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 1.2
	q.material = m
	p.mesh = q
	get_parent().add_child(p)
	p.global_position = pos
	p.emitting = true
	_async_free(p, 1.3)

func _sfx_play(key: String) -> void:
	if not _sfx.has(key) or _sfx[key] == null:
		return
	for p in _sfx_players:
		var ap := p as AudioStreamPlayer
		if not ap.playing:
			ap.stream = _sfx[key]
			ap.play()
			return
	var first := _sfx_players[0] as AudioStreamPlayer
	first.stream = _sfx[key]
	first.play()

func _play_anim(name: String, blend: float = 0.14, lock: float = 0.0) -> void:
	if anim_player == null or not anim_player.has_animation(name):
		return
	if current_anim == name and anim_player.is_playing():
		return
	anim_player.play(name, blend)
	current_anim = name
	if lock > 0.0:
		action_lock = lock

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		# Never capture the mouse on mobile: touch events must stay visible.
		if event.button_index == MOUSE_BUTTON_LEFT and DisplayServer.get_name() != "headless" \
				and not OS.has_feature("mobile") and not DisplayServer.is_touchscreen_available():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and DisplayServer.get_name() != "headless":
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and event.relative.length() <= 250.0:
			apply_virtual_camera_look(event.relative)

func _physics_process(delta: float) -> void:
	action_lock = maxf(0.0, action_lock - delta)
	dash_timer = maxf(0.0, dash_timer - delta)
	invuln = maxf(0.0, invuln - delta)
	combo_timer = maxf(0.0, combo_timer - delta)
	if combo_timer <= 0.0:
		combo_step = 0
	_update_style(delta)
	if lock_target != null and (not is_instance_valid(lock_target) or bool(lock_target.get("is_dead"))):
		lock_target = null
		lock_changed.emit(null)
	if lock_target != null:
		var to: Vector3 = lock_target.global_position - global_position
		var target_yaw := atan2(-to.x, -to.z)
		yaw = lerp_angle(yaw, target_yaw, clampf(8.0 * delta, 0.0, 1.0))
		pivot.rotation.y = yaw

	var ix := Input.get_action_strength("move_right") - Input.get_action_strength("move_left") + virtual_move.x
	var iy := Input.get_action_strength("move_forward") - Input.get_action_strength("move_backward") - virtual_move.y
	var wish := Vector2(ix, iy).limit_length(1.0)
	var forward := -Vector3(cam.global_transform.basis.z.x, 0.0, cam.global_transform.basis.z.z).normalized()
	var right := Vector3(cam.global_transform.basis.x.x, 0.0, cam.global_transform.basis.x.z).normalized()
	var dir: Vector3 = right * wish.x + forward * wish.y
	var speed := RUN_SPEED if (Input.is_action_pressed("sprint") or virtual_sprint) else WALK_SPEED
	if dash_timer > 0.0:
		pass
	elif dir.length() > 0.01:
		velocity.x = lerpf(velocity.x, dir.x * speed, clampf(ACCEL * delta / maxf(1.0, speed), 0.0, 1.0))
		velocity.z = lerpf(velocity.z, dir.z * speed, clampf(ACCEL * delta / maxf(1.0, speed), 0.0, 1.0))
		if lock_target == null:
			var target_yaw2 := atan2(-dir.x, -dir.z)
			visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw2, clampf(12.0 * delta, 0.0, 1.0))
	else:
		velocity.x = lerpf(velocity.x, 0.0, clampf(18.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(18.0 * delta, 0.0, 1.0))
	if lock_target != null:
		var tl: Vector3 = lock_target.global_position - global_position
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-tl.x, -tl.z), clampf(14.0 * delta, 0.0, 1.0))
	if Input.is_action_just_pressed("jump"):
		jump()
	if Input.is_action_just_pressed("dash"):
		start_dash()
	if Input.is_action_just_pressed("attack_melee"):
		attack()
	if Input.is_action_just_pressed("attack_ranged"):
		fire_pistols()
	if Input.is_action_just_pressed("lock_on"):
		toggle_lock()
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		air_hike_used = false
	if wish.length() > 0.1 and (is_on_floor() or is_on_wall()):
		_try_step_up(dir)
	var was_floor := is_on_floor()
	var fall_speed := velocity.y
	move_and_slide()
	if not was_floor and is_on_floor() and fall_speed < -3.0:
		_dust_puff(global_position + Vector3(0, 0.05, 0), 14, 0.20, 0.50)
	_update_animation(delta)
	if global_position.y < -8.0:
		respawn()

func _update_animation(delta: float) -> void:
	if anim_player == null or action_lock > 0.0:
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	var target := "Idle"
	if not is_on_floor():
		target = "Fall"
	elif speed >= 4.8:
		target = "Run"
	elif speed >= 0.35:
		target = "Walk"
	_play_anim(target, 0.14)
	if current_anim == "Walk":
		anim_player.speed_scale = clampf(speed / WALK_SPEED, 0.65, 1.5)
	elif current_anim == "Run":
		anim_player.speed_scale = clampf(speed / RUN_SPEED, 0.7, 1.4)
	else:
		anim_player.speed_scale = 1.0
	if speed > 0.5 and is_on_floor():
		_step_accum += speed * delta
		if _step_accum > 2.2:
			_step_accum = 0.0
			_sfx_play("step")
			_dust_puff(global_position + Vector3(0, 0.05, 0), 8, 0.14, 0.30)

func _update_style(delta: float) -> void:
	if style_timer > 0.0:
		style_timer -= delta
	else:
		style_score = maxf(0.0, style_score - 85.0 * delta)
		var r := _rank_for(style_score)
		if r != style_rank:
			style_rank = r
			style_changed.emit(style_rank, style_score)

func _rank_for(score: float) -> String:
	var out := "D"
	for s in RANK_STEPS:
		if score >= float(s[0]):
			out = str(s[1])
	return out

func _add_style(amount: float) -> void:
	style_score += amount
	style_timer = 4.0
	var r := _rank_for(style_score)
	if r != style_rank:
		style_rank = r
	style_changed.emit(style_rank, style_score)

func _try_step_up(dir: Vector3) -> void:
	if not is_on_wall() or dir.length() < 0.01:
		return
	var up_motion := Vector3(0.0, MAX_STEP_HEIGHT, 0.0)
	if not test_move(global_transform, up_motion):
		return
	global_position += up_motion
	var advance := dir.normalized() * 0.45
	if not test_move(global_transform, advance):
		global_position -= up_motion
		return
	global_position += advance
	var down_motion := Vector3(0.0, -MAX_STEP_HEIGHT, 0.0)
	if test_move(global_transform, down_motion):
		global_position += down_motion

func jump() -> void:
	if is_on_floor():
		velocity.y = JUMP_VEL
		_play_anim("Jump", 0.06, 0.30)
		_sfx_play("jump")
	elif not air_hike_used:
		air_hike_used = true
		velocity.y = JUMP_VEL * 0.92
		_play_anim("AirHike", 0.06, 0.35)
		_sfx_play("jump")

func start_dash() -> void:
	if dash_timer > 0.0:
		return
	dash_timer = 0.20
	invuln = 0.28
	var fwd := -visual.global_transform.basis.z
	velocity.x = fwd.x * DASH_SPEED
	velocity.z = fwd.z * DASH_SPEED
	_play_anim("Dash", 0.05, 0.22)
	_sfx_play("dash")
	_dust_puff(global_position + Vector3(0, 0.1, 0), 18, 0.25, 0.60)

func is_invulnerable() -> bool:
	return dash_timer > 0.0 or invuln > 0.0

func face_toward(pos: Vector3) -> void:
	var d := pos - global_position
	visual.rotation.y = atan2(-d.x, -d.z)

func attack() -> void:
	if action_lock > 0.12:
		return
	var names := ["Slash_1", "Slash_2", "Slash_3"]
	var nm: String = names[combo_step % 3]
	combo_step = (combo_step + 1) % 3
	combo_timer = 0.6
	_play_anim(nm, 0.06, 0.42)
	_spawn_slash_vfx()
	if nm == "Slash_3":
		_sfx_play("slash3")
	elif nm == "Slash_2":
		_sfx_play("slash2")
	else:
		_sfx_play("slash1")
	var dmg := 26.0 if nm == "Slash_1" else (30.0 if nm == "Slash_2" else 42.0)
	var variety := 1.15 if last_attack_kind != "melee" else 1.0
	last_attack_kind = "melee"
	_add_style(110.0 * variety)
	_deal_melee_damage(dmg)

func _deal_melee_damage(dmg: float) -> void:
	var facing := -visual.global_transform.basis.z
	facing.y = 0.0
	facing = facing.normalized()
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not e.has_method("take_damage"):
			continue
		if bool(e.get("is_dead")):
			continue
		var to: Vector3 = (e as Node3D).global_position - global_position
		to.y = 0.0
		var dist := to.length()
		if dist > 3.4:
			continue
		if dist > 1.2 and facing.dot(to.normalized()) < 0.25:
			continue
		var kb := to.normalized() * 6.0 + Vector3.UP * 2.2
		var died: bool = bool(e.call("take_damage", dmg, kb))
		_hitstop(0.045)
		shake = maxf(shake, 0.30)
		_burst((e as Node3D).global_position + Vector3.UP * 1.2, Color(1.0, 0.35, 0.18))
		_damage_popup((e as Node3D).global_position + Vector3.UP * 2.2, int(dmg))
		if died:
			kills += 1
			_add_style(300.0)
			_sfx_play("defeat")

func fire_pistols() -> void:
	if action_lock > 0.12:
		return
	_play_anim("Pistol_Fire", 0.05, 0.26)
	_sfx_play("pistol")
	_muzzle_flash()
	var variety := 1.15 if last_attack_kind != "ranged" else 1.0
	last_attack_kind = "ranged"
	_add_style(45.0 * variety)
	var from := cam.global_position
	var to := from + -cam.global_transform.basis.z * 45.0
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 4)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		var col = hit["collider"]
		if col != null and col.has_method("take_damage"):
			var died: bool = bool(col.call("take_damage", 14.0, (hit["position"] - from).normalized() * 3.0))
			_hitstop(0.02)
			shake = maxf(shake, 0.12)
			_burst(hit["position"], Color(1.0, 0.8, 0.3))
			_damage_popup(hit["position"] + Vector3.UP * 0.8, 14)
			if died:
				kills += 1
				_add_style(250.0)
				_sfx_play("defeat")

func toggle_lock() -> void:
	if lock_target != null and is_instance_valid(lock_target) and not bool(lock_target.get("is_dead")):
		lock_target = null
		lock_changed.emit(null)
		return
	var best: Node3D = null
	var best_d := 18.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or bool(e.get("is_dead")):
			continue
		var d: float = (e as Node3D).global_position.distance_to(global_position)
		if d < best_d:
			best = e as Node3D
			best_d = d
	lock_target = best
	lock_changed.emit(best)

func take_damage(amount: float, knockback: Vector3) -> void:
	if is_invulnerable():
		return
	hp = maxf(0.0, hp - amount)
	invuln = 0.8
	velocity += knockback
	_play_anim("HitReact", 0.05, 0.45)
	shake = maxf(shake, 0.45)
	health_changed.emit(hp, max_hp)
	if hp <= 0.0:
		respawn()

func respawn() -> void:
	hp = max_hp
	global_position = SPAWN
	velocity = Vector3.ZERO
	_play_anim("Idle", 0.1)
	health_changed.emit(hp, max_hp)

func add_health(amount: float) -> void:
	hp = minf(max_hp, hp + amount)
	health_changed.emit(hp, max_hp)

func set_virtual_move_input(move_vec: Vector2, force_sprint: bool = false) -> void:
	virtual_move = move_vec.limit_length(1.0)
	virtual_sprint = force_sprint

func apply_virtual_camera_look(delta_px: Vector2) -> void:
	if delta_px.length() > 250.0:
		return
	yaw -= delta_px.x * 0.0022
	pitch = clampf(pitch - delta_px.y * 0.0022, deg_to_rad(-55.0), deg_to_rad(35.0))
	pivot.rotation.y = yaw
	arm.rotation.x = pitch

func trigger_virtual_action(action_name: String, pressed: bool) -> void:
	if not pressed:
		return
	match action_name:
		"attack_melee":
			attack()
		"attack_ranged":
			fire_pistols()
		"jump":
			jump()
		"dash":
			start_dash()
		"lock_on":
			toggle_lock()

# ------------------------------------------------------------------ VFX
func _hitstop(duration: float) -> void:
	_hitstop_serial += 1
	var serial := _hitstop_serial
	Engine.time_scale = 0.06
	await get_tree().create_timer(duration, true, false, true).timeout
	if serial == _hitstop_serial:
		Engine.time_scale = 1.0

func _spawn_slash_vfx() -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _ring_arc_mesh(1.35, 0.55, -70.0, 70.0, 18)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.0, 0.55, 0.6, 0.9)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.25, 0.3)
	m.emission_energy_multiplier = 2.2
	mi.material_override = m
	mi.position = Vector3(0.0, 1.15, -0.9)
	visual.add_child(mi)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(1.5, 1.5, 1.5), 0.16)
	tw.parallel().tween_property(m, "albedo_color", Color(1.0, 0.6, 0.7, 0.0), 0.18)
	tw.tween_callback(mi.queue_free)

func _ring_arc_mesh(radius: float, width: float, from_deg: float, to_deg: float, segs: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var a := deg_to_rad(lerpf(from_deg, to_deg, t))
		var taper := sin(t * PI)
		var r0 := radius - width * 0.5 * taper
		var r1 := radius + width * 0.5 * taper
		verts.append(Vector3(cos(a) * r0, 0, sin(a) * r0))
		verts.append(Vector3(cos(a) * r1, 0, sin(a) * r1))
	for i in range(segs):
		var b := i * 2
		indices.append_array([b, b + 1, b + 3, b, b + 3, b + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh

func _muzzle_flash() -> void:
	var f := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.07
	sm.height = 0.14
	f.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.85, 0.4)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.7, 0.2)
	m.emission_energy_multiplier = 4.0
	f.material_override = m
	f.position = Vector3(0.45, 1.05, -0.6)
	visual.add_child(f)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.8, 0.4)
	light.light_energy = 3.0
	light.omni_range = 3.0
	f.add_child(light)
	var tw := f.create_tween()
	tw.tween_interval(0.05)
	tw.tween_callback(f.queue_free)

func _burst(pos: Vector3, color: Color) -> void:
	var p := CPUParticles3D.new()
	p.amount = 14
	p.lifetime = 0.35
	p.one_shot = true
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.15
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.5
	p.gravity = Vector3(0, -9, 0)
	p.scale_amount_min = 0.03
	p.scale_amount_max = 0.08
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	p.mesh = q
	get_parent().add_child(p)
	p.global_position = pos
	p.emitting = true
	_async_free(p, 0.8)

func _damage_popup(pos: Vector3, amount: int) -> void:
	var l := Label3D.new()
	l.text = "-" + str(amount)
	l.font_size = 64
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = Color(1.0, 0.85, 0.4)
	l.outline_size = 12
	get_parent().add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y + 1.2, 0.5)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)

func _async_free(n: Node, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	if is_instance_valid(n):
		n.queue_free()

func _process(delta: float) -> void:
	if shake > 0.0:
		shake = maxf(0.0, shake - delta * 2.2)
		cam.h_offset = randf_range(-1.0, 1.0) * shake * 0.06
		cam.v_offset = randf_range(-1.0, 1.0) * shake * 0.06
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
