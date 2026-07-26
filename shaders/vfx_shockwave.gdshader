shader_type canvas_item;

uniform vec4 wave_color : source_color = vec4(1.0, 1.0, 1.0, 0.9);
uniform float band_count : hint_range(1.0, 10.0) = 3.0;
uniform float band_width : hint_range(0.01, 0.2) = 0.05;
uniform float expand_speed : hint_range(0.0, 5.0) = 2.0;
uniform float fade_out : hint_range(0.0, 2.0) = 1.0;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float dist = length(uv);
	float expanding_dist = dist - TIME * expand_speed * 0.3;
	float bands = 0.0;
	for (float i = 0.0; i < band_count; i += 1.0) {
		float band_pos = fract(expanding_dist * 5.0 + i * 0.33);
		float band = 1.0 - smoothstep(0.0, band_width, band_pos);
		bands = max(bands, band);
	}
	float edge_fade = 1.0 - smoothstep(0.0, fade_out, dist);
	COLOR = wave_color * bands * edge_fade;
	COLOR.a *= bands * edge_fade;
}
