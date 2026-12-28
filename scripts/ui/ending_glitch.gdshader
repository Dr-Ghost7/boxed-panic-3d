shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float tear_seed : hint_range(0.0, 1000.0) = 0.0;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;

	if (intensity <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		// Horizontal slice tearing
		float band_y = floor(uv.y * mix(18.0, 42.0, intensity));
		float band_r = hash11(band_y * 13.7 + floor(tear_seed * 7.0));
		float tear = 0.0;
		if (band_r > (1.0 - intensity * 0.46)) {
			tear = (hash11(band_y * 91.3 + tear_seed) - 0.5) * 0.14 * intensity;
		}
		vec2 suv = vec2(clamp(uv.x + tear, 0.001, 0.999), uv.y);

		// Subtle vertical roll jitter on strong hits
		if (intensity > 0.55) {
			float vjit = (hash11(floor(tear_seed * 19.0)) - 0.5) * 0.025 * (intensity - 0.45);
			suv.y = clamp(suv.y + vjit, 0.001, 0.999);
		}

		// RGB chromatic aberration split
		float split = (0.002 + 0.022 * intensity * intensity);
		float r = texture(SCREEN_TEXTURE, vec2(clamp(suv.x + split, 0.001, 0.999), suv.y)).r;
		float g = texture(SCREEN_TEXTURE, suv).g;
		float b = texture(SCREEN_TEXTURE, vec2(clamp(suv.x - split, 0.001, 0.999), suv.y)).b;
		vec3 col = vec3(r, g, b);

		// Fine analog scanlines
		float scan = sin(uv.y * 680.0 + tear_seed * 24.0) * 0.5 + 0.5;
		col *= mix(1.0, 0.78 + 0.22 * scan, intensity * 0.65);

		// Static snow bursts
		float noise = hash21(uv * vec2(420.0, 260.0) + tear_seed * 13.0);
		float grain_amt = intensity * 0.24;
		col = mix(col, vec3(noise), grain_amt);

		// Occasional dark signal-drop bar
		float drop_bar = step(0.96 - intensity * 0.14, hash11(floor(uv.y * 11.0) + floor(tear_seed * 5.0)));
		if (intensity > 0.35 && drop_bar > 0.5) {
			col *= mix(1.0, 0.18, intensity);
		}

		// Slight crimson/magenta tint flash on peak spikes
		if (intensity > 0.65) {
			col += vec3(0.16, 0.01, 0.06) * (intensity - 0.65) * 2.0;
		}

		COLOR = vec4(col, clamp(intensity * 1.35, 0.0, 1.0));
	}
}
