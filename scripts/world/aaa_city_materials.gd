extends Node3D
## Lookdev: rich grounded PBR materials for the hard-embedded architecture GLBs.

const TEX := "res://assets/textures/aaa/"
const PALETTE := [
	Color(0.76, 0.68, 0.56),  # warm aged ochre-limestone
	Color(0.68, 0.60, 0.51),  # deep sandstone
	Color(0.58, 0.60, 0.64),  # weathered cool Gothic ash-stone
	Color(0.78, 0.73, 0.64),  # warm weathered cream-stone
]

var _cache: Dictionary = {}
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
	var mat := _material_for(nm)
	if mat == null:
		return
	mi.material_override = mat
	if nm.contains("SlateRoof") or nm.contains("DarkTimber"):
		mi.set_instance_shader_parameter("building_tint", Color(1, 1, 1))
	else:
		mi.set_instance_shader_parameter("building_tint", _tint_for(mi))

func _collect(n: Node, arr: Array) -> void:
	if n is MeshInstance3D:
		arr.append(n)
	for c in n.get_children():
		_collect(c, arr)

func _tint_for(n: Node) -> Color:
	var cur := n
	while cur.get_parent() != null and cur.get_parent() != self:
		cur = cur.get_parent()
	# Normalize to hue-only variation (max channel = 1) so the palette shifts
	# color without multiplying walls down into darkness.
	var c: Color = PALETTE[absi(hash(cur.name)) % PALETTE.size()]
	var mx := maxf(c.r, maxf(c.g, c.b))
	return Color(c.r / mx, c.g / mx, c.b / mx, 1.0)

func _set_for(mesh_name: String) -> String:
	if mesh_name.contains("SlateRoof"):
		return "slate_roof"
	if mesh_name.contains("DarkTimber"):
		return "dark_timber"
	if mesh_name.contains("CarvedLimestone"):
		return "carved_stone_trim"
	return "wall_stucco_limestone"

func _material_for(mesh_name: String) -> ShaderMaterial:
	var set_name := _set_for(mesh_name)
	if _cache.has(set_name):
		return _cache[set_name]
	var sh := ResourceLoader.load("res://shaders/aaa_gothic_building.gdshader") as Shader
	if sh == null:
		return null
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("albedo_tex", _tex(set_name + "_albedo"))
	m.set_shader_parameter("normal_tex", _tex(set_name + "_normal"))
	m.set_shader_parameter("roughness_tex", _tex(set_name + "_roughness"))
	m.set_shader_parameter("ao_tex", _tex(set_name + "_ao"))
	if set_name == "slate_roof":
		m.set_shader_parameter("uv_scale", 0.30)
		m.set_shader_parameter("albedo_richness", 0.86)
		m.set_shader_parameter("color_saturation", 1.10)
		m.set_shader_parameter("roughness_bias", 0.02)
	elif set_name == "dark_timber":
		m.set_shader_parameter("uv_scale", 0.55)
		m.set_shader_parameter("albedo_richness", 0.78)
	elif set_name == "carved_stone_trim":
		m.set_shader_parameter("uv_scale", 0.45)
	_cache[set_name] = m
	return m

func _iron_mat() -> StandardMaterial3D:
	if _iron != null:
		return _iron
	_iron = StandardMaterial3D.new()
	_iron.albedo_texture = _tex("wrought_iron_albedo")
	_iron.albedo_color = Color(0.42, 0.44, 0.48)
	_iron.metallic = 0.82
	_iron.roughness = 0.36
	return _iron

func _foliage_mat() -> StandardMaterial3D:
	if _foliage != null:
		return _foliage
	_foliage = StandardMaterial3D.new()
	_foliage.albedo_color = Color(0.22, 0.36, 0.18)
	_foliage.roughness = 0.88
	return _foliage

func _glass_mat() -> StandardMaterial3D:
	if _glass != null:
		return _glass
	_glass = StandardMaterial3D.new()
	_glass.albedo_color = Color(0.05, 0.09, 0.13)
	_glass.roughness = 0.08
	_glass.metallic = 0.15
	return _glass

func _stained_mat() -> StandardMaterial3D:
	if _stained != null:
		return _stained
	_stained = StandardMaterial3D.new()
	_stained.albedo_color = Color(0.40, 0.06, 0.05)
	_stained.roughness = 0.16
	_stained.metallic = 0.20
	_stained.emission_enabled = true
	_stained.emission = Color(0.35, 0.08, 0.03)
	_stained.emission_energy_multiplier = 0.5
	return _stained

func _water_mat() -> ShaderMaterial:
	if _water != null:
		return _water
	var sh := ResourceLoader.load("res://shaders/aaa_fountain_water.gdshader") as Shader
	if sh == null:
		return null
	_water = ShaderMaterial.new()
	_water.shader = sh
	return _water

func _tex(n: String) -> Texture2D:
	return ResourceLoader.load(TEX + n + ".png") as Texture2D
