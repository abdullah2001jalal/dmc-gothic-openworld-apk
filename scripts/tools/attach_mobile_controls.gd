extends SceneTree
## Embeds ui/mobile_controls.tscn into open_world_main.tscn (owner = root).

const MAIN := "res://scenes/world/open_world_main.tscn"
const MC := "res://ui/mobile_controls.tscn"

func _init() -> void:
	var ps := ResourceLoader.load(MAIN) as PackedScene
	if ps == null:
		push_error("MAIN_MISSING")
		quit(1)
		return
	var world := ps.instantiate()
	get_root().add_child(world)
	var old := world.get_node_or_null("MobileControls")
	if old != null:
		world.remove_child(old)
		old.free()
	var mc := (ResourceLoader.load(MC) as PackedScene).instantiate()
	mc.name = "MobileControls"
	world.add_child(mc)
	mc.owner = world
	_own_all(world, world)
	var packed := PackedScene.new()
	var perr := packed.pack(world)
	var serr := ResourceSaver.save(packed, MAIN)
	print("MOBILE_CONTROLS_ATTACHED pack=", perr, " save=", serr)
	quit(0 if perr == OK and serr == OK else 1)

func _own_all(n: Node, scene_root: Node) -> void:
	for c in n.get_children():
		c.owner = scene_root
		if c.scene_file_path == "":
			_own_all(c, scene_root)
