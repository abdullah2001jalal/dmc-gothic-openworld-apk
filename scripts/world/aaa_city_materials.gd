extends Node3D
## v3 architecture lookdev: four creative Gothic styles, zero yellow plaster.
## Style A charcoal ashlar / B oxblood brick / C slate-blue guild hall / D verdigris cathedral.

const TEX := "res://assets/textures/aaa/"
const ATEX := "res://assets/textures/architecture/"
const STYLES := [
	{"wall": "arch_ashlar_dark", "tint": Color(0.92, 0.96, 1.02)},
	{"wall": "arch_oxblood_brick", "tint": Color(1.05, 0.93, 0.91)},
	{"wall": "arch_slate_limestone", "tint": Color(0.93, 0.99, 1.07)},
	{"wall": "arch_ashlar_dark", "tint": Color(0.86, 0.90, 0.98)},
]

var _wall_cache: Dictionary = {}
var _trim: ShaderMaterial = null
var _roof: ShaderMaterial = null
var _verdigris: ShaderMaterial = null
var _timber: ShaderMaterial = null
var _water: ShaderMaterial = null
var _iron: StandardMaterial3D = null
var _foliage: StandardMaterial3D = null
var _glass: StandardMaterial3D = null
var _stained: StandardMaterial3D = null

func _ready() -> void:
	var meshes: Array = []
	_collect(self, meshes)
	for m in meshes:
		var mi := m as MeshInstance3D
		mi.extra_cull_margin = 8.0
		mi.ignore_occlusion_culling = true
		_apply(mi)

func _apply(mi: MeshInstance3D) -> void:
	var nm := mi.name
	if nm.to_lower().contains("water"):
		mi.material_override = _water_mat()
		return
	if nm.contains("Foliage"):
		mi.material_override = _foliage_mat()
		return
	if nm.contains("WroughtIron") or nm.contains("AgedCopper"):
		mi.material_override = _iron_mat()
		return
	if nm.contains("StainedGlass"):
		mi.material_override = _stained_mat()
		return
	if nm.contains("LeadedGlass"):
		mi.material_override = _glass_mat()
		return
	if nm.contains("SlateRoof"):
		if _is_turret(mi):
			mi.material_override = _verdigris_mat()
		else:
			mi.material_override = _roof_mat()
		return
	if nm.contains("DarkTimber"):
		mi.material_override = _timber_mat()
		return
	if nm.contains("CarvedLimestone"):
		mi.material_override = _trim_mat()
		return
	var style := _style_index(mi)
	var mat := _wall_mat(style)
	if mat != null:
		mi.material_override = mat
		mi.set_instance_shader_parameter("building_tint", STYLES[style]["tint"])

func _collect(n: Node, arr: Array) -> void:
	if n is MeshInstance3D:
		arr.append(n)
	for c in n.get_children():
		_collect(c, arr)

func _building_root(n: Node) -> Node:
	var cur := n
	while cur.get_parent() != null and cur.get_parent() != self:
		cur = cur.get_parent()
	return cur

func _style_index(n: Node) -> int:
	return absi(hash(_building_root(n).name)) % STYLES.size()

func _is_turret(n: Node) -> bool:
	return _building_root(n).name.contains("Turret")

func _shader_mat(set_dir: String, set_name: String, tint: Color, uv: float) -> ShaderMaterial:
	var sh := ResourceLoader.load("res://shaders/aaa_gothic_building.gdshader") as Shader
	if sh == null:
		return null
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("albedo_tex", _tex(set_dir + set_name + "_albedo"))
	m.set_shader_parameter("normal_tex", _tex(set_dir + set_name + "_normal"))
	m.set_shader_parameter("roughness_tex", _tex(set_dir + set_name + "_roughness"))
	m.set_shader_parameter("uv_scale", uv)
	m.set_shader_parameter("albedo_richness", 1.05)
	m.set_shader_parameter("color_saturation", 1.08)
	return m

func _wall_mat(style: int) -> ShaderMaterial:
	if _wall_cache.has(style):
		return _wall_cache[style]
	var m := _shader_mat(ATEX, STYLES[style]["wall"], STYLES[style]["tint"], 0.42)
	_wall_cache[style] = m
	return m

func _trim_mat() -> ShaderMaterial:
	if _trim == null:
		_trim = _shader_mat(ATEX, "arch_ashlar_dark", Color(1.18, 1.20, 1.24), 0.55)
	return _trim

func _roof_mat() -> ShaderMaterial:
	if _roof == null:
		_roof = _shader_mat(ATEX, "arch_roof_slate", Color(1, 1, 1), 0.35)
	return _roof

func _verdigris_mat() -> ShaderMaterial:
	if _verdigris == null:
		_verdigris = _shader_mat(ATEX, "arch_verdigris", Color(1, 1, 1), 0.5)
	return _verdigris

func _timber_mat() -> ShaderMaterial:
	if _timber == null:
		_timber = _shader_mat("res://assets/textures/aaa/", "dark_timber", Color(1, 1, 1), 0.55)
	return _timber

func _iron_mat() -> StandardMaterial3D:
	if _iron == null:
		_iron = StandardMaterial3D.new()
		_iron.albedo_texture = _tex(TEX + "wrought_iron_albedo")
		_iron.albedo_color = Color(0.42, 0.44, 0.48)
		_iron.metallic = 0.82
		_iron.roughness = 0.36
	return _iron

func _foliage_mat() -> StandardMaterial3D:
	if _foliage == null:
		_foliage = StandardMaterial3D.new()
		_foliage.albedo_color = Color(0.22, 0.36, 0.18)
		_foliage.roughness = 0.88
	return _foliage

func _glass_mat() -> StandardMaterial3D:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = Color(0.05, 0.09, 0.13)
		_glass.roughness = 0.08
		_glass.metallic = 0.15
	return _glass

func _stained_mat() -> StandardMaterial3D:
	if _stained == null:
		_stained = StandardMaterial3D.new()
		_stained.albedo_color = Color(0.40, 0.06, 0.05)
		_stained.roughness = 0.16
		_stained.metallic = 0.20
		_stained.emission_enabled = true
		_stained.emission = Color(0.55, 0.22, 0.05)
		_stained.emission_energy_multiplier = 0.8
	return _stained

func _water_mat() -> ShaderMaterial:
	if _water == null:
		var sh := ResourceLoader.load("res://shaders/aaa_fountain_water.gdshader") as Shader
		if sh == null:
			return null
		_water = ShaderMaterial.new()
		_water.shader = sh
	return _water

func _tex(path: String) -> Texture2D:
	if not path.ends_with(".png"):
		path += ".png"
	return ResourceLoader.load(path) as Texture2D
