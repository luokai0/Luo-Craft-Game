shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled;

uniform vec4 deep_color : source_color = vec4(0.035, 0.22, 0.31, 0.86);
uniform vec4 shallow_color : source_color = vec4(0.16, 0.48, 0.52, 0.72);
uniform float flow_speed = 0.035;

void fragment() {
	vec2 flow_a = UV + vec2(0.0, TIME * flow_speed);
	vec2 flow_b = UV * vec2(1.7, 0.82) - vec2(0.0, TIME * flow_speed * 0.57);
	float ripple_a = sin(flow_a.x * 8.0 + flow_a.y * 2.0);
	float ripple_b = sin(flow_b.x * 13.0 - flow_b.y * 3.2);
	float ripple = (ripple_a + ripple_b) * 0.5;
	float shore = clamp(COLOR.r, 0.0, 1.0);
	vec3 water_tone = mix(deep_color.rgb, shallow_color.rgb, smoothstep(0.35, 1.0, shore));
	ALBEDO = water_tone + vec3(0.012, 0.019, 0.022) * ripple;
	ROUGHNESS = mix(0.16, 0.30, shore);
	METALLIC = 0.035;
	ALPHA = mix(deep_color.a, shallow_color.a, shore);
}
