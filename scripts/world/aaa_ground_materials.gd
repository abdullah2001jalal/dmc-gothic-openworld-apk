extends Node3D
## Binds the multi-zone ground shader at runtime so no sampler is ever unbound.
## (Saved ShaderMaterial texture parameters do not survive PackedScene.pack().)

const G := "res://assets/textures/ground/"
const ZONES := {
	"plaza": "plaza_ornate_tiles",
	"boulevard": "boulevard_cobble",
	"cathedral": "cathedral_flagstone",
	"outskirts": "outskirts_earth_grass",
}

func _ready() -> void:
	var mi := get_node_or_null("CobbleGroundMesh") as MeshInstance3D
	if mi == null:
		return
	var sh := ResourceLoader.load("res://shaders/aaa_cobble_ground.gdshader") as Shader
	if sh == null:
		return
	var m := ShaderMaterial.new()
	m.shader = sh
	var bound := 0
	for zone in ZONES.keys():
		var set_name: String = ZONES[zone]
		for map in ["albedo", "normal", "roughness"]:
			var tex := ResourceLoader.load(G + set_name + "_" + map + ".png") as Texture2D
			if tex != null:
				m.set_shader_parameter(zone + "_" + map, tex)
				bound += 1
	# Authored textures are intentionally dark stone; lift them into the
	# calibrated daylight range (still physically plausible albedo).
	m.set_shader_parameter("ground_gain", 1.25)
	m.set_shader_parameter("albedo_ceiling", 0.62)
	mi.material_override = m
	print("GROUND_MATERIAL_BOUND textures=", bound)
