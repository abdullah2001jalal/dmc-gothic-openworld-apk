extends SceneTree

func _init() -> void:
	var ps := ResourceLoader.load("res://scenes/world/open_world_main.tscn") as PackedScene
	var main := ps.instantiate()
	get_root().add_child(main)
	for i in range(16):
		var p := main.get_node_or_null("HunterPlayer") as CharacterBody3D
		if p != null:
			print(i, " POS=", p.global_position, " VEL=", p.velocity, " DASH=", p.get("dash_timer"),
				" LOCK=", p.get("action_lock"), " FLOOR=", p.is_on_floor())
		await process_frame
	quit(0)
