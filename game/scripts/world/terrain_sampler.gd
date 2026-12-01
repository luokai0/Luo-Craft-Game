extends RefCounted

var world_radius: float = 92.0
var broad_noise: FastNoiseLite
var detail_noise: FastNoiseLite
var ridge_noise: FastNoiseLite
var moisture_noise: FastNoiseLite
var warp_x_noise: FastNoiseLite
var warp_z_noise: FastNoiseLite


func configure_from_seed(seed_value: int, radius: float) -> void:
	var broad: FastNoiseLite = FastNoiseLite.new()
	broad.noise_type = FastNoiseLite.TYPE_SIMPLEX
	broad.frequency = 0.012
	broad.fractal_type = FastNoiseLite.FRACTAL_FBM
	broad.fractal_octaves = 4
	broad.fractal_lacunarity = 2.0
	broad.fractal_gain = 0.48
	broad.seed = seed_value

	var detail: FastNoiseLite = FastNoiseLite.new()
	detail.noise_type = FastNoiseLite.TYPE_SIMPLEX
	detail.frequency = 0.072
	detail.seed = seed_value + 101

	var ridge: FastNoiseLite = FastNoiseLite.new()
	ridge.noise_type = FastNoiseLite.TYPE_SIMPLEX
	ridge.frequency = 0.010
	ridge.fractal_type = FastNoiseLite.FRACTAL_FBM
	ridge.fractal_octaves = 3
	ridge.fractal_gain = 0.52
	ridge.seed = seed_value + 211

	var moisture: FastNoiseLite = FastNoiseLite.new()
	moisture.noise_type = FastNoiseLite.TYPE_SIMPLEX
	moisture.frequency = 0.008
	moisture.fractal_type = FastNoiseLite.FRACTAL_FBM
	moisture.fractal_octaves = 3
	moisture.seed = seed_value + 307

	var warp_x: FastNoiseLite = FastNoiseLite.new()
	warp_x.noise_type = FastNoiseLite.TYPE_SIMPLEX
	warp_x.frequency = 0.0052
	warp_x.fractal_type = FastNoiseLite.FRACTAL_FBM
	warp_x.fractal_octaves = 2
	warp_x.seed = seed_value + 401

	var warp_z: FastNoiseLite = FastNoiseLite.new()
	warp_z.noise_type = FastNoiseLite.TYPE_SIMPLEX
	warp_z.frequency = 0.0047
	warp_z.fractal_type = FastNoiseLite.FRACTAL_FBM
	warp_z.fractal_octaves = 2
	warp_z.seed = seed_value + 503

	configure(radius, broad, detail, ridge, moisture, warp_x, warp_z)


func configure(radius: float, broad: FastNoiseLite, detail: FastNoiseLite, ridge: FastNoiseLite, moisture: FastNoiseLite, warp_x: FastNoiseLite, warp_z: FastNoiseLite) -> void:
	world_radius = radius
	broad_noise = broad
	detail_noise = detail
	ridge_noise = ridge
	moisture_noise = moisture
	warp_x_noise = warp_x
	warp_z_noise = warp_z


func river_center(z: float) -> float:
	return 20.0 + sin(z * 0.028) * 3.1 + sin(z * 0.071) * 0.85


func smooth_range(edge_a: float, edge_b: float, value: float) -> float:
	var t: float = clampf((value - edge_a) / maxf(0.001, edge_b - edge_a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _base_height_at(x: float, z: float) -> float:
	var distance_from_basin: float = Vector2(x - 8.0, z).length()
	var basin: float = -1.45 * (1.0 - clampf(distance_from_basin / 86.0, 0.0, 1.0))
	# Two decorrelated, low-frequency warp fields bend the broad and ridged
	# landforms so the valley does not read as evenly scaled noise blobs.
	var warped_x: float = x + warp_x_noise.get_noise_2d(x, z) * 5.5
	var warped_z: float = z + warp_z_noise.get_noise_2d(x, z) * 5.5
	var broad: float = broad_noise.get_noise_2d(warped_x, warped_z) * 3.25
	var detail: float = detail_noise.get_noise_2d(x, z) * 0.26
	var ridge_signal: float = 1.0 - absf(ridge_noise.get_noise_2d(warped_x * 0.90, warped_z * 0.90))
	var ridge_mask: float = smooth_range(34.0, 88.0, distance_from_basin)
	var ridges: float = pow(clampf(ridge_signal, 0.0, 1.0), 2.35) * 4.4 * ridge_mask
	# A low, continuous perimeter shoulder closes the playable basin naturally.
	var perimeter_distance: float = Vector2(x, z).length()
	var perimeter_mask: float = smooth_range(world_radius * 0.76, world_radius * 0.99, perimeter_distance)
	var perimeter_rise: float = pow(perimeter_mask, 1.25) * 2.25
	return basin + broad + detail + ridges + perimeter_rise


func height_at(x: float, z: float) -> float:
	var center_x: float = river_center(z)
	var river_distance: float = absf(x - center_x)
	var local_base: float = _base_height_at(x, z)
	var river_base: float = _base_height_at(center_x, z)
	# Keep the valley floor coherent across the river corridor. The original
	# independent broad noise could leave one bank lower than the waterline.
	var corridor_blend: float = (1.0 - smooth_range(5.0, 14.0, river_distance)) * 0.82
	var coherent_base: float = lerpf(local_base, river_base, corridor_blend)
	# The starter clearing is a gently levelled meadow pad, not a flat platform.
	var spawn_pad_blend: float = 1.0 - smooth_range(4.5, 10.5, Vector2(x, z).length())
	coherent_base = lerpf(coherent_base, _base_height_at(0.0, 0.0), spawn_pad_blend)
	# Landmark foundations are deliberately level pads with broad, natural transitions.
	var shrine_anchor: Vector2 = Vector2(48.0, -49.0)
	var shrine_blend: float = 1.0 - smooth_range(4.0, 9.0, Vector2(x, z).distance_to(shrine_anchor))
	coherent_base = lerpf(coherent_base, _base_height_at(shrine_anchor.x, shrine_anchor.y), shrine_blend)
	var stone_circle_anchor: Vector2 = Vector2(-43.0, 34.0)
	var stone_circle_blend: float = 1.0 - smooth_range(5.5, 11.0, Vector2(x, z).distance_to(stone_circle_anchor))
	coherent_base = lerpf(coherent_base, _base_height_at(stone_circle_anchor.x, stone_circle_anchor.y), stone_circle_blend)
	var tower_anchor: Vector2 = Vector2(-18.0, -18.0)
	var tower_blend: float = 1.0 - smooth_range(4.5, 11.5, Vector2(x, z).distance_to(tower_anchor))
	coherent_base = lerpf(coherent_base, _base_height_at(tower_anchor.x, tower_anchor.y), tower_blend)
	var channel: float = -0.92 * (1.0 - smooth_range(2.2, 4.8, river_distance))
	var waterfall_zone: float = 1.0 - smooth_range(4.0, 12.0, river_distance)
	var waterfall_drop: float = -1.9 * smooth_range(39.0, 44.0, z) * waterfall_zone
	return coherent_base + channel + waterfall_drop

func moisture_at(x: float, z: float) -> float:
	var base_moisture: float = moisture_noise.get_noise_2d(x, z) * 0.5 + 0.5
	var river_distance: float = absf(x - river_center(z))
	var river_wetness: float = (1.0 - smooth_range(4.0, 25.0, river_distance)) * 0.28
	var basin_distance: float = Vector2(x - 8.0, z).length()
	var lowland_wetness: float = (1.0 - smooth_range(34.0, 90.0, basin_distance)) * 0.07
	return clampf(base_moisture * 0.78 + river_wetness + lowland_wetness, 0.0, 1.0)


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
	var meadow: Color = Color(0.20, 0.43, 0.18).lerp(Color(0.44, 0.66, 0.25), clampf(variation * 0.5 + 0.5, 0.0, 1.0))
	var damp_moss: Color = Color(0.12, 0.33, 0.25)
	var ground: Color = meadow.lerp(damp_moss, moisture * 0.34)
	var spawn_clearing: float = 1.0 - smooth_range(5.0, 15.0, Vector2(x, z).length())
	ground = ground.lerp(Color(0.32, 0.49, 0.20), spawn_clearing * 0.42)
	var river_distance: float = absf(x - river_center(z))
	var bank_blend: float = (1.0 - smooth_range(3.8, 8.5, river_distance)) * 0.42
	ground = ground.lerp(Color(0.56, 0.48, 0.30), bank_blend)
	var resolved_slope: float = local_slope if local_slope >= 0.0 else slope_at(x, z)
	var elevation_rock: float = clampf((elevation - 2.5) / 5.0, 0.0, 0.78)
	var slope_rock: float = smooth_range(0.16, 0.52, resolved_slope) * 0.48
	var rock_blend: float = clampf(maxf(elevation_rock, slope_rock), 0.0, 0.82)
	ground = ground.lerp(Color(0.52, 0.56, 0.59), rock_blend)
	var wet_moss_mask: float = smooth_range(0.48, 0.86, moisture) * (1.0 - smooth_range(0.22, 0.55, resolved_slope))
	ground = ground.lerp(Color(0.17, 0.38, 0.24), wet_moss_mask * 0.16)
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