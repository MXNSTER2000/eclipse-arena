shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform float scanline_count : hint_range(0.0, 1080.0) = 400.0;
uniform float scanline_alpha : hint_range(0.0, 1.0) = 0.015;
uniform float chromatic_aberration : hint_range(0.0, 0.01) = 0.0;
uniform float vignette_intensity : hint_range(0.0, 2.0) = 0.15;
uniform float distortion_strength : hint_range(0.0, 0.1) = 0.0;

void fragment() {
    vec2 uv = SCREEN_UV;
    vec2 centered_uv = uv - 0.5;
    
    // Barrel distortion (only if active)
    if (distortion_strength > 0.0001) {
        float dist2 = dot(centered_uv, centered_uv);
        uv += centered_uv * dist2 * distortion_strength;
    }
    
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
        COLOR = vec4(0.0, 0.0, 0.0, 1.0);
    } else {
        vec4 color = texture(screen_texture, uv);
        
        // Chromatic Aberration (only if active)
        if (chromatic_aberration > 0.00001) {
            float r = texture(screen_texture, uv + vec2(chromatic_aberration, 0.0)).r;
            float b = texture(screen_texture, uv - vec2(chromatic_aberration, 0.0)).b;
            color.r = r;
            color.b = b;
        }
        
        // Subtle scanlines
        if (scanline_alpha > 0.001) {
            float scanline = sin(uv.y * scanline_count * 3.14159) * scanline_alpha;
            color.rgb -= scanline;
        }
        
        // Subtle vignette
        if (vignette_intensity > 0.001) {
            float vignette = smoothstep(1.4, 1.4 - vignette_intensity, length(centered_uv * 1.5));
            color.rgb *= vignette;
        }
        
        COLOR = color;
    }
}
