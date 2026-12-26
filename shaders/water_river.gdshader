shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_schlick_ggx;

uniform vec4 shallow_color : source_color = vec4(0.14, 0.58, 0.72, 0.88);
uniform vec4 deep_color : source_color = vec4(0.06, 0.28, 0.44, 0.94);
uniform vec4 foam_color : source_color = vec4(0.74, 0.96, 0.98, 0.92);
uniform float flow_speed = 0.65;

void vertex() {
	float wave = sin(VERTEX.x * 1.4 + TIME * 2.2) * cos(VERTEX.z * 0.9 - TIME * 1.8) * 0.06;
	VERTEX.y += wave;
}

void fragment() {
	vec2 uv_flow = UV + vec2(0.0, -TIME * flow_speed * 0.18);
	float ripple1 = sin(uv_flow.x * 22.0 + uv_flow.y * 40.0 + TIME * 2.6);
	float ripple2 = cos(uv_flow.x * 16.0 - uv_flow.y * 32.0 - TIME * 2.1);
	float pattern = (ripple1 * ripple2) * 0.5 + 0.5;
	float edge_foam = smoothstep(0.38, 0.5, abs(UV.x - 0.5));
	vec3 col = mix(deep_color.rgb, shallow_color.rgb, clamp(pattern * 0.85, 0.0, 1.0));
	float highlight = smoothstep(0.82, 0.96, pattern);
	col = mix(col, foam_color.rgb, clamp(highlight * 0.55 + edge_foam * 0.65, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = 0.18;
	SPECULAR = 0.7;
	EMISSION = foam_color.rgb * highlight * 0.25;
	ALPHA = mix(0.86, 0.96, edge_foam);
}
