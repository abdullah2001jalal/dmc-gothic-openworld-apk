shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Every sampler has an explicit black default: an unbound texture can NEVER
// fall back to white (the v2 white-ground defect).
uniform sampler2D plaza_albedo : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D plaza_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D plaza_roughness : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D boulevard_albedo : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D boulevard_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D boulevard_roughness : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D cathedral_albedo : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D cathedral_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D cathedral_roughness : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D outskirts_albedo : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D outskirts_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D outskirts_roughness : hint_default_black, filter_linear_mipmap, repeat_enable;

uniform vec2 cathedral_center = vec2(0.0, -190.0);
uniform float cathedral_radius = 50.0;
uniform float plaza_radius = 30.0;
uniform float outskirts_begin = 110.0;
uniform float outskirts_end = 165.0;
uniform float tile_scale_plaza = 0.25;
uniform float tile_scale_boulevard = 0.28;
uniform float tile_scale_cathedral = 0.16;
uniform float tile_scale_outskirts = 0.12;
uniform float albedo_ceiling = 0.62;
uniform float ground_gain = 1.0;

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
	vec2 p = v_world.xz;
	float r = length(p);
	// Large-scale UV warp breaks repetition without extra texture reads.
	vec2 warp = vec2(noise2(p * 0.026), noise2(p * 0.026 + 7.3)) * 0.45;
	vec2 q = p + warp;

	vec3 alb = texture(boulevard_albedo, q * tile_scale_boulevard).rgb;
	vec3 nrm = texture(boulevard_normal, q * tile_scale_boulevard).rgb;
	float rgh = texture(boulevard_roughness, q * tile_scale_boulevard).r;

	float w_cath = 1.0 - smoothstep(cathedral_radius - 8.0, cathedral_radius + 4.0, length(p - cathedral_center));
	alb = mix(alb, texture(cathedral_albedo, q * tile_scale_cathedral).rgb, w_cath);
	nrm = mix(nrm, texture(cathedral_normal, q * tile_scale_cathedral).rgb, w_cath);
	rgh = mix(rgh, texture(cathedral_roughness, q * tile_scale_cathedral).r, w_cath);

	float w_plaza = 1.0 - smoothstep(plaza_radius - 5.0, plaza_radius + 3.0, r);
	alb = mix(alb, texture(plaza_albedo, q * tile_scale_plaza).rgb, w_plaza);
	nrm = mix(nrm, texture(plaza_normal, q * tile_scale_plaza).rgb, w_plaza);
	rgh = mix(rgh, texture(plaza_roughness, q * tile_scale_plaza).r, w_plaza);

	float w_out = smoothstep(outskirts_begin, outskirts_end, r);
	alb = mix(alb, texture(outskirts_albedo, q * tile_scale_outskirts).rgb, w_out);
	nrm = mix(nrm, texture(outskirts_normal, q * tile_scale_outskirts).rgb, w_out);
	rgh = mix(rgh, texture(outskirts_roughness, q * tile_scale_outskirts).r, w_out);

	// Boulevard promenades: flagstone pedestrian bands flanking the roadway.
	float dmin = min(abs(p.x), abs(p.y));
	float prom = smoothstep(9.0, 10.6, dmin) * (1.0 - smoothstep(13.2, 14.8, dmin)) * (1.0 - w_out);
	alb = mix(alb, texture(plaza_albedo, q * tile_scale_plaza * 1.25).rgb * 1.05, prom * 0.72);
	rgh = mix(rgh, 0.82, prom * 0.5);
	float curb = 1.0 - smoothstep(0.0, 0.35, abs(dmin - 9.4));
	alb *= 1.0 - curb * 0.35;

	// Carved concentric rings in the esplanade mosaic.
	float ring = 0.0;
	ring += 1.0 - smoothstep(0.10, 0.40, abs(r - 8.0));
	ring += 1.0 - smoothstep(0.12, 0.44, abs(r - 17.0));
	ring += 1.0 - smoothstep(0.14, 0.48, abs(r - 25.0));
	alb *= 1.0 - clamp(ring, 0.0, 1.0) * 0.22;

	// Grounded weathering: dust in the grout, moss at the plaza edge.
	float dust = noise2(p * 0.11 + 3.0);
	alb *= 0.92 + dust * 0.12;
	float damp = smoothstep(0.62, 0.82, noise2(p * 0.04 + 31.0));
	rgh = mix(rgh, 0.25, damp * 0.55);

	ALBEDO = min(alb * ground_gain, vec3(albedo_ceiling));
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 1.25;
	ROUGHNESS = clamp(rgh, 0.68, 0.92) * (1.0 - damp * 0.6) + 0.25 * damp * 0.6;
	METALLIC = 0.0;
}
