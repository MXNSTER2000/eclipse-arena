shader_type canvas_item;

uniform float speed : hint_range(0.0, 20.0) = 8.0;
uniform float density : hint_range(0.0, 1.0) = 0.3;
uniform vec4 line_color : source_color = vec4(1.0, 1.0, 1.0, 0.08);

void fragment() {
	vec2 uv = UV;
	float lines = 0.0;
	float seed = floor(uv.x * 80.0 * density);
	float scroll = uv.y * 20.0 - TIME * speed;
	float pattern = fract(sin(seed * 127.1 + scroll * 311.7) * 43758.5453);
	lines = step(0.97, pattern);
	COLOR = mix(texture(TEXTURE, uv), line_color, lines);
}
