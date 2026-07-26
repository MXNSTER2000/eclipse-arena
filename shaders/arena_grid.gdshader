shader_type canvas_item;

uniform vec4 bg_color : source_color = vec4(0.04, 0.04, 0.08, 1.0);
uniform vec4 line_color : source_color = vec4(1.0, 1.0, 1.0, 0.15);
uniform vec4 grid_color : source_color = vec4(0.85, 0.85, 0.9, 0.06);
uniform vec4 accent_color : source_color = vec4(1.0, 0.85, 0.1, 0.0);
uniform float grid_size : hint_range(20.0, 120.0) = 60.0;
uniform float pulse_speed : hint_range(0.0, 10.0) = 1.5;
uniform float glow_intensity : hint_range(0.0, 2.0) = 0.0;
uniform float reaction_state : hint_range(0.0, 1.0) = 0.0;
uniform float reaction_intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec2 world_offset : source_color = vec2(0.0, 0.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec2 pos = uv * 2.0 - 1.0;
	pos += world_offset * 0.001;

	float diamond_mask = 1.0 - smoothstep(0.7, 1.0, abs(pos.x) + abs(pos.y));

	float pulse = 0.5 + 0.5 * sin(TIME * pulse_speed * 2.0);
	float oc_pulse = 0.5 + 0.5 * sin(TIME * pulse_speed * 4.0 + 1.57);

	vec2 grid_uv = uv * vec2(1680.0, 840.0) / grid_size;
	vec2 iso_uv = vec2(grid_uv.x, grid_uv.y * 2.0);

	float scroll = TIME * 20.0 * (1.0 + reaction_intensity * 3.0);
	float grid_h = step(0.94, fract((iso_uv.y + scroll) / 1.0));
	float grid_v = step(0.97, fract(iso_uv.x / 1.0));
	float grid_pattern = clamp(grid_h + grid_v, 0.0, 1.0);

	float data_line = 0.0;
	if (reaction_intensity > 0.01) {
		float seed = floor(grid_uv.x * 5.0 + grid_uv.y * 3.0);
		float data_phase = fract(sin(seed * 47.1 + TIME * 0.5) * 43758.5453);
		data_line = step(0.998 - reaction_intensity * 0.005, data_phase);
	}

	vec4 base = bg_color;
	vec4 grid_layer = mix(grid_color, accent_color, reaction_intensity * 0.3);
	vec4 lines = mix(line_color, accent_color * 1.5, reaction_state);
	lines.a *= 1.0 + reaction_state * 1.5;

	vec4 color = base;
	color = mix(color, grid_layer, grid_pattern * 0.5);
	color = mix(color, lines, grid_pattern * clamp(0.5 + pulse * 0.5, 0.0, 1.0));

	if (data_line > 0.0) {
		color = mix(color, accent_color * vec4(1.0, 1.0, 1.0, 0.3), 0.5);
	}

	float border_glow = pow(1.0 - abs(pos.x) - abs(pos.y), 4.0);
	border_glow *= 0.3 + reaction_intensity * 1.5;
	color.rgb += accent_color.rgb * border_glow * accent_color.a * 0.5;

	float center_glow = exp(-length(pos) * 3.0) * glow_intensity * 0.3;
	color.rgb += vec3(1.0, 1.0, 1.0) * center_glow;

	color.a = 1.0;
	COLOR = color;
}
