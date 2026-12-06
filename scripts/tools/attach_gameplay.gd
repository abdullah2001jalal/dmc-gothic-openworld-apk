extends SceneTree
## Stage 5: builds hunter_player.tscn, gothic_demon_enemy.tscn, game_hud.tscn
## and attaches them to open_world_main.tscn (owner = root on every saved node).

const DANTE_GLB := "res://assets/models/characters/dante_hunter.glb"
const DEMON_GLB := "res://assets/models/characters/gothic_demon.glb"
const MAIN := "res://scenes/world/open_world_main.tscn"
const SPAWN := Vector3(0.0, 0.05, 14.0)

func _init() -> void:
	_build_player_scene()
	_build_demon_scene()
	_build_hud_scene()
	_attach()
	quit(0)

func _own_direct(n: Node, scene_root: Node) -> void:
	for c in n.get_children():
		c.owner = scene_root
		if c.scene_file_path == "":
			_own_direct(c, scene_root)

func _save(node: Node, path: String, tag: String) -> void:
	_own_direct(node, node)
	var packed := PackedScene.new()
	var perr := packed.pack(node)
	var serr := ResourceSaver.save(packed, path)
	print(tag, " pack=", perr, " save=", serr)

func _build_player_scene() -> void:
	var player := CharacterBody3D.new()
	player.name = "HunterPlayer"
	player.set_script(ResourceLoader.load("res://scripts/player/hunter_controller.gd") as Script)
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	col.shape = cap
	col.position = Vector3(0, 0.9, 0)
	player.add_child(col)
	var rig := Node3D.new()
	rig.name = "VisualRig"
	player.add_child(rig)
	var model := (ResourceLoader.load(DANTE_GLB) as PackedScene).instantiate() as Node3D
	model.name = "DanteModel"
	rig.add_child(model)
	var pivot := Node3D.new()
	pivot.name = "CameraPivot"
	pivot.position = Vector3(0, 1.55, 0)
	player.add_child(pivot)
	var arm := SpringArm3D.new()
	arm.name = "SpringArm3D"
	arm.spring_length = 4.6
	arm.margin = 0.2
	arm.collision_mask = 1
	arm.rotation_degrees.x = -8.0
	pivot.add_child(arm)
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.current = true
	cam.fov = 65.0
	cam.near = 0.1
	cam.far = 500.0
	arm.add_child(cam)
	_save(player, "res://scenes/player/hunter_player.tscn", "PLAYER_SCENE")

func _build_demon_scene() -> void:
	var demon := CharacterBody3D.new()
	demon.name = "GothicDemonEnemy"
	demon.set_script(ResourceLoader.load("res://scripts/enemies/demon_enemy_ai.gd") as Script)
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 2.05
	col.shape = cap
	col.position = Vector3(0, 1.025, 0)
	demon.add_child(col)
	var model := (ResourceLoader.load(DEMON_GLB) as PackedScene).instantiate() as Node3D
	model.name = "DemonModel"
	demon.add_child(model)
	_save(demon, "res://scenes/enemies/gothic_demon_enemy.tscn", "DEMON_SCENE")

func _build_hud_scene() -> void:
	var hud := CanvasLayer.new()
	hud.name = "GameHUD"
	hud.set_script(ResourceLoader.load("res://scripts/ui/game_hud.gd") as Script)
	_save(hud, "res://scenes/ui/game_hud.tscn", "HUD_SCENE")

func _attach() -> void:
	var ps := ResourceLoader.load(MAIN) as PackedScene
	if ps == null:
		push_error("MAIN_MISSING")
		return
	var world := ps.instantiate()
	get_root().add_child(world)
	for c in world.get_children():
		if c.name == "HunterPlayer" or c.name == "GameHUD" or str(c.name).begins_with("Demon_"):
			world.remove_child(c)
			c.free()
	var player := (ResourceLoader.load("res://scenes/player/hunter_player.tscn") as PackedScene).instantiate() as Node3D
	player.position = SPAWN
	world.add_child(player)
	player.owner = world
	var demon_ps := ResourceLoader.load("res://scenes/enemies/gothic_demon_enemy.tscn") as PackedScene
	var spots := [Vector3(28, 0.05, 5), Vector3(24, 0.05, -6), Vector3(-28, 0.05, -5),
		Vector3(-24, 0.05, 6), Vector3(2, 0.05, -20), Vector3(-3, 0.05, -16)]
	for i in range(spots.size()):
		var d := demon_ps.instantiate() as Node3D
		d.name = "Demon_%d" % i
		d.position = spots[i]
		world.add_child(d)
		d.owner = world
	var hud := (ResourceLoader.load("res://scenes/ui/game_hud.tscn") as PackedScene).instantiate()
	world.add_child(hud)
	hud.owner = world
	_own_all(world, world)
	var packed := PackedScene.new()
	var perr := packed.pack(world)
	var serr := ResourceSaver.save(packed, MAIN)
	print("GAMEPLAY_ATTACHED pack=", perr, " save=", serr, " demons=", spots.size())

func _own_all(n: Node, scene_root: Node) -> void:
	for c in n.get_children():
		c.owner = scene_root
		if c.scene_file_path == "":
			_own_all(c, scene_root)
