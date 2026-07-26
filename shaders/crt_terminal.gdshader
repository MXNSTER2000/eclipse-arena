shader_type canvas_item;

// High-Readability Pitch-Black Retro CRT Monitor Shader for Corpo Terminal CLI
uniform vec4 terminal_bg : source_color = vec4(0.02, 0.02, 0.04, 0.98);
uniform float scanline_count : hint_range(100.0, 800.0) = 400.0;
uniform float scanline_intensity : hint_range(0.0, 1.0) = 0.05;
uniform float screen_curvature : hint_range(0.0, 0.1) = 0.008;
uniform float vignette_intensity : hint_range(0.0, 1.0) = 0.25;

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
		// Ultra-subtle scanlines
		float scanline = sin(crt_uv.y * scanline_count * 3.14159) * 0.5 + 0.5;
		scanline = mix(1.0, scanline, scanline_intensity);
		
		// Corner vignette
		float vignette = crt_uv.x * crt_uv.y * (1.0 - crt_uv.x) * (1.0 - crt_uv.y);
		vignette = clamp(pow(16.0 * vignette, vignette_intensity), 0.0, 1.0);
		
		vec3 final_bg = terminal_bg.rgb * scanline * vignette;
		COLOR = vec4(final_bg, terminal_bg.a);
	}
}
