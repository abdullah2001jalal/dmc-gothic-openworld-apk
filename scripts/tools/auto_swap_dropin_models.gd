extends SceneTree
## Scans assets/models/drop_in/<slot>/ for .glb/.gltf and swaps the active model
## inside the matching prefab. Keeps controllers, cameras, combat and AI intact.

const SLOTS := [
	{"slot": "dante", "dir": "res://assets/models/drop_in/dante/", "scene": "res://scenes/player/hunter_player.tscn", "holder": "VisualRig", "old": "DanteModel", "height": 1.84},
	{"slot": "sword", "dir": "res://assets/models/drop_in/weapons/sword/", "scene": "res://scenes/player/hunter_player.tscn", "holder": "VisualRig", "old": "", "height": 1.20},
	{"slot": "empusa", "dir": "res://assets/models/drop_in/enemies/empusa/", "scene": "res://scenes/enemies/enemy_empusa.tscn", "holder": "", "old": "DemonModel", "height": 1.85},
	{"slot": "hell_caina", "dir": "res://assets/models/drop_in/enemies/hell_caina/", "scene": "res://scenes/enemies/enemy_hell_caina.tscn", "holder": "", "old": "DemonModel", "height": 2.05},
	{"slot": "proto_angelo", "dir": "res://assets/models/drop_in/enemies/proto_angelo/", "scene": "res://scenes/enemies/enemy_proto_angelo.tscn", "holder": "", "old": "DemonModel", "height": 2.35},
]
const BONE_ALIASES := {
	"Pelvis": ["Pelvis", "Hips", "mixamorig:Hips", "Root_Hips"],
	"Spine": ["Spine", "mixamorig:Spine"],
	"Chest": ["Chest", "Spine1", "Spine2", "mixamorig:Spine1", "mixamorig:Spine2"],
	"Neck": ["Neck", "mixamorig:Neck"],
	"Head": ["Head", "mixamorig:Head"],
	"UpperArm.L": ["UpperArm.L", "LeftUpperArm", "mixamorig:LeftArm", "L_UpperArm"],
	"UpperArm.R": ["UpperArm.R", "RightUpperArm", "mixamorig:RightArm", "R_UpperArm"],
	"Forearm.L": ["Forearm.L", "LeftForeArm", "mixamorig:LeftForeArm"],
	"Forearm.R": ["Forearm.R", "RightForeArm", "mixamorig:RightForeArm"],
	"Hand.L": ["Hand.L", "LeftHand", "mixamorig:LeftHand"],
	"Hand.R": ["Hand.R", "RightHand", "mixamorig:RightHand"],
	"Thigh.L": ["Thigh.L", "LeftUpLeg", "mixamorig:LeftUpLeg"],
	"Thigh.R": ["Thigh.R", "RightUpLeg", "mixamorig:RightUpLeg"],
	"Shin.L": ["Shin.L", "LeftLeg", "mixamorig:LeftLeg"],
	"Shin.R": ["Shin.R", "RightLeg", "mixamorig:RightLeg"],
	"Foot.L": ["Foot.L", "LeftFoot", "mixamorig:LeftFoot"],
	"Foot.R": ["Foot.R", "RightFoot", "mixamorig:RightFoot"],
}

func _init() -> void:
	var changed := 0
	for cfg in SLOTS:
		changed += _process_slot(cfg)
	print("DROPIN_RESULT changed_slots=", changed)
	quit(0)

func _find_model(dir: String) -> String:
	var da := DirAccess.open(dir)
	if da == null:
		return ""
	var newest := ""
	var newest_time := -1
	da.list_dir_begin()
	var f := da.get_next()
	while f != "":
		if not da.current_is_dir() and (f.to_lower().ends_with(".glb") or f.to_lower().ends_with(".gltf")):
			var full := dir + f
			var t := FileAccess.get_modified_time(full)
			if t > newest_time:
				newest_time = t
				newest = full
		f = da.get_next()
	return newest

func _process_slot(cfg: Dictionary) -> int:
	var path := _find_model(String(cfg["dir"]))
	if path == "":
		return 0
	if not ResourceLoader.exists(path):
		print("SKIP ", cfg["slot"], " - not imported yet, run: godot --headless --import")
		return 0
	var src := ResourceLoader.load(path) as PackedScene
	if src == null:
		print("SKIP ", cfg["slot"], " - not a PackedScene: ", path)
		return 0
	var inst := src.instantiate() as Node3D
	if inst == null:
		print("SKIP ", cfg["slot"], " - no Node3D root")
		return 0
	var scene_ps := ResourceLoader.load(String(cfg["scene"])) as PackedScene
	if scene_ps == null:
		print("SKIP ", cfg["slot"], " - target scene missing")
		return 0
	var scene_root := scene_ps.instantiate()
	get_root().add_child(scene_root)
	var holder: Node = scene_root
	if String(cfg["holder"]) != "":
		holder = scene_root.get_node_or_null(String(cfg["holder"]))
	if holder == null:
		holder = scene_root
	var old_name := String(cfg["old"])
	if old_name != "" and holder.has_node(old_name):
		var old_node := holder.get_node(old_name)
		holder.remove_child(old_node)
		old_node.free()
	for c in holder.get_children():
		if str(c.name).begins_with("DropIn_"):
			holder.remove_child(c)
			c.free()

	# Normalize height and put the feet on Y = 0.
	var aabb := _model_aabb(inst)
	var scale := 1.0
	if aabb.size.y > 0.01:
		scale = float(cfg["height"]) / aabb.size.y
	var wrapper := Node3D.new()
	wrapper.name = "DropIn_" + String(cfg["slot"])
	wrapper.scale = Vector3.ONE * scale
	inst.position.y = -aabb.position.y
	wrapper.add_child(inst)
	holder.add_child(wrapper)

	var skel := _find_skeleton(inst)
	var mapping := {}
	if skel != null:
		for target in BONE_ALIASES.keys():
			for alias in BONE_ALIASES[target]:
				var idx := skel.find_bone(alias)
				if idx >= 0:
					mapping[target] = alias
					break
		print("BONE_MAP ", cfg["slot"], " ", JSON.stringify(mapping))
		var sockets := {"RightHand": "Hand.R", "LeftHand": "Hand.L", "BackHolster": "Chest"}
		for sock_name in sockets.keys():
			var target_bone: String = sockets[sock_name]
			if not mapping.has(target_bone):
				continue
			var idx2 := skel.find_bone(String(mapping[target_bone]))
			if idx2 < 0:
				continue
			var att := BoneAttachment3D.new()
			att.name = sock_name
			att.bone_name = skel.get_bone_name(idx2)
			skel.add_child(att)
	else:
		print("WARN ", cfg["slot"], " - drop-in model has no Skeleton3D (static model, no bone map)")

	_own(scene_root, scene_root)
	var out := String(cfg["scene"])
	if not FileAccess.file_exists(out + ".bak"):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(out), ProjectSettings.globalize_path(out + ".bak"))
	var packed := PackedScene.new()
	var perr := packed.pack(scene_root)
	var serr := ResourceSaver.save(packed, out)
	print("SWAPPED ", cfg["slot"], " <- ", path.get_file(), " scale=", snappedf(scale, 0.001), " pack=", perr, " save=", serr)
	get_root().remove_child(scene_root)
	scene_root.free()
	return 1

func _model_aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	var meshes: Array = []
	_collect_meshes(n, meshes)
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var t := mi.global_transform if mi.is_inside_tree() else mi.transform
		var b: AABB = t * mi.mesh.get_aabb()
		if first:
			out = b
			first = false
		else:
			out = out.merge(b)
	return out

func _collect_meshes(n: Node, arr: Array) -> void:
	if n is MeshInstance3D:
		arr.append(n)
	for c in n.get_children():
		_collect_meshes(c, arr)

func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n as Skeleton3D
	for c in n.get_children():
		var s := _find_skeleton(c)
		if s != null:
			return s
	return null

func _own(n: Node, scene_root: Node) -> void:
	for c in n.get_children():
		c.owner = scene_root
		if c.scene_file_path == "":
			_own(c, scene_root)
