extends SceneTree
## Builds scenes/fx/world_dust_system.tscn (2 CPUParticles3D layers) and embeds it
## into open_world_main.tscn with owner = root. gl_compatibility-safe, no shaders.

const DUST_SCENE := "res://scenes/fx/world_dust_system.tscn"
const MAIN := "res://scenes/world/open_world_main.tscn"

func _init() -> void:
	_build_dust_scene()
	_embed()
	quit(0)

func _dust_material(tex_path: String, fade: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.albedo_texture = ResourceLoader.load(tex_path) as Texture2D
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = fade
	return m

func _ramp(peak: Color) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 0.82, 1.0])
	g.colors = PackedColorArray([
		Color(peak.r, peak.g, peak.b, 0.0),
		Color(peak.r, peak.g, peak.b, peak.a * 0.6),
		peak,
		Color(peak.r, peak.g, peak.b, peak.a * 0.6),
		Color(peak.r, peak.g, peak.b, 0.0),
	])
	return g

func _motes() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "SunlitDustMotes"
	p.amount = 180
	p.lifetime = 6.5
	p.preprocess = 4.0
	p.position = Vector3(0, 3.5, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(28.0, 8.0, 28.0)
	p.direction = Vector3(1.0, 0.12, 0.35)
	p.spread = 35.0
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.65
	p.gravity = Vector3(0, -0.02, 0)
	p.scale_amount_min = 0.04
	p.scale_amount_max = 0.11
	p.color = Color(1, 1, 1, 1)
	p.color_ramp = _ramp(Color(0.92, 0.84, 0.68, 0.32))
	p.visibility_aabb = AABB(Vector3(-45, -8, -45), Vector3(90, 24, 90))
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.material = _dust_material("res://assets/textures/aaa/fx_dust_soft.png", 1.5)
	p.mesh = q
	p.emitting = true
	return p

func _wisps() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "GroundDustWisps"
	p.amount = 48
	p.lifetime = 7.0
	p.preprocess = 4.0
	p.position = Vector3(0, 0.45, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(38.0, 0.6, 38.0)
	p.direction = Vector3(1.0, 0.04, 0.25)
	p.spread = 18.0
	p.initial_velocity_min = 0.9
	p.initial_velocity_max = 1.8
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 2.4
	p.scale_amount_max = 4.8
	p.color = Color(1, 1, 1, 1)
	p.color_ramp = _ramp(Color(0.76, 0.70, 0.60, 0.11))
	p.visibility_aabb = AABB(Vector3(-55, -3, -55), Vector3(110, 14, 110))
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.material = _dust_material("res://assets/textures/aaa/fx_dust_wisp.png", 2.5)
	p.mesh = q
	p.emitting = true
	return p

func _build_dust_scene() -> void:
	var root := Node3D.new()
	root.name = "WorldDustSystem"
	root.set_script(ResourceLoader.load("res://scripts/fx/world_dust_follow.gd") as Script)
	root.add_child(_motes())
	root.add_child(_wisps())
	for c in root.get_children():
		c.owner = root
	var packed := PackedScene.new()
	var perr := packed.pack(root)
	var serr := ResourceSaver.save(packed, DUST_SCENE)
	print("DUST_SCENE pack=", perr, " save=", serr)

func _embed() -> void:
	var ps := ResourceLoader.load(MAIN) as PackedScene
	if ps == null:
		push_error("MAIN_MISSING")
		return
	var world := ps.instantiate()
	get_root().add_child(world)
	var existing := world.get_node_or_null("WorldDustSystem")
	if existing != null:
		world.remove_child(existing)
		existing.free()
	var dust := (ResourceLoader.load(DUST_SCENE) as PackedScene).instantiate()
	dust.name = "WorldDustSystem"
	world.add_child(dust)
	dust.owner = world
	_own_all(world, world)
	var packed := PackedScene.new()
	var perr := packed.pack(world)
	var serr := ResourceSaver.save(packed, MAIN)
	print("DUST_EMBEDDED pack=", perr, " save=", serr)

func _own_all(n: Node, scene_root: Node) -> void:
	for c in n.get_children():
		c.owner = scene_root
		if c.scene_file_path == "":
			_own_all(c, scene_root)
