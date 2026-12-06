shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D cobble_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cobble_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D cobble_roughness : filter_linear_mipmap, repeat_enable;
uniform sampler2D cobble_ao : filter_linear_mipmap, repeat_enable;
uniform sampler2D plaza_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D plaza_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D plaza_roughness : filter_linear_mipmap, repeat_enable;
uniform float tile_scale = 0.058;
uniform float plaza_radius = 26.0;
uniform float albedo_richness : hint_range(0.5, 1.5) = 0.65;
uniform float color_saturation : hint_range(0.5, 2.0) = 1.25;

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

vec2 sto_uv(vec2 p, float rot, vec2 off) {
	float c = cos(rot);
	float s = sin(rot);
	return vec2(p.x * c - p.y * s, p.x * s + p.y * c) + off;
}

void fragment() {
	vec2 p = v_world.xz;
	float r = length(p);
	float macro = noise2(p * 0.022);

	// Stochastic anti-tiling: blended, rotated, offset world-space samples.
	float rot = macro * 1.5708;
	vec2 off = vec2(hash21(floor(p * 0.021)), hash21(floor(p * 0.021) + 7.3)) * 0.37;
	vec2 uvA = sto_uv(p * tile_scale, rot, off);
	vec2 uvB = sto_uv(p * tile_scale * 0.53 + 13.0, -rot, off * 0.5);
	vec3 cobble = mix(texture(cobble_albedo, uvA).rgb, texture(cobble_albedo, uvB).rgb, 0.34);
	vec3 nA = texture(cobble_normal, uvA).rgb;
	vec3 nB = texture(cobble_normal, uvB).rgb;
	vec3 n = normalize(nA * 0.72 + nB * 0.28);
	float rough_tex = mix(texture(cobble_roughness, uvA).r, texture(cobble_roughness, uvB).r, 0.34);
	float ao = texture(cobble_ao, uvA).r;

	// Grand sunlit plaza radial flagstone mosaic + carved border rings.
	float plaza = 1.0 - smoothstep(plaza_radius - 4.0, plaza_radius + 2.0, r);
	vec2 uvP = sto_uv(p * tile_scale * 0.31, 0.0, vec2(0.0));
	cobble = mix(cobble, texture(plaza_albedo, uvP).rgb, plaza);
	n = mix(n, texture(plaza_normal, uvP).rgb, plaza);
	rough_tex = mix(rough_tex, texture(plaza_roughness, uvP).r, plaza);
	float ring = 0.0;
	ring += 1.0 - smoothstep(0.10, 0.42, abs(r - 8.0));
	ring += 1.0 - smoothstep(0.12, 0.46, abs(r - 17.0));
	ring += 1.0 - smoothstep(0.14, 0.50, abs(r - 25.0));
	cobble *= 1.0 - clamp(ring, 0.0, 1.0) * 0.17;

	// Rich grounded color.
	float luma = dot(cobble, vec3(0.2126, 0.7152, 0.0722));
	cobble = mix(vec3(luma), cobble, color_saturation);
	cobble *= albedo_richness;

	// Settled warm earth/sand dust in crevices and plaza edges.
	float earth = smoothstep(0.52, 0.86, noise2(p * 0.07 + 17.0)) * (0.35 + 0.65 * plaza);
	cobble = mix(cobble, vec3(0.46, 0.40, 0.32), earth * 0.26);
	float dust = noise2(p * 0.13 + 3.0);
	cobble *= 0.94 + dust * 0.10;

	// Worn crowns sheen vs dusty mortar.
	float worn = smoothstep(0.45, 0.85, rough_tex);
	float rough = mix(0.30, 0.88, worn);
	float damp = smoothstep(0.58, 0.80, noise2(p * 0.043 + 31.0));
	cobble *= 1.0 - damp * 0.10;
	rough = mix(rough, 0.24, damp * 0.65);

	ALBEDO = cobble;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 1.35;
	ROUGHNESS = clamp(rough, 0.24, 0.92);
	AO = ao;
	METALLIC = 0.0;
}
