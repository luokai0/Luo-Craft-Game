shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled;

uniform vec4 water_tint : source_color = vec4(0.78, 0.91, 0.94, 0.72);
uniform float flow_speed = 0.92;

void fragment() {
	float flow_position = UV.y + TIME * flow_speed;
	float broad_streak = sin(UV.x * 24.0 + sin(flow_position * 15.0) * 1.3);
	float fine_streak = sin(UV.x * 67.0 - flow_position * 31.0);
	float brightness = 0.88 + broad_streak * 0.065 + fine_streak * 0.035;
	ALBEDO = water_tint.rgb * brightness;
	ROUGHNESS = 0.17;
	ALPHA = water_tint.a * clamp(0.82 + broad_streak * 0.12, 0.62, 1.0);
	EMISSION = water_tint.rgb * 0.035;
}
