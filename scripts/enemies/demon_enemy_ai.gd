extends CharacterBody3D
## Gothic Demon shadow knight - patrol / chase / attack / hitstun / death.

enum State { PATROL, CHASE, ATTACK, HITSTUN, DEATH }

const GRAVITY := 22.0

@export var enemy_kind := "hell_caina"
@export var aggro_range := 16.0
@export var attack_range := 3.2
@export var walk_speed := 2.0
@export var run_speed := 4.8
@export var attack_damage := 12.0
@export var attack_cooldown := 1.6
@export var max_hp := 120.0

var state: State = State.PATROL
var hp := 120.0
var is_dead := false
var home := Vector3.ZERO
var player: Node3D = null
var anim: AnimationPlayer = null
var attack_cd := 0.0
var state_time := 0.0
var patrol_target := Vector3.ZERO
var patrol_wait := 0.0
var strike_done := false
var respawn_timer := 0.0
var _fading := false

func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 2
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.45
	hp = max_hp
	home = global_position
	patrol_target = home
	anim = _find_anim(self)
	if anim != null:
		for n in ["Idle", "Walk", "Run"]:
			var a := anim.get_animation(n)
			if a != null:
				a.loop_mode = Animation.LOOP_LINEAR
		_play("Idle", 0.0)
	var meshes: Array = []
	_collect_meshes(self, meshes)
	for mi in meshes:
		mi.extra_cull_margin = 6.0
		mi.ignore_occlusion_culling = true

func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n as AnimationPlayer
	for c in n.get_children():
		var a := _find_anim(c)
		if a != null:
			return a
	return null

func _collect_meshes(n: Node, arr: Array) -> void:
	if n is MeshInstance3D:
		arr.append(n)
	for c in n.get_children():
		_collect_meshes(c, arr)

func _play(name: String, blend: float = 0.12) -> void:
	if anim == null or not anim.has_animation(name):
		return
	anim.play(name, blend)

func _find_player() -> Node3D:
	if player != null and is_instance_valid(player):
		return player
	return get_tree().get_first_node_in_group("hunter_player") as Node3D

func _physics_process(delta: float) -> void:
	attack_cd = maxf(0.0, attack_cd - delta)
	state_time += delta
	if is_dead:
		respawn_timer -= delta
		if respawn_timer <= 0.0:
			_respawn()
		_apply_gravity(delta)
		return
	player = _find_player()
	var dist := 999.0
	var to := Vector3.ZERO
	if player != null:
		to = player.global_position - global_position
		to.y = 0.0
		dist = to.length()
	match state:
		State.PATROL:
			patrol_wait -= delta
			if patrol_wait <= 0.0:
				var a := randf() * TAU
				patrol_target = home + Vector3(cos(a), 0.0, sin(a)) * randf_range(1.5, 5.0)
				patrol_wait = randf_range(2.5, 5.0)
			_move_toward(patrol_target, walk_speed, delta)
			if dist < aggro_range:
				state = State.CHASE
				state_time = 0.0
				_play("Run", 0.15)
		State.CHASE:
			if dist > aggro_range * 1.4:
				state = State.PATROL
				_play("Walk", 0.2)
			else:
				_move_toward(player.global_position, run_speed, delta)
				_face(to, delta)
				if dist < attack_range and attack_cd <= 0.0:
					_start_attack()
		State.ATTACK:
			velocity.x = lerpf(velocity.x, 0.0, clampf(8.0 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(8.0 * delta, 0.0, 1.0))
			_face(to, delta * 0.4)
			if not strike_done and state_time >= 0.42:
				strike_done = true
				if dist < attack_range + 0.6 and player != null and player.has_method("take_damage"):
					player.call("take_damage", attack_damage, to.normalized() * 5.0 + Vector3.UP * 1.5)
			if state_time >= 1.05:
				state = State.CHASE
				state_time = 0.0
				attack_cd = attack_cooldown
				_play("Run", 0.15)
		State.HITSTUN:
			velocity.x = lerpf(velocity.x, 0.0, clampf(6.0 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(6.0 * delta, 0.0, 1.0))
			if state_time >= 0.42:
				state = State.CHASE
				state_time = 0.0
				_play("Run", 0.15)
	_apply_gravity(delta)
	move_and_slide()
	if state != State.ATTACK and state != State.HITSTUN and not is_dead:
		var spd := Vector2(velocity.x, velocity.z).length()
		if state == State.PATROL and spd > 0.2:
			_play("Walk", 0.2)
		elif state == State.CHASE and spd > 1.0:
			_play("Run", 0.2)

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

func _move_toward(target: Vector3, speed: float, delta: float) -> void:
	var d := target - global_position
	d.y = 0.0
	if d.length() < 0.3:
		velocity.x = lerpf(velocity.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		return
	var dir := d.normalized()
	velocity.x = lerpf(velocity.x, dir.x * speed, clampf(10.0 * delta, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, dir.z * speed, clampf(10.0 * delta, 0.0, 1.0))
	_face(d, delta)

func _face(to: Vector3, delta: float) -> void:
	if to.length() < 0.01:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), clampf(9.0 * delta, 0.0, 1.0))

func _start_attack() -> void:
	state = State.ATTACK
	state_time = 0.0
	strike_done = false
	_play("Attack", 0.08)
	attack_cd = attack_cooldown

func take_damage(amount: float, knockback: Vector3) -> bool:
	if is_dead:
		return false
	hp = maxf(0.0, hp - amount)
	velocity += knockback
	if hp <= 0.0:
		_die()
		return true
	state = State.HITSTUN
	state_time = 0.0
	_play("HitReact", 0.05)
	return false

func _die() -> void:
	is_dead = true
	hp = 0.0
	state = State.DEATH
	_play("Death", 0.1)
	velocity = Vector3.ZERO
	for c in get_children():
		if c is CollisionShape3D:
			(c as CollisionShape3D).disabled = true
	respawn_timer = 8.0
	_fade_later()

func _fade_later() -> void:
	await get_tree().create_timer(2.4).timeout
	if is_instance_valid(self) and is_dead:
		visible = false

func _respawn() -> void:
	is_dead = false
	hp = max_hp
	global_position = home
	velocity = Vector3.ZERO
	visible = true
	for c in get_children():
		if c is CollisionShape3D:
			(c as CollisionShape3D).disabled = false
	state = State.PATROL
	state_time = 0.0
	_play("Idle", 0.1)

func get_hp_ratio() -> float:
	return clampf(hp / max_hp, 0.0, 1.0)
