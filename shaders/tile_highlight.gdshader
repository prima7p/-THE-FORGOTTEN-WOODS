shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

uniform vec4 tile_color : source_color = vec4(0.25, 0.78, 0.98, 0.48);
uniform vec4 border_color : source_color = vec4(0.75, 0.98, 1.0, 0.92);
uniform float pulse_speed = 3.2;
uniform float border_thickness = 0.085;

void fragment() {
	vec2 d = min(UV, 1.0 - UV);
	float edge = min(d.x, d.y);
	float is_border = 1.0 - smoothstep(border_thickness * 0.7, border_thickness, edge);
	float pulse = 0.82 + 0.18 * sin(TIME * pulse_speed);
	vec4 col = mix(tile_color, border_color, is_border);
	ALBEDO = col.rgb * pulse;
	ALPHA = clamp(col.a * (0.85 + 0.15 * pulse), 0.0, 1.0);
}
