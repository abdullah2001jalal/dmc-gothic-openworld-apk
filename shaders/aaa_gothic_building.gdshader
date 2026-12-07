shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D roughness_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_tex : filter_linear_mipmap, repeat_enable;
// Plain uniform: per-instance uniforms are NOT supported by gl_compatibility
// (an unsupported instance uniform made the whole shader fail on Android).
uniform vec3 building_tint : source_color = vec3(1.0);
uniform float uv_scale = 0.40;
uniform float tint_strength = 0.16;
uniform float albedo_richness : hint_range(0.5, 1.5) = 0.72;
uniform float color_saturation : hint_range(0.5, 2.0) = 1.22;
uniform float ao_strength : hint_range(0.0, 2.0) = 1.35;
uniform float roughness_bias : hint_range(-0.3, 0.3) = 0.04;

varying vec3 v_world;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
	           mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = v_world.xz * uv_scale + vec2(v_world.y * 0.017, v_world.y * 0.011);
	vec3 col = texture(albedo_tex, uv).rgb;

	// Luma-preserving saturation then albedo richness (kills chalky pale stone).
	float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
	col = mix(vec3(luma), col, color_saturation);
	col *= albedo_richness;

	float macro = noise2(v_world.xz * 0.031) * 0.68 + noise2(v_world.xy * 0.058 + 11.0) * 0.32;
	col *= 1.0 + (macro - 0.5) * tint_strength;
	col = mix(col, col * building_tint, 0.86);

	// Warm earthy dust / moss contact band anchoring the building to the street.
	float contact = 1.0 - smoothstep(0.0, 1.6, v_world.y);
	float grime = noise2(v_world.xz * 0.42 + 7.0) * 0.6 + noise2(v_world.xz * 1.3) * 0.4;
	col *= 1.0 - contact * (0.12 + grime * 0.16);
	col = mix(col, vec3(0.32, 0.29, 0.24), contact * (0.18 + grime * 0.20));

	float streak = noise2(vec2(v_world.x * 1.7, v_world.y * 0.075 + 2.0));
	col *= 0.96 + streak * 0.04;

	vec3 n = texture(normal_tex, uv).rgb;
	float rough = texture(roughness_tex, uv).r;
	float ao = texture(ao_tex, uv).r;
	ALBEDO = col;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 1.2;
	ROUGHNESS = clamp(rough * (0.94 + macro * 0.10) + roughness_bias + contact * 0.05, 0.20, 0.98);
	AO = pow(clamp(ao, 0.0, 1.0), ao_strength);
	METALLIC = 0.0;
}
