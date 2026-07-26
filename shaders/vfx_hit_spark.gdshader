shader_type canvas_item;

uniform vec4 spark_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 2.0) = 1.0;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float dist = length(uv);
	float alpha = 1.0 - smoothstep(0.0, 0.5, dist);
	alpha *= texture(TEXTURE, UV).a;
	COLOR = spark_color * intensity;
	COLOR.a *= alpha;
}
