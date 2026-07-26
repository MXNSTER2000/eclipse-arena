shader_type canvas_item;

uniform vec4 beam_color : source_color = vec4(1.0, 1.0, 1.0, 0.85);
uniform float core_width : hint_range(0.0, 1.0) = 0.2;
uniform float edge_fade : hint_range(0.0, 1.0) = 0.4;
uniform float noise_intensity : hint_range(0.0, 0.5) = 0.08;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float dist_to_center = abs(uv.y - 0.5) * 2.0;
	float core = 1.0 - smoothstep(0.0, core_width, dist_to_center);
	float glow = 1.0 - smoothstep(0.0, core_width + edge_fade, dist_to_center);
	float noise = hash(vec2(uv.x * 50.0, floor(TIME * 30.0))) * noise_intensity;
	vec4 color = beam_color * (core * 1.5 + glow * 0.5);
	color.a = (core * 1.0 + glow * 0.4) * (1.0 - noise);
	COLOR = color;
}
