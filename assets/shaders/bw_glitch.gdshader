shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void fragment() {
	if (intensity <= 0.005) {
		COLOR = vec4(0.0);
	} else {
		float t = floor(TIME * 30.0);
		float tear = (hash(vec2(floor(SCREEN_UV.y * 26.0), t)) - 0.5) * 0.035 * intensity;
		vec3 col = texture(screen_tex, SCREEN_UV + vec2(tear, 0.0)).rgb;
		float lum = dot(col, vec3(0.299, 0.587, 0.114));
		float snow = hash(vec2(floor(SCREEN_UV.x * 320.0), floor(SCREEN_UV.y * 180.0)) + t * 9.3);
		float bw = clamp(lum * 1.15 + (snow - 0.5) * 0.34 * intensity, 0.0, 1.0);
		vec3 out_col = mix(col, vec3(bw), intensity);
		COLOR = vec4(out_col, intensity);
	}
}
