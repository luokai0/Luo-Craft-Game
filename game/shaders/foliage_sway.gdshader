shader_type spatial;
render_mode cull_disabled;

uniform float sway_strength = 0.055;
uniform float sway_speed = 0.82;

void vertex() {
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float height_factor = clamp(VERTEX.y / 0.82, 0.0, 1.0);
	float phase = TIME * sway_speed + world_position.x * 0.13 + world_position.z * 0.17;
	VERTEX.x += sin(phase) * sway_strength * height_factor;
	VERTEX.z += cos(phase * 0.77) * sway_strength * 0.35 * height_factor;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.94;
}
