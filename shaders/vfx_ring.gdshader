shader_type canvas_item;

uniform vec4 ring_color : source_color = vec4(1.0, 1.0, 1.0, 0.9);
uniform float ring_width : hint_range(0.01, 0.5) = 0.08;
uniform float edge_hardness : hint_range(0.0, 1.0) = 0.8;
uniform float pulse_speed : hint_range(0.0, 10.0) = 2.0;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float dist = length(uv);
	float ring = 1.0 - smoothstep(0.5 - ring_width, 0.5, dist);
	float edge = 1.0 - smoothstep(0.4, 0.5, dist);
	ring = mix(ring, edge, edge_hardness);
	ring *= 1.0 - smoothstep(0.5, 0.5 + ring_width * 0.5, dist);
	float pulse = 0.5 + 0.5 * sin(TIME * pulse_speed * 3.14159 - dist * 20.0);
	COLOR = ring_color * ring * (0.8 + 0.2 * pulse);
	COLOR.a *= ring;
}
