shader_type spatial;
render_mode diffuse_toon, specular_toon;

uniform float macro_scale : hint_range(0.05, 1.0) = 0.24;
uniform float micro_scale : hint_range(0.5, 8.0) = 2.4;

float hash_cell(vec2 cell) {
	return fract(52.9829189 * fract(dot(cell, vec2(0.06711056, 0.00583715))));
}

float value_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = fract(point);
	blend = blend * blend * (3.0 - 2.0 * blend);
	float a = hash_cell(cell);
	float b = hash_cell(cell + vec2(1.0, 0.0));
	float c = hash_cell(cell + vec2(0.0, 1.0));
	float d = hash_cell(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, blend.x), mix(c, d, blend.x), blend.y);
}

void fragment() {
	float macro_detail = value_noise(UV * macro_scale);
	float micro_detail = value_noise(UV * micro_scale);
	float tonal_variation = (macro_detail - 0.5) * 0.14 + (micro_detail - 0.5) * 0.07;
	ALBEDO = COLOR.rgb * (1.0 + tonal_variation);
	ROUGHNESS = clamp(0.92 + (micro_detail - 0.5) * 0.06, 0.88, 0.96);
	SPECULAR = 0.12;
}
