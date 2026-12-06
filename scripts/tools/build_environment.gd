extends SceneTree
## Lookdev pass: balanced cinematic late-afternoon European daylight.
## Rich color grading, deep grounded shadows, warm dusty aerial perspective.

func _init() -> void:
	var root := Node3D.new()
	root.name = "GothicEnvironment"

	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY

	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.16, 0.30, 0.54)
	sm.sky_horizon_color = Color(0.62, 0.60, 0.56)
	sm.sky_curve = 0.15
	sm.ground_bottom_color = Color(0.14, 0.13, 0.12)
	sm.ground_horizon_color = Color(0.45, 0.43, 0.40)
	sm.sun_angle_max = 18.0
	sm.sun_curve = 0.14
	sm.sky_energy_multiplier = 0.85
	sky.sky_material = sm
	env.sky = sky

	# Balanced shadow fill: cool European sky bounce, low energy.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.44, 0.48, 0.58)
	env.ambient_light_energy = 0.42
	env.ambient_light_sky_contribution = 0.35
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	# Cinematic tonemapping + rich grade.
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.92
	# White point 6.0 crushes the whole image under ACES; 1.35 keeps smooth
	# highlight roll-off without darkening midtones (verified by pixel metrics).
	env.tonemap_white = 1.35
	env.adjustment_enabled = true
	env.adjustment_brightness = 0.98
	env.adjustment_contrast = 1.11
	env.adjustment_saturation = 1.22

	# Only sun glints bloom.
	env.glow_enabled = true
	env.glow_intensity = 0.12
	env.glow_strength = 0.45
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.65
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

	# Crevice grounding.
	env.ssao_enabled = true
	env.ssao_radius = 1.35
	env.ssao_intensity = 1.85
	env.ssao_power = 1.6

	# Warm dusty aerial perspective - foreground stays sharp.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.62, 0.59, 0.54)
	env.fog_light_energy = 0.72
	env.fog_depth_begin = 48.0
	env.fog_depth_end = 230.0
	env.fog_density = 0.32
	env.fog_aerial_perspective = 0.20
	env.fog_sky_affect = 0.30

	we.environment = env
	root.add_child(we)
	we.owner = root

	var sun := DirectionalLight3D.new()
	sun.name = "GoldenSun"
	sun.light_color = Color(1.0, 0.90, 0.76)
	sun.light_energy = 1.55
	sun.rotation_degrees = Vector3(-31.0, 42.0, 0.0)
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.88
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 190.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.025
	sun.shadow_normal_bias = 1.15
	sun.shadow_blur = 1.4
	root.add_child(sun)
	sun.owner = root

	var packed := PackedScene.new()
	packed.pack(root)
	ResourceSaver.save(packed, "res://scenes/fx/gothic_environment.tscn")
	print("ENV_BALANCED sun=", sun.light_energy, " ambient=", env.ambient_light_energy,
		" exposure=", env.tonemap_exposure, " saturation=", env.adjustment_saturation)
	quit(0)
