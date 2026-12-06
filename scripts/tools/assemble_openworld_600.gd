extends SceneTree
## PART B: assembles a true seamless 600m x 600m open world into open_world_main.tscn.
## Keeps the balanced daylight environment, rich PBR shaders and atmospheric dust.

const AAA := "res://assets/models/architecture_aaa/"
const TEX := "res://assets/textures/aaa/"
const MAIN := "res://scenes/world/open_world_main.tscn"
const SPAWN := Vector3(0.0, 0.05, 14.0)
const ENEMY_SCENES := ["res://scenes/enemies/enemy_empusa.tscn",
	"res://scenes/enemies/enemy_hell_caina.tscn", "res://scenes/enemies/enemy_proto_angelo.tscn"]

var world_root: Node3D
var city: Node3D
var props: Node3D
var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.seed = 20261207
	world_root = Node3D.new()
	world_root.name = "OpenWorldMain"
	_build_ground()
	_build_medallion()
	_build_landmarks()
	_build_city_blocks()
	_build_outskirts()
	_build_props()
	_build_environment()
	_build_dust()
	_build_player()
	_build_enemies()
	_build_hud()
	_own_all(world_root, world_root)
	var packed := PackedScene.new()
	var perr := packed.pack(world_root)
	var serr := ResourceSaver.save(packed, MAIN)
	var meshes: Array = []
	_collect_meshes(world_root, meshes)
	print("OPENWORLD_SAVED pack=", perr, " save=", serr, " meshes=", meshes.size())
	quit(0 if perr == OK and serr == OK else 1)

# ------------------------------------------------------------------ ground
func _build_ground() -> void:
	var g := Node3D.new()
	g.name = "Ground"
	world_root.add_child(g)
	g.owner = world_root
	g.set_script(ResourceLoader.load("res://scripts/world/aaa_ground_materials.gd") as Script)
	var mat := ShaderMaterial.new()
	mat.shader = ResourceLoader.load("res://shaders/aaa_cobble_ground.gdshader") as Shader
	mat.set_shader_parameter("cobble_albedo", _tex("cobble_street_albedo"))
	mat.set_shader_parameter("cobble_normal", _tex("cobble_street_normal"))
	mat.set_shader_parameter("cobble_roughness", _tex("cobble_street_roughness"))
	mat.set_shader_parameter("cobble_ao", _tex("cobble_street_ao"))
	mat.set_shader_parameter("plaza_albedo", _tex("plaza_flagstone_albedo"))
	mat.set_shader_parameter("plaza_normal", _tex("plaza_flagstone_normal"))
	mat.set_shader_parameter("plaza_roughness", _tex("plaza_flagstone_roughness"))
	mat.set_shader_parameter("plaza_radius", 26.0)
	mat.set_shader_parameter("cathedral_center", Vector2(0.0, -190.0))
	mat.set_shader_parameter("cathedral_radius", 46.0)
	mat.set_shader_parameter("outskirts_begin", 125.0)
	mat.set_shader_parameter("outskirts_end", 245.0)
	# Esplanade mosaic is centered on the spawn square.
	var mi := MeshInstance3D.new()
	mi.name = "CobbleGroundMesh"
	var pm := PlaneMesh.new()
	pm.size = Vector2(600, 600)
	mi.mesh = pm
	mi.material_override = mat
	mi.extra_cull_margin = 8.0
	g.add_child(mi)
	mi.owner = world_root
	var body := StaticBody3D.new()
	body.name = "FlatGroundBody"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.name = "FlatGroundShape"
	var box := BoxShape3D.new()
	box.size = Vector3(600.0, 0.4, 600.0)
	cs.shape = box
	cs.position = Vector3(0.0, -0.2, 0.0)
	body.add_child(cs)
	g.add_child(body)
	body.owner = world_root
	cs.owner = world_root

func _tex(n: String) -> Texture2D:
	return ResourceLoader.load(TEX + n + ".png") as Texture2D

# ------------------------------------------------------------------ esplanade medallion
func _build_medallion() -> void:
	var holder := Node3D.new()
	holder.name = "EsplanadeMedallion"
	holder.position = Vector3(0, 0, 14)
	world_root.get_node("Ground").add_child(holder)
	holder.owner = world_root
	var obsidian := _simple_mat(Color(0.07, 0.07, 0.09), 0.35, 0.15)
	var bronze := _simple_mat(Color(0.45, 0.32, 0.14), 0.32, 0.75)
	var crimson := _simple_mat(Color(0.38, 0.10, 0.11), 0.7, 0.05)
	_flat_ring(holder, "RingOuter", 15.6, 16.0, 0.012, bronze, 96)
	_flat_ring(holder, "RingMid", 10.0, 10.35, 0.012, crimson, 96)
	_flat_ring(holder, "RingInner", 6.6, 6.95, 0.014, bronze, 96)
	_flat_ring(holder, "RingCore", 3.2, 3.45, 0.014, obsidian, 64)
	for i in range(8):
		var a0 := TAU * float(i) / 8.0 - 0.055
		var a1 := TAU * float(i) / 8.0 + 0.055
		_flat_wedge(holder, "Compass_%d" % i, 4.0, 14.5, a0, a1, 0.012,
			bronze if i % 2 == 0 else crimson)

func _simple_mat(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _flat_ring(parent: Node3D, node_name: String, r0: float, r1: float, y: float, mat: Material, segs: int) -> void:
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in range(segs + 1):
		var a := TAU * float(i) / float(segs)
		verts.append(Vector3(cos(a) * r0, y, sin(a) * r0))
		verts.append(Vector3(cos(a) * r1, y, sin(a) * r1))
	for i in range(segs):
		var b := i * 2
		idx.append_array([b, b + 1, b + 3, b, b + 3, b + 2])
	_add_flat(parent, node_name, verts, idx, mat)

func _flat_wedge(parent: Node3D, node_name: String, r0: float, r1: float, a0: float, a1: float, y: float, mat: Material) -> void:
	var verts := PackedVector3Array([
		Vector3(cos(a0) * r0, y, sin(a0) * r0), Vector3(cos(a1) * r0, y, sin(a1) * r0),
		Vector3(cos(a1) * r1, y, sin(a1) * r1), Vector3(cos(a0) * r1, y, sin(a0) * r1)])
	var idx := PackedInt32Array([0, 1, 2, 0, 2, 3])
	_add_flat(parent, node_name, verts, idx, mat)

func _add_flat(parent: Node3D, node_name: String, verts: PackedVector3Array, idx: PackedInt32Array, mat: Material) -> void:
	var mesh := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_INDEX] = idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	mi.owner = world_root

# ------------------------------------------------------------------ landmarks
func _build_landmarks() -> void:
	city = Node3D.new()
	city.name = "City"
	city.set_script(ResourceLoader.load("res://scripts/world/aaa_city_materials.gd") as Script)
	world_root.add_child(city)
	city.owner = world_root

	# Centerpiece fountain offset front-left, leaving the north sightline open.
	_place("aaa_plaza_fountain_hero", "PlazaFountain", Vector3(-22, 0, -2), 0.0, 1.0, Vector3.ZERO)
	_add_cylinder_collider("FountainCol", Vector3(-22, 0, -2), 4.4, 2.2)

	# Grand Cathedral as the northern terminus of the 28 m boulevard.
	_place("aaa_grand_cathedral", "GrandCathedral", Vector3(0, 0, -190), 0.0, 1.1, Vector3(34.0, 26.0, 28.0))

	# Four monumental gateways at the esplanade exits.
	_gate("NorthGate", Vector3(0, 0, -42), 0.0)
	_gate("SouthGate", Vector3(0, 0, 42), 180.0)
	_gate("EastGate", Vector3(42, 0, 0), 90.0)
	_gate("WestGate", Vector3(-42, 0, 0), 270.0)

	# Ruined gothic viaduct approaching the cathedral overlook.
	var xs := [-52.0, -26.0, 0.0, 26.0, 52.0]
	var sinks := [0.0, -1.6, 0.0, -2.2, 0.0]
	for i in range(xs.size()):
		_place("aaa_bridge_arch_gate", "Viaduct_%d" % i, Vector3(xs[i], sinks[i], -168.0),
			float((i % 2) * 6 - 3), 1.0, Vector3.ZERO)

func _gate(node_name: String, pos: Vector3, yaw: float) -> void:
	_place("aaa_bridge_arch_gate", node_name, pos, yaw, 1.0, Vector3.ZERO)
	var basis := Basis(Vector3.UP, deg_to_rad(yaw))
	for s in [-1, 1]:
		var off: Vector3 = basis * Vector3(s * 7.2, 0, 0)
		_add_box_collider(node_name + "_Pier_%d" % s, pos + off, Vector3(3.4, 16.0, 7.2), yaw)

# ------------------------------------------------------------------ city blocks
func _build_city_blocks() -> void:
	_ring(78.0, [30.0, 60.0, 120.0, 150.0, 210.0, 240.0, 300.0, 330.0], 1.0)
	_ring(150.0, [20.0, 70.0, 110.0, 160.0, 200.0, 250.0, 290.0, 340.0], 1.02)
	_ring(210.0, [30.0, 80.0, 100.0, 140.0, 220.0, 260.0, 280.0, 320.0], 0.98)
	for i in range(4):
		var a := deg_to_rad(45.0 + i * 90.0)
		_place("aaa_corner_turret_manor", "CornerTurret_%d" % i,
			Vector3(cos(a) * 100.0, 0, sin(a) * 100.0), 45.0 + i * 90.0, 1.0, Vector3(13, 24, 13))
		_place("aaa_corner_turret_manor", "OuterTurret_%d" % i,
			Vector3(cos(a) * 170.0, 0, sin(a) * 170.0), 45.0 + i * 90.0, 1.02, Vector3(13, 24, 13))
	var arc := [30.0, 120.0, 210.0, 300.0]
	for i in range(arc.size()):
		var a := deg_to_rad(arc[i])
		_place("aaa_gothic_arcade_wing", "Arcade_%d" % i,
			Vector3(cos(a) * 112.0, 0, sin(a) * 112.0), arc[i] + 90.0, 1.0, Vector3(17.5, 14.0, 6.0))
	# Boulevard flanks - wide 28 m avenues stay completely clear.
	for z in [-70.0, -110.0]:
		_place("aaa_townhouse_gabled", "NB_E_%d" % int(z), Vector3(27, 0, z), 90.0, 1.0, Vector3(10.5, 18, 11.5))
		_place("aaa_townhouse_mansard", "NB_W_%d" % int(z), Vector3(-27, 0, z), 270.0, 1.0, Vector3(12.5, 19, 11.5))
	for z in [70.0, 110.0]:
		_place("aaa_townhouse_mansard", "SB_E_%d" % int(z), Vector3(27, 0, z), 90.0, 1.0, Vector3(12.5, 19, 11.5))
		_place("aaa_townhouse_gabled", "SB_W_%d" % int(z), Vector3(-27, 0, z), 270.0, 1.0, Vector3(10.5, 18, 11.5))
	for x in [70.0, 110.0]:
		_place("aaa_townhouse_gabled", "EB_N_%d" % int(x), Vector3(x, 0, -27), 180.0, 1.0, Vector3(10.5, 18, 11.5))
		_place("aaa_townhouse_mansard", "EB_S_%d" % int(x), Vector3(x, 0, 27), 0.0, 1.0, Vector3(12.5, 19, 11.5))
	for x in [-70.0, -110.0]:
		_place("aaa_townhouse_mansard", "WB_N_%d" % int(x), Vector3(x, 0, -27), 180.0, 1.0, Vector3(12.5, 19, 11.5))
		_place("aaa_townhouse_gabled", "WB_S_%d" % int(x), Vector3(x, 0, 27), 0.0, 1.0, Vector3(10.5, 18, 11.5))

func _ring(radius: float, angles: Array, scl: float) -> void:
	for i in range(angles.size()):
		var a := deg_to_rad(float(angles[i]))
		var p := Vector3(cos(a) * radius, 0, sin(a) * radius)
		var yaw := float(angles[i]) + 90.0
		if float(angles[i]) > 180.0:
			yaw = float(angles[i]) - 90.0
		if i % 2 == 0:
			_place("aaa_townhouse_gabled", "Ring%d_House_%d" % [int(radius), i], p, yaw, scl, Vector3(10.5, 18, 11.5))
		else:
			_place("aaa_townhouse_mansard", "Ring%d_House_%d" % [int(radius), i], p, yaw, scl, Vector3(12.5, 19, 11.5))

# ------------------------------------------------------------------ outskirts
func _build_outskirts() -> void:
	var ruins := [Vector3(-205, -4.0, -120), Vector3(188, -4.5, -152), Vector3(-172, -5.0, 188),
		Vector3(150, -4.0, 206), Vector3(-240, -5.0, 40), Vector3(230, -5.5, 120)]
	for i in range(ruins.size()):
		_place("aaa_corner_turret_manor", "RuinTurret_%d" % i, ruins[i], float(i) * 37.0, 1.0, Vector3(13, 12, 13))
	var broken := [Vector3(-150, -1.5, 230), Vector3(120, -2.0, 235), Vector3(-235, -2.5, -90),
		Vector3(240, -1.0, -40)]
	for i in range(broken.size()):
		_place("aaa_bridge_arch_gate", "BrokenArch_%d" % i, broken[i], float(i) * 53.0, 1.0, Vector3.ZERO)
	# Ruined amphitheater arena in the south-west outskirts.
	var center := Vector3(-95, 0, 150)
	for i in range(6):
		var a := deg_to_rad(i * 60.0)
		var p := center + Vector3(cos(a) * 30.0, 0, sin(a) * 30.0)
		_place("aaa_gothic_arcade_wing", "Amphitheater_%d" % i, p, rad_to_deg(a) + 90.0, 1.0, Vector3(17.5, 14.0, 6.0))

# ------------------------------------------------------------------ props
func _build_props() -> void:
	props = Node3D.new()
	props.name = "Props"
	world_root.add_child(props)
	props.owner = world_root
	# MultiMesh parkland trees - 2 draw calls per source mesh.
	var tree_xforms: Array = []
	var tree_spots := [Vector3(180, 0, 150), Vector3(-210, 0, 120), Vector3(205, 0, -190),
		Vector3(-190, 0, -210), Vector3(60, 0, 240), Vector3(-60, 0, 245),
		Vector3(250, 0, 30), Vector3(-250, 0, -30), Vector3(160, 0, 220), Vector3(-160, 0, 225)]
	for spot in tree_spots:
		for k in range(5):
			var off := Vector3(rng.randf_range(-26, 26), 0, rng.randf_range(-26, 26))
			var s := rng.randf_range(0.85, 1.35)
			tree_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)), spot + off))
	var esplanade_trees := [22.5, 67.5, 112.5, 157.5, 202.5, 247.5, 292.5, 337.5]
	for ang in esplanade_trees:
		var a := deg_to_rad(ang)
		var s2 := rng.randf_range(0.9, 1.15)
		tree_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s2, s2, s2)),
			Vector3(cos(a) * 32.0, 0, sin(a) * 32.0)))
	_multimesh_glb("aaa_prop_tree_planter", tree_xforms, "TreeMM")
	# Individually lit street furniture.
	var lamp_angles := [10.0, 50.0, 130.0, 170.0, 190.0, 230.0, 310.0, 350.0]
	for i in range(lamp_angles.size()):
		var a := deg_to_rad(lamp_angles[i])
		var p := Vector3(cos(a) * 36.0, 0, sin(a) * 36.0)
		_place("aaa_prop_streetlamp", "Lamp_%d" % i, p, 0.0, 1.0, Vector3.ZERO)
		_add_cylinder_collider("LampCol_%d" % i, p, 0.25, 5.0)
	for i in range(4):
		var z := -70.0 - i * 40.0
		var x := 18.0 if i % 2 == 0 else -18.0
		_place("aaa_prop_streetlamp", "AveLampN_%d" % i, Vector3(x, 0, z), 0.0, 1.0, Vector3.ZERO)
		_place("aaa_prop_streetlamp", "AveLampS_%d" % i, Vector3(x, 0, -z), 0.0, 1.0, Vector3.ZERO)
	var bench_angles := [20.0, 70.0, 110.0, 160.0, 200.0, 250.0, 290.0, 340.0]
	for i in range(bench_angles.size()):
		var a := deg_to_rad(bench_angles[i])
		var p := Vector3(cos(a) * 31.0, 0, sin(a) * 31.0)
		_place("aaa_prop_bench", "Bench_%d" % i, p, rad_to_deg(atan2(-p.z, -p.x)), 1.0, Vector3.ZERO)
	var banner_angles := [30.0, 60.0, 120.0, 150.0, 210.0, 240.0, 300.0, 330.0]
	for i in range(banner_angles.size()):
		var a := deg_to_rad(banner_angles[i])
		_place("aaa_prop_banner", "Banner_%d" % i, Vector3(cos(a) * 72.0, 0, sin(a) * 72.0), rad_to_deg(a) + 180.0, 1.0, Vector3.ZERO)

func _multimesh_glb(file: String, xforms: Array, prefix: String) -> void:
	var ps := ResourceLoader.load(AAA + file + ".glb") as PackedScene
	if ps == null:
		return
	var inst := ps.instantiate()
	var meshes: Array = []
	_collect_meshes(inst, meshes)
	for m in meshes:
		var src := m as MeshInstance3D
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = src.mesh
		mm.instance_count = xforms.size()
		for i in range(xforms.size()):
			mm.set_instance_transform(i, xforms[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = prefix + "_" + src.name
		mmi.multimesh = mm
		mmi.material_override = _mm_material(src.name)
		mmi.visibility_range_end = 240.0
		props.add_child(mmi)
		mmi.owner = world_root
	inst.free()

func _mm_material(src_name: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if src_name.contains("Foliage"):
		m.albedo_color = Color(0.22, 0.36, 0.18)
		m.roughness = 0.88
	else:
		m.albedo_texture = _tex("carved_stone_trim_albedo")
		m.albedo_color = Color(0.72, 0.68, 0.60)
		m.roughness = 0.8
	return m

# ------------------------------------------------------------------ systems
func _build_environment() -> void:
	var ps := ResourceLoader.load("res://scenes/fx/gothic_environment.tscn") as PackedScene
	if ps != null:
		var env := ps.instantiate()
		world_root.add_child(env)
		env.owner = world_root

func _build_dust() -> void:
	var ps := ResourceLoader.load("res://scenes/fx/world_dust_system.tscn") as PackedScene
	if ps != null:
		var dust := ps.instantiate()
		world_root.add_child(dust)
		dust.owner = world_root

func _build_player() -> void:
	var ps := ResourceLoader.load("res://scenes/player/hunter_player.tscn") as PackedScene
	if ps == null:
		push_error("PLAYER_SCENE_MISSING")
		return
	var player := ps.instantiate() as Node3D
	player.position = SPAWN
	world_root.add_child(player)
	player.owner = world_root

func _build_enemies() -> void:
	var spots := [
		Vector3(55, 0.05, 30), Vector3(-55, 0.05, 25),
		Vector3(20, 0.05, -85), Vector3(-20, 0.05, -125),
		Vector3(25, 0.05, -172), Vector3(-30, 0.05, -168),
		Vector3(95, 0.05, 30), Vector3(145, 0.05, -25),
		Vector3(-110, 0.05, -55), Vector3(-150, 0.05, 45),
		Vector3(65, 0.05, 150), Vector3(-70, 0.05, 165)]
	var loaded := 0
	for i in range(spots.size()):
		var path: String = ENEMY_SCENES[i % ENEMY_SCENES.size()]
		if not ResourceLoader.exists(path):
			continue
		var ps := ResourceLoader.load(path) as PackedScene
		var e := ps.instantiate() as Node3D
		e.name = "Demon_%d" % i
		e.position = spots[i]
		world_root.add_child(e)
		e.owner = world_root
		loaded += 1
	print("ENEMIES_PLACED=", loaded)

func _build_hud() -> void:
	var ps := ResourceLoader.load("res://scenes/ui/game_hud.tscn") as PackedScene
	if ps != null:
		var hud := ps.instantiate()
		world_root.add_child(hud)
		hud.owner = world_root

# ------------------------------------------------------------------ placement helpers
func _place(file: String, node_name: String, pos: Vector3, yaw: float, scl: float, footprint: Vector3) -> Node3D:
	var ps := ResourceLoader.load(AAA + file + ".glb") as PackedScene
	if ps == null:
		push_error("MISSING_ASSET " + file)
		return null
	var inst := ps.instantiate() as Node3D
	if inst == null:
		return null
	inst.name = node_name
	inst.position = pos
	inst.rotation_degrees.y = yaw
	inst.scale = Vector3(scl, scl, scl)
	city.add_child(inst)
	inst.owner = world_root
	if footprint != Vector3.ZERO:
		_add_box_collider(node_name + "_Col", pos, footprint * scl, yaw)
	return inst

func _add_box_collider(node_name: String, pos: Vector3, size: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.rotation_degrees.y = yaw
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = Vector3(0, size.y * 0.5, 0)
	body.add_child(cs)
	city.add_child(body)
	body.owner = world_root
	cs.owner = world_root

func _add_cylinder_collider(node_name: String, pos: Vector3, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.name = "Shape"
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = height
	cs.shape = sh
	cs.position = Vector3(0, height * 0.5, 0)
	body.add_child(cs)
	city.add_child(body)
	body.owner = world_root
	cs.owner = world_root

func _own_all(n: Node, scene_root: Node) -> void:
	for c in n.get_children():
		c.owner = scene_root
		if c.scene_file_path == "":
			_own_all(c, scene_root)

func _collect_meshes(n: Node, arr: Array) -> void:
	if n is MeshInstance3D:
		arr.append(n)
	for c in n.get_children():
		_collect_meshes(c, arr)
