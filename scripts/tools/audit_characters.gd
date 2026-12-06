extends SceneTree

var fails: Array = []

func _init() -> void:
	var dante := _audit("res://assets/models/characters/dante_hunter.glb",
		["Root", "Pelvis", "Spine", "Spine1", "Chest", "Neck", "Head", "Shoulder.L", "Shoulder.R",
		 "UpperArm.L", "UpperArm.R", "Forearm.L", "Forearm.R", "Hand.L", "Hand.R", "Thigh.L", "Thigh.R",
		 "Shin.L", "Shin.R", "Foot.L", "Foot.R", "Toe.L", "Toe.R", "CoatTail.L", "CoatTail.R",
		 "CoatTail.Back", "WeaponSocket.R", "PistolSocket.R", "PistolSocket.L"],
		["Idle", "Walk", "Run", "Jump", "AirHike", "Fall", "Dash", "Slash_1", "Slash_2", "Slash_3",
		 "Aerial_Slash", "Pistol_Fire", "HitReact"])
	var demon := _audit("res://assets/models/characters/gothic_demon.glb",
		["Root", "Pelvis", "Spine", "Chest", "Neck", "Head", "UpperArm.L", "UpperArm.R",
		 "Forearm.L", "Forearm.R", "Thigh.L", "Thigh.R", "Shin.L", "Shin.R", "Foot.L", "Foot.R",
		 "Cape.L", "Cape.R", "Cape.Back", "WeaponSocket.R"],
		["Idle", "Walk", "Run", "Attack", "HitReact", "Death"])
	var payload := {"dante": dante, "demon": demon, "failures": fails,
		"status": "PASS" if fails.is_empty() else "FAIL"}
	print("=== CHARACTER_AUDIT_START ===")
	print(JSON.stringify(payload, "  "))
	print("=== CHARACTER_AUDIT_END ===")
	quit(0 if fails.is_empty() else 1)

func _audit(path: String, required_bones: Array, required_anims: Array) -> Dictionary:
	var ps := ResourceLoader.load(path) as PackedScene
	if ps == null:
		fails.append("LOAD_FAILED:" + path)
		return {"status": "FAIL"}
	var root := ps.instantiate()
	get_root().add_child(root)
	var skel: Skeleton3D = null
	var ap: AnimationPlayer = null
	var meshes: Array = []
	_collect(root, meshes)
	for m in meshes:
		var mi := m as MeshInstance3D
		if skel == null and mi.skeleton != NodePath(""):
			skel = mi.get_node_or_null(mi.skeleton) as Skeleton3D
	var node_list: Array = []
	_all(root, node_list)
	for n in node_list:
		if n is AnimationPlayer:
			ap = n as AnimationPlayer
			break
	if skel == null:
		fails.append("SKELETON_MISSING:" + path)
	else:
		for b in required_bones:
			if skel.find_bone(b) < 0:
				fails.append("BONE_MISSING:" + path.get_file() + ":" + b)
	var anims: Array = []
	if ap == null:
		fails.append("ANIM_PLAYER_MISSING:" + path)
	else:
		anims = ap.get_animation_list()
		for a in required_anims:
			if not ap.has_animation(a):
				fails.append("ANIM_MISSING:" + path.get_file() + ":" + a)
	var skinned := 0
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi.skin == null:
			fails.append("SKIN_NULL:" + mi.name)
			continue
		skinned += 1
		for s in range(mi.mesh.get_surface_count()):
			var arr: Array = mi.mesh.surface_get_arrays(s)
			if arr[Mesh.ARRAY_BONES].size() == 0 or arr[Mesh.ARRAY_WEIGHTS].size() == 0:
				fails.append("WEIGHTS_EMPTY:" + mi.name)
	return {"bones": -1 if skel == null else skel.get_bone_count(), "animations": anims.size(),
		"anim_names": anims, "meshes": meshes.size(), "skinned": skinned,
		"status": "OK"}

func _collect(n: Node, arr: Array) -> void:
	if n is MeshInstance3D:
		arr.append(n)
	for c in n.get_children():
		_collect(c, arr)

func _all(n: Node, arr: Array) -> void:
	arr.append(n)
	for c in n.get_children():
		_all(c, arr)
