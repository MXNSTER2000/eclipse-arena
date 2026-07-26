shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float softness : hint_range(0.0, 1.0) = 0.4;
uniform vec4 vignette_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	vec2 uv = UV;
	float dist = distance(uv, vec2(0.5));
	float vignette = 1.0 - smoothstep(softness * 0.5, 0.5 + softness * 0.5, dist);
	vignette = 1.0 - vignette;
	vignette *= intensity;
	vec4 color = texture(TEXTURE, uv);
	COLOR = mix(color, vignette_color, vignette);
}
