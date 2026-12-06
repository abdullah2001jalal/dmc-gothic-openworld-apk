extends SceneTree
## Builds the 3 distinct demon enemy prefabs from the character GLBs.

const DIR := "res://assets/models/characters/"
const AI := "res://scripts/enemies/demon_enemy_ai.gd"
const OUT := "res://scenes/enemies/"

func _init() -> void:
	var defs := [
		{"name": "enemy_empusa", "glb": "demon_empusa.glb", "kind": "empusa", "hp": 70.0,
			"speed": 6.2, "dmg": 8.0, "range": 2.6, "radius": 0.38, "height": 1.85,
			"aggro": 18.0, "cd": 1.2, "base": 1.85},
		{"name": "enemy_hell_caina", "glb": "gothic_demon.glb", "kind": "hell_caina", "hp": 120.0,
			"speed": 4.8, "dmg": 12.0, "range": 3.2, "radius": 0.45, "height": 2.05,
			"aggro": 16.0, "cd": 1.6, "base": 2.05},
		{"name": "enemy_proto_angelo", "glb": "demon_proto_angelo.glb", "kind": "proto_angelo", "hp": 260.0,
			"speed": 3.4, "dmg": 20.0, "range": 3.8, "radius": 0.55, "height": 2.35,
			"aggro": 14.0, "cd": 2.2, "base": 2.35},
	]
	for d in defs:
		if not ResourceLoader.exists(DIR + d["glb"]):
			d["glb"] = "gothic_demon.glb"
			d["scale"] = float(d["height"]) / 2.05
			print("FALLBACK_GLB ", d["name"], " -> gothic_demon.glb")
		else:
			d["scale"] = float(d["height"]) / float(d["base"])
		_build(d)
	quit(0)

func _build(d: Dictionary) -> void:
	var body := CharacterBody3D.new()
	body.name = String(d["name"])
	body.set_script(ResourceLoader.load(AI) as Script)
	body.set("enemy_kind", d["kind"])
	body.set("max_hp", d["hp"])
	body.set("run_speed", d["speed"])
	body.set("walk_speed", float(d["speed"]) * 0.42)
	body.set("attack_damage", d["dmg"])
	body.set("attack_range", d["range"])
	body.set("aggro_range", d["aggro"])
	body.set("attack_cooldown", d["cd"])
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap := CapsuleShape3D.new()
	cap.radius = d["radius"]
	cap.height = d["height"]
	col.shape = cap
	col.position = Vector3(0, float(d["height"]) * 0.5, 0)
	body.add_child(col)
	var ps := ResourceLoader.load(DIR + String(d["glb"])) as PackedScene
	if ps != null:
		var model := ps.instantiate() as Node3D
		model.name = "DemonModel"
		model.scale = Vector3.ONE * float(d["scale"])
		body.add_child(model)
	_own(body, body)
	var packed := PackedScene.new()
	var perr := packed.pack(body)
	var serr := ResourceSaver.save(packed, OUT + String(d["name"]) + ".tscn")
	print("ENEMY_SCENE ", d["name"], " glb=", d["glb"], " hp=", d["hp"], " speed=", d["speed"], " pack=", perr, " save=", serr)

func _own(n: Node, scene_root: Node) -> void:
	for c in n.get_children():
		c.owner = scene_root
		if c.scene_file_path == "":
			_own(c, scene_root)
