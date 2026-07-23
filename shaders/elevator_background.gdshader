shader_type canvas_item;

uniform vec4 bg_color : source_color = vec4(0.04, 0.04, 0.1, 1.0);
uniform vec4 line_color : source_color = vec4(0.0, 0.85, 1.0, 0.25);
uniform vec4 grid_color : source_color = vec4(0.8, 0.15, 0.7, 0.15);
uniform float scroll_speed : hint_range(0.1, 10.0) = 4.0;
uniform float grid_size : hint_range(10.0, 100.0) = 40.0;

void fragment() {
	vec2 screen_coord = FRAGCOORD.xy;
	
	// Squash vertical axis (2:1 ratio: width twice height) to simulate fake-isometric floor plane
	vec2 iso_coord = vec2(screen_coord.x, screen_coord.y * 2.0);
	
	// Continuous scrolling along Y+ downward to simulate rising elevator
	float scrolled_y = iso_coord.y + (TIME * scroll_speed * 120.0);
	
	// 2:1 Isometric ratio floor grid lines
	float grid_h = step(0.94, fract(scrolled_y / grid_size));
	float grid_v = step(0.96, fract(iso_coord.x / grid_size));
	
	// Speed streaks
	float streak = step(0.96, fract(sin(iso_coord.x * 0.08) * 17.0 + scrolled_y * 0.03));
	
	vec4 color = bg_color;
	color = mix(color, grid_color, clamp(grid_h + grid_v, 0.0, 1.0));
	color = mix(color, line_color, streak);
	
	COLOR = color;
}
