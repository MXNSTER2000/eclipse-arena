shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float distortion : hint_range(0.0, 0.1) = 0.002;

void fragment() {
	vec2 uv = UV;
	if (intensity <= 0.0) {
		COLOR = texture(TEXTURE, uv);
		return;
	}
	float r = texture(TEXTURE, uv + vec2(distortion * intensity, 0.0)).r;
	float g = texture(TEXTURE, uv).g;
	float b = texture(TEXTURE, uv - vec2(distortion * intensity, 0.0)).b;
	float a = texture(TEXTURE, uv).a;
	COLOR = vec4(r, g, b, a);
}
