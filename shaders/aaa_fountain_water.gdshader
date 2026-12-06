shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 shallow_color : source_color = vec3(0.26, 0.55, 0.58);
uniform vec3 deep_color : source_color = vec3(0.05, 0.22, 0.30);
uniform float ripple_scale = 1.9;
uniform float ripple_speed = 0.55;
uniform float fresnel_power = 3.0;

varying vec3 v_world;

void fragment() {
	vec2 p = v_world.xz;
	float t = TIME * ripple_speed;
	float w1 = sin(p.x * ripple_scale * 2.4 + t * 2.0 + sin(p.y * 1.7 + t) * 1.4);
	float w2 = sin(p.y * ripple_scale * 3.1 - t * 1.6 + cos(p.x * 2.2 - t * 0.8) * 1.2);
	float w3 = sin((p.x + p.y) * ripple_scale * 1.6 + t * 2.6);
	float ripple = (w1 + w2 + w3) / 3.0;
	vec3 n = normalize(vec3(-w1 * 0.10, 1.0, -w2 * 0.10));
	float depth = clamp(0.5 + ripple * 0.5, 0.0, 1.0);
	vec3 col = mix(deep_color, shallow_color, depth);
	col += vec3(0.10, 0.16, 0.18) * max(0.0, ripple);
	float fres = pow(1.0 - max(0.0, dot(normalize(VIEW), NORMAL)), fresnel_power);
	col = mix(col, vec3(0.62, 0.78, 0.92), fres * 0.6);
	ALBEDO = col;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 0.45;
	ROUGHNESS = 0.10 + depth * 0.08;
	METALLIC = 0.08;
	AO = 1.0;
}
