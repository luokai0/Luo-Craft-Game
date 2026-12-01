shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled;

uniform vec4 deep_color : source_color = vec4(0.035, 0.22, 0.31, 0.86);
uniform vec4 shallow_color : source_color = vec4(0.16, 0.48, 0.52, 0.72);
uniform float flow_speed : hint_range(0.005, 0.12) = 0.035;

void fragment() {
	vec2 flow_a = UV + vec2(TIME * flow_speed, 0.0);
	vec2 flow_b = UV * vec2(1.7, 0.82) - vec2(TIME * flow_speed * 0.57, 0.0);
	float ripple_a = sin(flow_a.x * 8.0 + flow_a.y * 2.0 + sin(TIME * 0.7) * 0.18);
	float ripple_b = sin(flow_b.x * 13.0 - flow_b.y * 3.2 + TIME * 0.32);
	float fine_ripple = sin(flow_a.x * 29.0 + flow_a.y * 6.0 - TIME * 0.82) * 0.22;
	float ripple = (ripple_a + ripple_b + fine_ripple) / 2.2;
	float shore = clamp(COLOR.r, 0.0, 1.0);
	float shimmer = max(ripple, 0.0) * (0.018 + shore * 0.018);
	vec3 water_tone = mix(deep_color.rgb, shallow_color.rgb, smoothstep(0.35, 1.0, shore));
	ALBEDO = water_tone + vec3(0.012, 0.019, 0.022) * ripple + vec3(0.28, 0.58, 0.62) * shimmer;
	ROUGHNESS = mix(0.13, 0.27, shore);
	METALLIC = 0.035;
	SPECULAR = 0.72;
	ALPHA = mix(deep_color.a, shallow_color.a, shore);
	EMISSION = vec3(0.008, 0.025, 0.03) * max(ripple, 0.0);
}