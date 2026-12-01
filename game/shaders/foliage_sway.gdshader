shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_toon;

uniform float sway_strength : hint_range(0.0, 0.25) = 0.055;
uniform float sway_speed : hint_range(0.1, 2.0) = 0.82;
uniform float wind_strength : hint_range(0.0, 2.0) = 1.0;

void vertex() {
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float vertex_height = clamp(VERTEX.y / 0.82 + 0.5, 0.0, 1.0);
	float uv_height = clamp(UV.y, 0.0, 1.0);
	float height_factor = max(vertex_height, uv_height * 0.72);
	float gust_phase = TIME * 0.21 + world_position.x * 0.035 + world_position.z * 0.027;
	float gust = 0.72 + sin(gust_phase) * 0.22 + sin(gust_phase * 0.47) * 0.08;
	float phase = TIME * sway_speed + world_position.x * 0.13 + world_position.z * 0.17;
	float sway = sway_strength * wind_strength * gust * height_factor;
	VERTEX.x += sin(phase) * sway;
	VERTEX.z += cos(phase * 0.77) * sway * 0.35;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.94;
}