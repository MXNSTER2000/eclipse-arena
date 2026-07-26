shader_type canvas_item;

// Retro CRT Monitor Shader for Corpo Terminal CLI
uniform float scanline_count : hint_range(100.0, 800.0) = 320.0;
uniform float scanline_intensity : hint_range(0.0, 1.0) = 0.18;
uniform float screen_curvature : hint_range(0.0, 0.1) = 0.02;
uniform float vignette_intensity : hint_range(0.0, 1.0) = 0.4;
uniform float phosphor_bloom : hint_range(0.0, 1.0) = 0.12;

vec2 curve(vec2 uv) {
	uv = (uv - 0.5) * 2.0;
	uv.x *= 1.0 + pow((abs(uv.y) / 5.0), 2.0) * screen_curvature * 10.0;
	uv.y *= 1.0 + pow((abs(uv.x) / 4.0), 2.0) * screen_curvature * 10.0;
	uv = (uv / 2.0) + 0.5;
	return uv;
}

void fragment() {
	vec2 crt_uv = curve(UV);
	
	if (crt_uv.x < 0.0 || crt_uv.x > 1.0 || crt_uv.y < 0.0 || crt_uv.y > 1.0) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		vec4 text_color = texture(TEXTURE, crt_uv);
		
		// Scanline effect
		float scanline = sin(crt_uv.y * scanline_count * 3.14159) * 0.5 + 0.5;
		scanline = mix(1.0, scanline, scanline_intensity);
		
		// Vignette (darkened edges)
		float vignette = crt_uv.x * crt_uv.y * (1.0 - crt_uv.x) * (1.0 - crt_uv.y);
		vignette = clamp(pow(16.0 * vignette, vignette_intensity), 0.0, 1.0);
		
		// Subtle flicker
		float flicker = 1.0 + (sin(TIME * 50.0) * 0.015);
		
		vec3 final_color = text_color.rgb * scanline * vignette * flicker;
		COLOR = vec4(final_color, text_color.a);
	}
}
