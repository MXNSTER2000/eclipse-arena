shader_type canvas_item;

uniform float scanline_intensity : hint_range(0.0, 1.0) = 0.25;
uniform float noise_intensity : hint_range(0.0, 0.5) = 0.06;
uniform float drift_speed : hint_range(0.0, 5.0) = 0.5;
uniform float vignette_strength : hint_range(0.0, 1.5) = 0.8;
uniform vec4 bg_color : source_color = vec4(0.04, 0.04, 0.08, 1.0);
uniform vec4 accent_color : source_color = vec4(0.85, 0.85, 0.9, 0.03);
uniform vec2 scroll_speed = vec2(0.0, 0.15);
uniform float scanline_count : hint_range(1.0, 256.0) = 90.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec2 res = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 pixel_uv = floor(uv * res) / res;

	vec3 col = bg_color.rgb;

	col += accent_color.rgb * (0.5 + 0.5 * sin(pixel_uv.y * 40.0 + TIME * drift_speed)) * accent_color.a;

	vec2 scroll_uv = uv + TIME * scroll_speed;
	float data_lines = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float y = fract(scroll_uv.y * 150.0 + fi * 0.1);
		float w = 0.001;
		data_lines += smoothstep(0.0, w, y) * smoothstep(w * 2.0, w, y);
	}
	col += vec3(0.3, 0.35, 0.4) * data_lines * 0.15;

	float scanline = sin(uv.y * scanline_count * 3.14159) * 0.5 + 0.5;
	scanline = pow(scanline, 4.0) * scanline_intensity;
	col *= 1.0 - scanline;

	vec2 noise_uv = floor(uv * res / 4.0) * 4.0 / res;
	float noise = hash(noise_uv + floor(TIME * 24.0));
	col += vec3(noise) * noise_intensity;

	float vig = 1.0 - length(uv - 0.5) * 1.2;
	vig = clamp(vig, 0.0, 1.0);
	vig = pow(vig, 1.5) * (1.0 - vignette_strength * 0.5) + vignette_strength * 0.5;
	col *= vig;

	COLOR.rgb = col;
	COLOR.a = 1.0;
}
