extends SceneTree

var fails: Array = []

func _init() -> void:
	var ps := ResourceLoader.load("res://scenes/world/open_world_main.tscn") as PackedScene
	if ps == null:
		fails.append("MAIN_LOAD_FAILED")
		_finish({})
		return
	var main := ps.instantiate()
	get_root().add_child(main)
	for i in range(20):
		await process_frame
	var player := main.get_node_or_null("HunterPlayer")
	if player == null:
		fails.append("PLAYER_MISSING")
	else:
		var meshes: Array = []
		_collect(player, meshes)
		var skinned := 0
		for m in meshes:
			if (m as MeshInstance3D).skin != null:
				skinned += 1
			else:
				fails.append("PLAYER_SKIN_NULL=" + m.name)
		if skinned == 0:
			fails.append("PLAYER_NO_SKINNED_MESHES")
		if player.get("anim_player") == null:
			fails.append("PLAYER_ANIM_MISSING")
		if player.get("skeleton") == null:
			fails.append("PLAYER_SKELETON_MISSING")
	var demons := get_nodes_in_group("enemies")
	if demons.size() != 6:
		fails.append("DEMON_COUNT=" + str(demons.size()))
	var demon_skinned := 0
	for d in demons:
		var dm: Array = []
		_collect(d, dm)
		for m in dm:
			if (m as MeshInstance3D).skin != null:
				demon_skinned += 1
			else:
				fails.append("DEMON_SKIN_NULL=" + m.name)
		if d.get("anim") == null:
			fails.append("DEMON_ANIM_MISSING=" + str(d.name))
	var hud := main.get_node_or_null("GameHUD")
	if hud == null:
		fails.append("HUD_MISSING")
	var audio_ok := 0
	for n in ["sword_slash_1", "sword_slash_2", "sword_slash_heavy", "pistol_shot", "hit_impact",
			"dash_whoosh", "jump_whoosh", "footstep_stone", "demon_defeat", "daylight_city_ambience"]:
		var st := ResourceLoader.load("res://assets/audio/sfx/" + n + ".wav") as AudioStream
		if st != null:
			audio_ok += 1
		else:
			fails.append("AUDIO_MISSING=" + n)
	_finish({"player_skinned": -1, "demon_count": demons.size(), "demon_skinned": demon_skinned,
		"hud": hud != null, "audio_streams": audio_ok})

func _collect(n: Node, arr: Array) -> void:
	if n is MeshInstance3D:
		arr.append(n)
	for c in n.get_children():
		_collect(c, arr)

func _finish(d: Dictionary) -> void:
	d["status"] = "PASS" if fails.is_empty() else "FAIL"
	d["failures"] = fails
	print("=== STAGE5_AUDIT_START ===")
	print(JSON.stringify(d, "  "))
	print("=== STAGE5_AUDIT_END ===")
	await process_frame
	await process_frame
	quit(0 if fails.is_empty() else 1)
