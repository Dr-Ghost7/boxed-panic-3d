shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	if (intensity <= 0.004) {
		COLOR = vec4(0.0);
	} else {
		float t = floor(TIME * 24.0);
		vec2 uv = UV;

		// Subtle horizontal VHS jitter line bands
		float band_id = floor(uv.y * 28.0);
		float band_rnd = hash(vec2(band_id, t));
		float tear = step(1.0 - intensity * 0.22, band_rnd);

		// Fine analog TV snow / film grain (tight & crisp, not blocky)
		float grain = hash(vec2(floor(uv.x * 480.0), floor(uv.y * 270.0)) + t * 13.7);
		float coarse = hash(vec2(floor(uv.x * 160.0), band_id) + t * 7.1);

		// Soft edge vignette so the center sightline stays playable
		vec2 d = uv - vec2(0.5);
		float vig = smoothstep(0.18, 0.78, length(d) * 1.45);

		float snow = mix(grain, coarse, tear * 0.65);
		float col_v = snow > 0.55 ? 0.92 : 0.08;
		float a = intensity * (vig * 0.42 + 0.08 + tear * 0.28) * mix(0.45, 1.0, snow);

		// Subtle horizontal scanlines
		float scan = 0.85 + 0.15 * sin(uv.y * 540.0);
		COLOR = vec4(vec3(col_v * scan), clamp(a, 0.0, 0.62));
	}
}
