extends SceneTree
## Stage 4: assembles the 180m x 180m sunlit Gothic city into open_world_main.tscn.
## Every saved node gets owner = world_root so nothing is ever dropped by pack().

const AAA_DIR := "res://assets/models/architecture_aaa/"
const TEX_DIR := "res://assets/textures/aaa/"
const MAIN := "res://scenes/world/open_world_main.tscn"

var world_root: Node3D
var city: Node3D
var ground_mat: ShaderMaterial

func _init() -> void:
	world_root = Node3D.new()
	world_root.name = "OpenWorldMain"
	_build_ground()
	_build_city()
	_build_environment()
	_build_ambience()
	_own_all(world_root, world_root)
	var packed := PackedScene.new()
	var perr := packed.pack(world_root)
	var serr := ResourceSaver.save(packed, MAIN)
	var meshes: Array = []
	_collect_meshes(world_root, meshes)
	print("WORLD_SAVED pack=", perr, " save=", serr, " meshes=", meshes.size())
	quit(0 if perr == OK and serr == OK else 1)

# ------------------------------------------------------------------ ground
func _build_ground() -> void:
	var g := Node3D.new()
	g.name = "Ground"
	world_root.add_child(g)
	g.owner = world_root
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
	ground_mat = mat
	var mi := MeshInstance3D.new()
	mi.name = "CobbleGroundMesh"
	var pm := PlaneMesh.new()
	pm.size = Vector2(180, 180)
	mi.mesh = pm
	mi.material_override = mat
	mi.extra_cull_margin = 4.0
	g.add_child(mi)
	mi.owner = world_root
	var body := StaticBody3D.new()
	body.name = "FlatGroundBody"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.name = "FlatGroundShape"
	var box := BoxShape3D.new()
	box.size = Vector3(180.0, 0.4, 180.0)
	cs.shape = box
	cs.position = Vector3(0.0, -0.2, 0.0)
	body.add_child(cs)
	g.add_child(body)
	body.owner = world_root
	cs.owner = world_root

func _tex(n: String) -> Texture2D:
	return ResourceLoader.load(TEX_DIR + n + ".png") as Texture2D

# ------------------------------------------------------------------ city
func _build_city() -> void:
	city = Node3D.new()
	city.name = "City"
	city.set_script(ResourceLoader.load("res://scripts/world/aaa_city_materials.gd") as Script)
	world_root.add_child(city)
	city.owner = world_root

	# Hero landmarks
	_place("aaa_plaza_fountain_hero", "PlazaFountain", Vector3(0, 0, -4), 0.0, 1.0, Vector3(9.0, 2.2, 9.0))
	_add_cylinder_collider("FountainCol", Vector3(0, 0, -4), 4.4, 2.2)
	_place("aaa_grand_cathedral", "GrandCathedral", Vector3(0, 0, -44), 0.0, 1.0, Vector3(34.0, 26.0, 28.0))

	# Four triumphal avenue gateways (piers only so the arch stays passable)
	_gate("NorthGate", Vector3(0, 0, -24.5), 0.0)
	_gate("SouthGate", Vector3(0, 0, 36), 180.0)
	_gate("EastGate", Vector3(36, 0, 0), 90.0)
	_gate("WestGate", Vector3(-36, 0, 0), 270.0)

	# Plaza ring - intentional gaps on all four cardinal avenues
	var ring_a := [25.0, 65.0, 115.0, 155.0, 205.0, 245.0, 295.0, 335.0]
	for i in range(ring_a.size()):
		var a := deg_to_rad(float(ring_a[i]))
		var p := Vector3(cos(a) * 34.0, 0.0, sin(a) * 34.0)
		var yaw := float(ring_a[i]) + 90.0
		if ring_a[i] > 180.0:
			yaw = float(ring_a[i]) - 90.0
		if i % 2 == 0:
			_place("aaa_townhouse_gabled", "PlazaHouse_%d" % i, p, yaw, 1.0, Vector3(10.5, 18.0, 11.5))
		else:
			_place("aaa_townhouse_mansard", "PlazaHouse_%d" % i, p, yaw, 1.0, Vector3(12.5, 19.0, 11.5))

	# Corner turret manors at every diagonal corner - shatters the grid
	var corners := [45.0, 135.0, 225.0, 315.0]
	for i in range(corners.size()):
		var a := deg_to_rad(corners[i])
		_place("aaa_corner_turret_manor", "CornerTurret_%d" % i,
			Vector3(cos(a) * 46.0, 0.0, sin(a) * 46.0), corners[i] + 45.0, 1.0, Vector3(13.0, 24.0, 13.0))

	# Vaulted arcade wings framing the side streets
	var arcs := [35.0, 145.0, 215.0, 325.0]
	for i in range(arcs.size()):
		var a := deg_to_rad(arcs[i])
		_place("aaa_gothic_arcade_wing", "Arcade_%d" % i,
			Vector3(cos(a) * 60.0, 0.0, sin(a) * 60.0), arcs[i] + 90.0, 1.0, Vector3(17.5, 14.0, 6.0))

	# Outer ring - varied silhouettes with warm/cool limestone tint variation
	var ring_b := [15.0, 75.0, 105.0, 165.0, 195.0, 255.0, 285.0, 345.0]
	for i in range(ring_b.size()):
		var a := deg_to_rad(float(ring_b[i]))
		var p := Vector3(cos(a) * 82.0, 0.0, sin(a) * 82.0)
		var yaw := float(ring_b[i]) + 90.0
		if ring_b[i] > 180.0:
			yaw = float(ring_b[i]) - 90.0
		if i % 2 == 0:
			_place("aaa_townhouse_mansard", "OuterHouse_%d" % i, p, yaw, 1.04, Vector3(12.5, 19.0, 11.5))
		else:
			_place("aaa_townhouse_gabled", "OuterHouse_%d" % i, p, yaw, 1.02, Vector3(10.5, 18.0, 11.5))

	# Far corner landmarks
	for i in range(4):
		var sx := 1 if i % 2 == 0 else -1
		var sz := 1 if i < 2 else -1
		_place("aaa_corner_turret_manor", "OuterTurret_%d" % i, Vector3(sx * 72, 0, sz * 72), 45.0 + i * 90.0, 0.98, Vector3(13.0, 24.0, 13.0))

	# Street dressing - strictly off the cardinal lanes
	var lamp_angles := [15.0, 45.0, 75.0, 105.0, 135.0, 165.0, 195.0, 225.0, 255.0, 285.0, 315.0, 345.0]
	for i in range(lamp_angles.size()):
		var a := deg_to_rad(lamp_angles[i])
		var p := Vector3(cos(a) * 23.5, 0.0, sin(a) * 23.5)
		_place("aaa_prop_streetlamp", "Lamp_%d" % i, p, 0.0, 1.0, Vector3.ZERO)
		_add_cylinder_collider("LampCol_%d" % i, p, 0.25, 5.0)
	var bench_angles := [15.0, 75.0, 105.0, 165.0, 195.0, 255.0, 285.0, 345.0]
	for i in range(bench_angles.size()):
		var a := deg_to_rad(bench_angles[i])
		var p := Vector3(cos(a) * 20.5, 0.0, sin(a) * 20.5)
		_place("aaa_prop_bench", "Bench_%d" % i, p, rad_to_deg(atan2(-p.z, -p.x)), 1.0, Vector3.ZERO)
		_add_box_collider("BenchCol_%d" % i, p, Vector3(2.0, 0.9, 0.7), rad_to_deg(atan2(-p.z, -p.x)))
	var tree_angles := [40.0, 100.0, 140.0, 220.0, 260.0, 320.0]
	for i in range(tree_angles.size()):
		var a := deg_to_rad(tree_angles[i])
		var p := Vector3(cos(a) * 27.0, 0.0, sin(a) * 27.0)
		_place("aaa_prop_tree_planter", "Tree_%d" % i, p, 0.0, 1.0, Vector3.ZERO)
		_add_cylinder_collider("TreeCol_%d" % i, p, 0.9, 6.0)
	var banner_angles := [25.0, 85.0, 155.0, 205.0, 275.0, 335.0]
	for i in range(banner_angles.size()):
		var a := deg_to_rad(banner_angles[i])
		_place("aaa_prop_banner", "Banner_%d" % i, Vector3(cos(a) * 30.0, 0.0, sin(a) * 30.0), rad_to_deg(a), 1.0, Vector3.ZERO)
	var fence_angles := [30.0, 60.0, 120.0, 150.0, 210.0, 240.0, 300.0, 330.0]
	for i in range(fence_angles.size()):
		var a := deg_to_rad(fence_angles[i])
		var p := Vector3(cos(a) * 25.0, 0.0, sin(a) * 25.0)
		_place("aaa_prop_fence", "Fence_%d" % i, p, rad_to_deg(a) + 90.0, 1.0, Vector3.ZERO)

func _place(file: String, node_name: String, pos: Vector3, yaw: float, scl: float, footprint: Vector3) -> Node3D:
	var ps := ResourceLoader.load(AAA_DIR + file + ".glb") as PackedScene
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

func _gate(node_name: String, pos: Vector3, yaw: float) -> void:
	_place("aaa_bridge_arch_gate", node_name, pos, yaw, 1.0, Vector3.ZERO)
	var basis := Basis(Vector3.UP, deg_to_rad(yaw))
	for s in [-1, 1]:
		var off: Vector3 = basis * Vector3(s * 7.2, 0, 0)
		_add_box_collider(node_name + "_Pier_%d" % s, pos + off, Vector3(3.4, 16.0, 7.2), yaw)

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

# ------------------------------------------------------------------ environment
func _build_environment() -> void:
	var ps := ResourceLoader.load("res://scenes/fx/gothic_environment.tscn") as PackedScene
	if ps == null:
		push_error("ENV_MISSING")
		return
	var env := ps.instantiate()
	world_root.add_child(env)
	env.owner = world_root

func _build_ambience() -> void:
	var p := AudioStreamPlayer.new()
	p.name = "CityAmbience"
	var st := ResourceLoader.load("res://assets/audio/sfx/daylight_city_ambience.wav") as AudioStream
	if st != null:
		p.stream = st
	p.set_script(ResourceLoader.load("res://scripts/world/ambience_loop.gd") as Script)
	world_root.add_child(p)
	p.owner = world_root

# ------------------------------------------------------------------ helpers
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
