shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec4 shallow_color : source_color = vec4(0.08, 0.16, 0.18, 0.62);
uniform vec4 deep_color : source_color = vec4(0.02, 0.06, 0.09, 0.84);
uniform float wave_speed = 0.55;
uniform float wave_scale = 2.6;
uniform float wave_strength = 0.28;
uniform vec3 player_pos = vec3(0.0);
uniform float step_pulse = 0.0;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float water_height(vec2 xz) {
	float t = TIME * wave_speed;
	float w1 = noise(xz * wave_scale + vec2(t * 0.45, t * 0.30));
	float w2 = noise(xz * (wave_scale * 1.7) - vec2(t * 0.35, -t * 0.55));
	float w3 = sin(xz.x * 3.8 + t * 1.6) * cos(xz.y * 3.2 - t * 1.3) * 0.08;

	// Expanding ripple ring around the player's feet as they wade!
	float dist = length(xz - player_pos.xz);
	float ring = sin((dist - step_pulse * 3.6) * 14.0) * exp(-abs(dist - step_pulse * 3.6) * 3.2) * exp(-dist * 0.45);
	float active_ring = (step_pulse > 0.01 && step_pulse < 0.99) ? ring * 0.65 * (1.0 - step_pulse) : 0.0;

	return (w1 * 0.55 + w2 * 0.45 + w3) * wave_strength + active_ring;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += water_height(wp.xz) * 0.065;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float e = 0.06;
	float hL = water_height(world_pos.xz - vec2(e, 0.0));
	float hR = water_height(world_pos.xz + vec2(e, 0.0));
	float hD = water_height(world_pos.xz - vec2(0.0, e));
	float hU = water_height(world_pos.xz + vec2(0.0, e));

	vec3 n = normalize(vec3((hL - hR) * 3.8, 1.0, (hD - hU) * 3.8));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	float fresnel = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	vec3 col = mix(deep_color.rgb, shallow_color.rgb, 0.35 + fresnel * 0.65);

	// Subtle cold crest foam/shimmer around expanding footstep rings!
	float dist = length(world_pos.xz - player_pos.xz);
	float ring_vis = exp(-abs(dist - step_pulse * 3.6) * 5.0) * (1.0 - step_pulse) * (step_pulse > 0.01 ? 0.32 : 0.0);
	col += vec3(0.45, 0.62, 0.68) * ring_vis;

	ALBEDO = col;
	ALPHA = clamp(mix(deep_color.a, 0.90, fresnel) + ring_vis * 0.4, 0.50, 0.92);
	ROUGHNESS = 0.07;
	METALLIC = 0.18;
	SPECULAR = 0.85;
}
