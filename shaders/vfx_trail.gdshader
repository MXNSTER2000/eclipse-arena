shader_type canvas_item;

uniform vec4 trail_color : source_color = vec4(1.0, 1.0, 1.0, 0.6);
uniform float core_width : hint_range(0.0, 1.0) = 0.3;
uniform vec4 glow_color : source_color = vec4(1.0, 1.0, 1.0, 0.3);
uniform float glow_width : hint_range(0.0, 1.0) = 0.6;

void fragment() {
	vec2 uv = UV;
	float dist_to_center = abs(uv.y - 0.5) * 2.0;
	float core = 1.0 - smoothstep(0.0, core_width, dist_to_center);
	float glow = 1.0 - smoothstep(0.0, glow_width, dist_to_center);
	vec4 color = mix(glow_color * glow, trail_color * core, core);
	color.a *= texture(TEXTURE, uv).a;
	COLOR = color;
}
