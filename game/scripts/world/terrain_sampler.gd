extends RefCounted

var world_radius: float = 92.0
var broad_noise: FastNoiseLite
var detail_noise: FastNoiseLite
var ridge_noise: FastNoiseLite
var moisture_noise: FastNoiseLite


func configure(radius: float, broad: FastNoiseLite, detail: FastNoiseLite, ridge: FastNoiseLite, moisture: FastNoiseLite) -> void:
	world_radius = radius
	broad_noise = broad
	detail_noise = detail
	ridge_noise = ridge
	moisture_noise = moisture


func river_center(z: float) -> float:
	return 20.0 + sin(z * 0.028) * 3.1 + sin(z * 0.071) * 0.85


func smooth_range(edge_a: float, edge_b: float, value: float) -> float:
	var t: float = clampf((value - edge_a) / maxf(0.001, edge_b - edge_a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _base_height_at(x: float, z: float) -> float:
	var distance_from_basin: float = Vector2(x - 8.0, z).length()
	var basin: float = -1.35 * (1.0 - clampf(distance_from_basin / 84.0, 0.0, 1.0))
	var broad: float = broad_noise.get_noise_2d(x, z) * 3.25
	var detail: float = detail_noise.get_noise_2d(x, z) * 0.34
	var ridge_signal: float = 1.0 - absf(ridge_noise.get_noise_2d(x, z))
	var ridge_mask: float = smooth_range(34.0, 88.0, distance_from_basin)
	var ridges: float = pow(clampf(ridge_signal, 0.0, 1.0), 2.35) * 4.4 * ridge_mask
	return basin + broad + detail + ridges


func height_at(x: float, z: float) -> float:
	var center_x: float = river_center(z)
	var river_distance: float = absf(x - center_x)
	var local_base: float = _base_height_at(x, z)
	var river_base: float = _base_height_at(center_x, z)
	# Keep the valley floor coherent across the river corridor. The original
	# independent broad noise could leave one bank lower than the waterline.
	var corridor_blend: float = (1.0 - smooth_range(5.0, 14.0, river_distance)) * 0.82
	var coherent_base: float = lerpf(local_base, river_base, corridor_blend)
	# Landmark foundations are deliberately level pads with broad, natural transitions.
	var shrine_anchor: Vector2 = Vector2(48.0, -49.0)
	var shrine_blend: float = 1.0 - smooth_range(4.0, 9.0, Vector2(x, z).distance_to(shrine_anchor))
	coherent_base = lerpf(coherent_base, _base_height_at(shrine_anchor.x, shrine_anchor.y), shrine_blend)
	var stone_circle_anchor: Vector2 = Vector2(-43.0, 34.0)
	var stone_circle_blend: float = 1.0 - smooth_range(5.5, 11.0, Vector2(x, z).distance_to(stone_circle_anchor))
	coherent_base = lerpf(coherent_base, _base_height_at(stone_circle_anchor.x, stone_circle_anchor.y), stone_circle_blend)
	var channel: float = -0.92 * (1.0 - smooth_range(2.2, 4.8, river_distance))
	var waterfall_zone: float = 1.0 - smooth_range(4.0, 12.0, river_distance)
	var waterfall_drop: float = -1.9 * smooth_range(39.0, 44.0, z) * waterfall_zone
	return coherent_base + channel + waterfall_drop

func moisture_at(x: float, z: float) -> float:
	return clampf(moisture_noise.get_noise_2d(x, z) * 0.5 + 0.5, 0.0, 1.0)


func surface_normal(x: float, z: float, sample_step: float = 0.5) -> Vector3:
	var left_height: float = height_at(x - sample_step, z)
	var right_height: float = height_at(x + sample_step, z)
	var near_height: float = height_at(x, z - sample_step)
	var far_height: float = height_at(x, z + sample_step)
	return Vector3(left_height - right_height, sample_step * 2.0, near_height - far_height).normalized()


func slope_at(x: float, z: float) -> float:
	return 1.0 - surface_normal(x, z).y


func terrain_color(x: float, z: float, elevation: float, local_slope: float = -1.0) -> Color:
	var variation: float = detail_noise.get_noise_2d(x * 1.35, z * 1.35)
	var moisture: float = moisture_at(x, z)
	var meadow: Color = Color(0.13, 0.23, 0.15).lerp(Color(0.30, 0.40, 0.23), clampf(variation * 0.5 + 0.5, 0.0, 1.0))
	var damp_moss: Color = Color(0.10, 0.22, 0.17)
	var ground: Color = meadow.lerp(damp_moss, moisture * 0.34)
	var river_distance: float = absf(x - river_center(z))
	var bank_blend: float = (1.0 - smooth_range(3.8, 8.5, river_distance)) * 0.42
	ground = ground.lerp(Color(0.39, 0.34, 0.23), bank_blend)
	var resolved_slope: float = local_slope if local_slope >= 0.0 else slope_at(x, z)
	var elevation_rock: float = clampf((elevation - 2.5) / 5.0, 0.0, 0.78)
	var slope_rock: float = smooth_range(0.16, 0.52, resolved_slope) * 0.48
	var rock_blend: float = clampf(maxf(elevation_rock, slope_rock), 0.0, 0.82)
	ground = ground.lerp(Color(0.39, 0.40, 0.38), rock_blend)
	var wet_moss_mask: float = smooth_range(0.48, 0.86, moisture) * (1.0 - smooth_range(0.22, 0.55, resolved_slope))
	ground = ground.lerp(Color(0.12, 0.25, 0.17), wet_moss_mask * 0.16)
	return ground


func slope_from_grid(samples: PackedFloat32Array, width: int, x_index: int, z_index: int, sample_spacing: float) -> float:
	if width < 2 or samples.size() != width * width:
		return 0.0
	var safe_x: int = clampi(x_index, 0, width - 1)
	var safe_z: int = clampi(z_index, 0, width - 1)
	var left_x: int = maxi(0, safe_x - 1)
	var right_x: int = mini(width - 1, safe_x + 1)
	var near_z: int = maxi(0, safe_z - 1)
	var far_z: int = mini(width - 1, safe_z + 1)
	var x_distance: float = maxf(sample_spacing, float(right_x - left_x) * sample_spacing)
	var z_distance: float = maxf(sample_spacing, float(far_z - near_z) * sample_spacing)
	var dx: float = (samples[safe_z * width + right_x] - samples[safe_z * width + left_x]) / x_distance
	var dz: float = (samples[far_z * width + safe_x] - samples[near_z * width + safe_x]) / z_distance
	var normal: Vector3 = Vector3(-dx, 1.0, -dz).normalized()
	return 1.0 - normal.y
