shader_type canvas_item;

uniform float glitch_strength : hint_range(0.0, 0.5) = 0.0;
uniform float chromatic_strength : hint_range(0.0, 0.05) = 0.0;
uniform float tear_frequency : hint_range(0.0, 20.0) = 0.0;
uniform float tear_amount : hint_range(0.0, 0.3) = 0.1;
uniform float noise_scale : hint_range(0.0, 4.0) = 1.0;
uniform float time_scale : hint_range(0.0, 10.0) = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec4 tex = texture(TEXTURE, uv);

	float glitch_time = TIME * time_scale;
	float tear = hash(vec2(floor(glitch_time * tear_frequency), 0.0));
	float tear_line = step(tear, 0.3) * step(uv.y, tear) * tear_amount;

	vec2 offset = vec2(0.0);
	offset.x = (hash(vec2(floor(glitch_time * 3.0), uv.y * 50.0)) - 0.5) * glitch_strength;
	offset.x += tear_line * (hash(vec2(floor(glitch_time * 7.0), uv.y * 100.0)) - 0.5);
	offset.x *= 1.0 - abs(uv.y - 0.5) * 0.5;

	vec2 r_offset = offset * chromatic_strength * 50.0;
	vec2 b_offset = -offset * chromatic_strength * 50.0;

	float r = texture(TEXTURE, uv + r_offset).r;
	float g = texture(TEXTURE, uv + offset).g;
	float b = texture(TEXTURE, uv + b_offset).b;

	vec3 col = vec3(r, g, b);

	COLOR.rgb = col;
	COLOR.a = tex.a;
}
