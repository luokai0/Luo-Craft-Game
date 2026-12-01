extends SceneTree

const SaveSystem = preload("res://scripts/systems/save_system.gd")
const TerrainSampler = preload("res://scripts/world/terrain_sampler.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game_script: Script = load("res://scripts/game.gd") as Script
	if game_script == null:
		push_error("MAIN_GAME_SCRIPT_FAILED_TO_LOAD")
		quit(1)
		return
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		push_error("MAIN_SCENE_MISSING")
		quit(1)
		return
	var game: Node = packed.instantiate()
	if game == null or game.get_script() == null:
		push_error("MAIN_GAME_SCENE_SCRIPT_FAILED_TO_INSTANTIATE")
		quit(1)
		return
	root.add_child(game)
	await process_frame
	for _physics_step in range(30):
		await physics_frame
	var failures: Array[String] = []
	var tower_script: Script = load("res://scripts/systems/tower_progression.gd") as Script
	if tower_script == null:
		failures.append("100-stage tower progression system is missing")
	else:
		var tower: RefCounted = tower_script.new()
		if int(tower.call("get_max_floors")) != 100:
			failures.append("tower must expose exactly 100 floors")
		if not bool(tower.call("can_enter_floor", 1, 1)) or bool(tower.call("can_enter_floor", 2, 1)):
			failures.append("tower floor unlock gate is incorrect")
		if bool(tower.call("can_enter_floor", 101, 100)) or bool(tower.call("can_enter_floor", 0, 1)):
			failures.append("tower accepted an out-of-range floor")
		var first_theme: Dictionary = tower.call("floor_theme", 1)
		var tenth_theme: Dictionary = tower.call("floor_theme", 100)
		if str(first_theme.get("id", "")) != "verdant_awakening" or str(tenth_theme.get("id", "")) != "celestial_throne":
			failures.append("tower biome families do not cover the first and final floors")
		var seed_a: int = int(tower.call("floor_seed", 2026, 37))
		var seed_b: int = int(tower.call("floor_seed", 2026, 37))
		if seed_a != seed_b or seed_a == 0:
			failures.append("tower floor seeds are not deterministic")
		var completion: Dictionary = tower.call("complete_floor", 1, 1, [])
		if int(completion.get("highest_unlocked", 0)) != 2 or not completion.get("cleared", []).has(1):
			failures.append("clearing a tower floor did not unlock exactly the next floor")
		var repeated: Dictionary = tower.call("complete_floor", 1, 2, [1])
		if int(repeated.get("highest_unlocked", 0)) != 2 or repeated.get("newly_cleared", false):
			failures.append("replaying a cleared tower floor duplicated its progression reward")
		if not tower.has_method("floor_reward") or not tower.has_method("boss_scale_for_floor"):
			failures.append("tower is missing its final reward and boss scale contracts")
		else:
			var final_reward: Dictionary = tower.call("floor_reward", 100)
			if int(final_reward.get("astral_crown", 0)) != 1 or int(final_reward.get("tower_essence", 0)) < 1:
				failures.append("the hundredth floor is missing its unique legendary reward")
			if not tower.call("floor_reward", 0).is_empty():
				failures.append("invalid tower floor produced a reward")
			if float(tower.call("boss_scale_for_floor", 10)) <= 1.0 or float(tower.call("boss_scale_for_floor", 100)) <= float(tower.call("boss_scale_for_floor", 10)):
				failures.append("milestone and final tower bosses do not have distinct anime scale tiers")
	var stage_generator_script: Script = load("res://scripts/world/tower_stage_generator.gd") as Script
	if stage_generator_script == null:
		failures.append("tower miniature-world generator is missing")
	else:
		var stage_generator: RefCounted = stage_generator_script.new()
		var invalid_stage_layouts: int = 0
		var distinct_stage_layouts: Dictionary = {}
		for seed_index in range(200):
			var stage_floor: int = (seed_index % 100) + 1
			var stage_seed: int = seed_index * 7919 + 2026
			var stage_layout: Dictionary = stage_generator.call("generate_stage", stage_floor, stage_seed)
			if stage_layout.is_empty() or not bool(stage_generator.call("is_layout_connected", stage_layout)):
				invalid_stage_layouts += 1
				continue
			if not stage_layout.get("walkable", []).has(stage_layout.get("start")) or not stage_layout.get("walkable", []).has(stage_layout.get("exit")):
				invalid_stage_layouts += 1
			var signature: String = str(stage_layout.get("path", []))
			distinct_stage_layouts[signature] = true
		if invalid_stage_layouts > 0:
			failures.append("tower generator produced %d invalid layouts out of 200" % invalid_stage_layouts)
		if distinct_stage_layouts.size() < 150:
			failures.append("tower generator produced too few distinct deterministic layouts: %d/200" % distinct_stage_layouts.size())
		print("TOWER_STAGE_SWEEP seeds=200 unique=%d failures=%d" % [distinct_stage_layouts.size(), invalid_stage_layouts])
	_run_terrain_seed_sweep(failures)
	# A syntactically valid but structurally corrupt primary save must not mask
	# a valid rotating backup. This protects players after interrupted writes.
	var recovery_path: String = "user://save_recovery_test.json"
	var recovery_backup_path: String = recovery_path + ".bak"
	SaveSystem.save_atomic(recovery_path, {"version": 6, "marker": "older-good-save"})
	SaveSystem.save_atomic(recovery_path, {"version": 6, "marker": "newer-good-save"})
	var corrupt_primary: FileAccess = FileAccess.open(recovery_path, FileAccess.WRITE)
	corrupt_primary.store_string("{\"version\":\"not-a-version\",\"marker\":\"corrupt\"}")
	corrupt_primary.close()
	var recovered_data: Dictionary = SaveSystem.load_with_backup(recovery_path)
	if str(recovered_data.get("marker", "")) != "older-good-save":
		failures.append("save recovery accepted an invalid primary version instead of restoring the backup")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(recovery_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(recovery_backup_path))
	var active_renderer: String = RenderingServer.get_current_rendering_method()
	var world_sun: DirectionalLight3D = game.get("sun") as DirectionalLight3D
	if world_sun == null:
		failures.append("world key light is missing")
	var anime_sky: ShaderMaterial = game.get("sky_material") as ShaderMaterial
	if anime_sky == null or anime_sky.shader == null or anime_sky.shader.resource_path != "res://shaders/anime_sky.gdshader":
		failures.append("anime sky shader is missing or not wired to the live world")
	var anime_motes: MultiMeshInstance3D = game.get("anime_mote_instances") as MultiMeshInstance3D
	if anime_motes == null or anime_motes.multimesh == null or anime_motes.multimesh.instance_count < 24:
		failures.append("anime atmospheric motes are missing")
	var player_visual: Node3D = game.get("player_visual_root") as Node3D
	if player_visual == null or player_visual.get_node_or_null("AnimeIrisLeft") == null or player_visual.get_node_or_null("AnimeHairCap") == null:
		failures.append("player anime face and hair details are missing")
	var tower_system: Node = game.get("tower_system") as Node
	if tower_system == null:
		failures.append("physical 100-stage tower system is not attached to the live valley")
	else:
		if not bool(tower_system.call("has_landmark")):
			failures.append("anime tower landmark is missing from Mosslight Valley")
		var tower_gate: Node3D = tower_system.call("get_gate_interaction_node") as Node3D
		if tower_gate == null or not tower_gate.has_meta("tower_gate"):
			failures.append("tower entrance gate is not physically interactive")
		if int(tower_system.call("get_highest_unlocked")) != 1:
			failures.append("new tower progression must begin with floor 1 unlocked")
		var tower_player: CharacterBody3D = game.get("player") as CharacterBody3D
		var valley_position_before_tower: Vector3 = tower_player.global_position if tower_player != null else Vector3.ZERO
		if not bool(tower_system.call("enter_floor", 1)):
			failures.append("tower gate could not enter the first unlocked miniature world")
		else:
			var stage_root: Node3D = tower_system.get("stage_root") as Node3D
			if stage_root == null or stage_root.get_node_or_null("StageGroundCollision") == null:
				failures.append("tower floor did not build its floating-world ground and collision")
			var stage_ground: Node3D = stage_root.get_node_or_null("StageGroundCollision") as Node3D if stage_root != null else null
			if stage_ground == null or stage_ground.get_child_count() < 10:
				failures.append("tower miniature-world path does not have enough individual collision platforms")
			if not tower_system.has_method("_recover_from_stage_fall"):
				failures.append("tower stage is missing its void-fall recovery safety")
			elif tower_player != null:
				tower_player.global_position.y = 980.0
				tower_system.call("_recover_from_stage_fall")
				if tower_player.global_position.y < 990.0:
					failures.append("falling off a tower world did not return the player to the safe entrance")
			if tower_player == null or tower_player.global_position.y < 900.0:
				failures.append("tower entrance did not safely transfer the player into the stage world")
			tower_system.call("_on_guardian_defeated", "tower_guardian_001")
			var sigil: Node3D = stage_root.get_node_or_null("FloorSigilInteraction") as Node3D if stage_root != null else null
			if sigil == null:
				failures.append("tower floor is missing its conquerable sigil")
			else:
				tower_system.call("handle_interaction", sigil)
			var next_floor_gate: Node3D = stage_root.get_node_or_null("StageNextFloorPortal_Interaction") as Node3D if stage_root != null else null
			if next_floor_gate == null or not next_floor_gate.has_meta("tower_next_floor"):
				failures.append("conquered tower floor is missing its onward portal")
			else:
				tower_system.call("handle_interaction", next_floor_gate)
				if int(tower_system.get("active_floor")) != 2 or str(tower_system.get("stage_root").name) != "TowerStage_002":
					failures.append("onward portal did not transition directly to the next unlocked world")
			if int(tower_system.call("get_highest_unlocked")) != 2 or not tower_system.call("get_cleared_floors").has(1):
				failures.append("claiming the first tower sigil did not unlock floor 2")
			tower_system.call("return_to_valley")
			if bool(tower_system.call("is_inside_tower")):
				failures.append("tower return portal did not exit the stage world")
			if tower_player != null and tower_player.global_position.distance_to(valley_position_before_tower) > 0.05:
				failures.append("tower return portal did not restore the exact valley position")
			if not tower_system.has_method("cycle_floor_selection") or not tower_system.has_method("get_selected_floor"):
				failures.append("tower is missing its replayable floor selection controls")
			else:
				tower_system.call("cycle_floor_selection", -1)
				if int(tower_system.call("get_selected_floor")) != 1:
					failures.append("tower floor selector could not select a previously cleared floor")
				tower_system.call("cycle_floor_selection", 1)
				if int(tower_system.call("get_selected_floor")) != 2:
					failures.append("tower floor selector could not return to the newest unlocked floor")
	var field_journal: Label = game.get("quest_label") as Label
	if field_journal == null or field_journal.name != "FieldQuestTracker":
		failures.append("field journal quest tracker is missing")
	if not game.has_method("_update_field_quest") or not game.has_method("_update_combat_timers"):
		failures.append("combat progression update hooks are missing")
	var hostiles: Array = game.get("hostile_agents")
	if hostiles.size() != 3:
		failures.append("the opening world does not contain three seeded Duskfang encounters")
	elif hostiles[0] == null or not hostiles[0].has_method("take_damage"):
		failures.append("Duskfang enemy is missing its combat damage contract")
	else:
		var enemy_before: float = float(hostiles[0].get("health"))
		var enemy_hit: bool = bool(hostiles[0].call("take_damage", 10.0, game.get("player")))
		if not enemy_hit or float(hostiles[0].get("health")) >= enemy_before:
			failures.append("Duskfang did not accept and apply player damage")
	if hostiles.size() > 0 and hostiles[0] != null:
		var reaction_method: bool = hostiles[0].has_method("apply_hit_reaction")
		if not reaction_method:
			failures.append("Duskfang impact reaction contract is missing")
	if player_visual != null and player_visual.get_node_or_null("AnimeHairPivot_0/AnimeHairLock_0") == null:
		failures.append("player animated anime hair lock is missing")
	var anime_camera_pivot: Node3D = game.get("camera_pivot") as Node3D
	if anime_camera_pivot == null or not anime_camera_pivot.top_level or not bool(game.get("camera_follow_initialized")):
		failures.append("third-person camera is not using the detached smooth-follow rig")
	elif player_visual.get_node_or_null("AnimeAdventurerCoat/AnimeInkOutline") == null:
		failures.append("player anime ink outline is missing")
	var flowers: MultiMeshInstance3D = game.get("wildflower_instances") as MultiMeshInstance3D
	if flowers == null or not (flowers.material_override is ShaderMaterial):
		failures.append("wildflowers are missing their wind animation material")
	var character_screen: Control = game.get("character_screen") as Control
	if character_screen == null or not character_screen.has_method("animate_open") or not character_screen.has_method("animate_close"):
		failures.append("character screen is missing coordinated open/close animations")
	var initial_wind: float = float(game.get("wind_clock"))
	game.call("_update_world_ambience", 0.25)
	if float(game.get("wind_clock")) <= initial_wind:
		failures.append("world ambience clock did not advance")
	elif active_renderer == "gl_compatibility" and world_sun.shadow_enabled:
		failures.append("Compatibility fallback must keep directional shadows disabled")
	elif active_renderer == "mobile" and not world_sun.shadow_enabled:
		failures.append("Vulkan Mobile renderer should enable the optimized single-sun shadow pass")
	var sampler: RefCounted = game.get("terrain_sampler") as RefCounted
	if sampler == null:
		failures.append("authoritative TerrainSampler was not initialized")
	else:
		var sample_points: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(48.0, -49.0), Vector2(-43.0, 34.0), Vector2(78.0, 72.0)]
		for sample_point in sample_points:
			var sampler_height: float = float(sampler.call("height_at", sample_point.x, sample_point.y))
			var game_height: float = float(game.call("_height_at", sample_point.x, sample_point.y))
			if absf(sampler_height - game_height) > 0.00001:
				failures.append("terrain sampler and world height wrapper disagree")
			var sample_normal: Vector3 = sampler.call("surface_normal", sample_point.x, sample_point.y)
			if sample_normal.y <= 0.0 or absf(sample_normal.length() - 1.0) > 0.001:
				failures.append("terrain sampler returned an invalid surface normal")
			var sample_color: Color = sampler.call("terrain_color", sample_point.x, sample_point.y, sampler_height)
			if sample_color.r < 0.0 or sample_color.g < 0.0 or sample_color.b < 0.0 or sample_color.r > 1.0 or sample_color.g > 1.0 or sample_color.b > 1.0:
				failures.append("terrain biome color mask escaped normalized color bounds")
	var terrain_segments_for_slope: int = int(game.get("TERRAIN_SEGMENTS"))
	var terrain_grid_width: int = terrain_segments_for_slope + 1
	var terrain_grid_spacing: float = float(game.get("WORLD_RADIUS")) * 2.0 / float(terrain_segments_for_slope)
	var terrain_heightmap_for_slope: HeightMapShape3D = (game.get_node("World/ValleyTerrain/TerrainCollision") as CollisionShape3D).shape as HeightMapShape3D
	var cached_height_samples: PackedFloat32Array = terrain_heightmap_for_slope.map_data
	for grid_sample in [Vector2i(64, 64), Vector2i(128, 128), Vector2i(194, 59), Vector2i(32, 210)]:
		var grid_x: float = -float(game.get("WORLD_RADIUS")) + float(grid_sample.x) * terrain_grid_spacing
		var grid_z: float = -float(game.get("WORLD_RADIUS")) + float(grid_sample.y) * terrain_grid_spacing
		var cached_slope: float = float(sampler.call("slope_from_grid", cached_height_samples, terrain_grid_width, grid_sample.x, grid_sample.y, terrain_grid_spacing))
		var sampled_normal: Vector3 = sampler.call("surface_normal", grid_x, grid_z, terrain_grid_spacing)
		var sampled_slope: float = 1.0 - sampled_normal.y
		if absf(cached_slope - sampled_slope) > 0.0001:
			failures.append("cached terrain slope does not match authoritative sampler at grid sample %s" % str(grid_sample))
			break
	if game.get_node_or_null("World/ValleyTerrain") == null:
		failures.append("terrain was not created")
	else:
		var terrain_surface_visual: MeshInstance3D = game.get_node("World/ValleyTerrain/TerrainSurface") as MeshInstance3D
		if not (terrain_surface_visual.material_override is ShaderMaterial):
			failures.append("terrain is missing its procedural ground-detail material")
		else:
			var terrain_shader_material: ShaderMaterial = terrain_surface_visual.material_override as ShaderMaterial
			if terrain_shader_material.shader == null:
				failures.append("procedural terrain shader resource failed to load")
		var terrain_surface_arrays: Array = (terrain_surface_visual.mesh as ArrayMesh).surface_get_arrays(0)
		var terrain_surface_vertices: PackedVector3Array = terrain_surface_arrays[Mesh.ARRAY_VERTEX]
		var terrain_surface_uvs: PackedVector2Array = terrain_surface_arrays[Mesh.ARRAY_TEX_UV]
		if terrain_surface_uvs.size() != terrain_surface_vertices.size():
			failures.append("terrain world-space UVs are missing or misaligned with its heightfield vertices")
	if game.get_node_or_null("World/Player") == null:
		failures.append("player was not created")
	var configured_orientation: int = int(ProjectSettings.get_setting("display/window/handheld/orientation", 1))
	if configured_orientation != DisplayServer.SCREEN_LANDSCAPE:
		failures.append("Android project orientation is not landscape")
	var spawned_player: CharacterBody3D = game.get_node("World/Player") as CharacterBody3D
	var terrain_body: StaticBody3D = game.get_node("World/ValleyTerrain") as StaticBody3D
	var terrain_collision: CollisionShape3D = terrain_body.get_node_or_null("TerrainCollision") as CollisionShape3D
	if terrain_collision == null or terrain_collision.shape == null:
		failures.append("valley terrain has no active collision shape")
	var terrain_visual: MeshInstance3D = terrain_body.get_node_or_null("TerrainSurface") as MeshInstance3D
	if terrain_visual == null:
		failures.append("valley terrain render mesh is missing")
	elif terrain_visual.mesh == null or not (terrain_visual.mesh is ArrayMesh):
		failures.append("valley terrain render mesh is not an ArrayMesh")
	else:
		var terrain_arrays: Array = (terrain_visual.mesh as ArrayMesh).surface_get_arrays(0)
		var terrain_vertices: PackedVector3Array = terrain_arrays[Mesh.ARRAY_VERTEX]
		var terrain_normals: PackedVector3Array = terrain_arrays[Mesh.ARRAY_NORMAL]
		var terrain_indices: PackedInt32Array = terrain_arrays[Mesh.ARRAY_INDEX]
		var terrain_segments: int = int(game.get("TERRAIN_SEGMENTS"))
		var terrain_width: int = terrain_segments + 1
		var expected_grid_vertices: int = terrain_width * terrain_width
		var expected_triangle_indices: int = terrain_segments * terrain_segments * 6
		if terrain_vertices.size() != expected_grid_vertices:
			failures.append("terrain grid vertices are not shared across neighboring cells")
		if terrain_indices.size() != expected_triangle_indices:
			failures.append("terrain grid index buffer does not cover every heightfield triangle")
		if terrain_normals.size() != terrain_vertices.size():
			failures.append("terrain smooth-normal data does not match its indexed vertices")
		else:
			var min_normal_y: float = 1.0
			var min_normal_length: float = INF
			var max_normal_length: float = 0.0
			for normal in terrain_normals:
				min_normal_y = minf(min_normal_y, normal.y)
				min_normal_length = minf(min_normal_length, normal.length())
				max_normal_length = maxf(max_normal_length, normal.length())
			if min_normal_y <= 0.0 or min_normal_length < 0.98 or max_normal_length > 1.02:
				failures.append("terrain normals invalid: min_y=%.4f min_length=%.4f max_length=%.4f first=%s" % [min_normal_y, min_normal_length, max_normal_length, str(terrain_normals[0])])
		if terrain_collision != null and terrain_collision.shape is HeightMapShape3D:
			var terrain_heightmap: HeightMapShape3D = terrain_collision.shape as HeightMapShape3D
			var collider_heights: PackedFloat32Array = terrain_heightmap.map_data
			var expected_sample_spacing: float = (float(game.get("WORLD_RADIUS")) * 2.0) / float(terrain_segments)
			if terrain_heightmap.map_width != terrain_width or terrain_heightmap.map_depth != terrain_width:
				failures.append("terrain collision heightmap dimensions do not match the rendered grid")
			if collider_heights.size() != terrain_vertices.size():
				failures.append("terrain collision sample count does not match rendered height samples")
			else:
				var maximum_coordinate_mapped_delta: float = 0.0
				var maximum_grid_position_error: float = 0.0
				var terrain_extent: float = float(game.get("WORLD_RADIUS"))
				for vertex in terrain_vertices:
					var mapped_x: int = clampi(roundi((vertex.x + terrain_extent) / expected_sample_spacing), 0, terrain_segments)
					var mapped_z: int = clampi(roundi((vertex.z + terrain_extent) / expected_sample_spacing), 0, terrain_segments)
					var expected_x: float = -terrain_extent + float(mapped_x) * expected_sample_spacing
					var expected_z: float = -terrain_extent + float(mapped_z) * expected_sample_spacing
					maximum_grid_position_error = maxf(maximum_grid_position_error, Vector2(vertex.x - expected_x, vertex.z - expected_z).length())
					var mapped_index: int = mapped_z * terrain_width + mapped_x
					maximum_coordinate_mapped_delta = maxf(maximum_coordinate_mapped_delta, absf(collider_heights[mapped_index] - vertex.y))
				if maximum_coordinate_mapped_delta > 0.0001 or maximum_grid_position_error > 0.0001:
					failures.append("terrain spatial parity mismatch height=%.5f m grid=%.5f m" % [maximum_coordinate_mapped_delta, maximum_grid_position_error])
			if absf(terrain_collision.scale.x - expected_sample_spacing) > 0.0001 or absf(terrain_collision.scale.z - expected_sample_spacing) > 0.0001:
				failures.append("terrain collision sample spacing does not match the rendered grid")
			if terrain_collision.position.length() > 0.0001:
				failures.append("terrain collision heightmap is offset from the rendered terrain")
		else:
			failures.append("terrain collision is not backed by a HeightMapShape3D")
	if (terrain_body.collision_layer & 1) == 0 or (spawned_player.collision_mask & 1) == 0:
		failures.append("player collision mask does not include the terrain layer")
	if spawned_player.get_node_or_null("BodyCollision") == null:
		failures.append("player body capsule collision is missing")
	var camera_pivot: Node3D = spawned_player.get_node("CameraPivot") as Node3D
	var camera_arm: Node3D = camera_pivot.get_node("CameraArm") as Node3D
	var gameplay_camera: Camera3D = camera_arm.get_node("ThirdPersonCamera") as Camera3D
	var camera_collision_ray: RayCast3D = camera_arm.get_node("CameraCollisionRay") as RayCast3D
	if camera_arm.rotation_degrees.x > -24.0 or camera_arm.rotation_degrees.x < -55.0:
		failures.append("third-person camera must start above the player with a safe downward orbit range")
	if absf(gameplay_camera.rotation_degrees.x) > 0.1:
		failures.append("camera pitch must be owned by the camera boom, not double-applied on the camera")
	if gameplay_camera.position.z < 7.0:
		failures.append("third-person camera is not positioned behind the player at the intended follow distance")
	if not gameplay_camera.current:
		failures.append("third-person camera is not the active gameplay camera")
	if not camera_collision_ray.enabled or camera_collision_ray.target_position.z < 7.0:
		failures.append("third-person camera collision ray is missing or has an invalid reach")
	if (camera_collision_ray.collision_mask & 1) == 0:
		failures.append("camera collision ray does not test world geometry")
	var body_collision: CollisionShape3D = spawned_player.get_node("BodyCollision") as CollisionShape3D
	var player_capsule: CapsuleShape3D = body_collision.shape as CapsuleShape3D
	if player_capsule == null or player_capsule.height < 3.0 or absf(body_collision.position.y - player_capsule.height * 0.5) > 0.02:
		failures.append("player collision capsule does not enclose the taller horned avatar while staying foot-grounded")
	var avatar: Node3D = spawned_player.get_node_or_null("HornedKangarooMan") as Node3D
	if avatar == null:
		failures.append("custom horned kangaroo-man avatar is missing")
	else:
		var torso_part: MeshInstance3D = avatar.get_node_or_null("Torso") as MeshInstance3D
		var head_part: MeshInstance3D = avatar.get_node_or_null("Head") as MeshInstance3D
		var left_horn: MeshInstance3D = avatar.get_node_or_null("HornLeft") as MeshInstance3D
		var right_horn: MeshInstance3D = avatar.get_node_or_null("HornRight") as MeshInstance3D
		var left_leg: Node3D = avatar.get_node_or_null("KangarooLegLeft") as Node3D
		var right_leg: Node3D = avatar.get_node_or_null("KangarooLegRight") as Node3D
		if torso_part == null or head_part == null or left_horn == null or right_horn == null or left_leg == null or right_leg == null:
			failures.append("avatar is missing a required humanoid, forehead-horn or kangaroo-leg component")
		else:
			var torso_material: StandardMaterial3D = torso_part.material_override as StandardMaterial3D
			var horn_material: StandardMaterial3D = left_horn.material_override as StandardMaterial3D
			var thigh_part: MeshInstance3D = left_leg.get_node_or_null("PowerThigh") as MeshInstance3D
			var thigh_material: StandardMaterial3D = thigh_part.material_override as StandardMaterial3D if thigh_part != null else null
			if torso_material == null or torso_material.albedo_color.r < 0.88 or torso_material.albedo_color.g < 0.88 or torso_material.albedo_color.b < 0.88:
				failures.append("avatar body is not the requested white colour")
			if horn_material == null or horn_material.albedo_color.r > 0.08 or horn_material.albedo_color.g > 0.08 or horn_material.albedo_color.b > 0.08:
				failures.append("forehead horns are not black")
			if thigh_material == null or thigh_material.albedo_color.r < 0.18 or thigh_material.albedo_color.r > 0.48 or thigh_material.albedo_color.g > thigh_material.albedo_color.r * 0.8:
				failures.append("kangaroo hind legs are not brown")
			var left_fur: MultiMeshInstance3D = left_leg.get_node_or_null("FurTufts") as MultiMeshInstance3D
			var right_fur: MultiMeshInstance3D = right_leg.get_node_or_null("FurTufts") as MultiMeshInstance3D
			if left_fur == null or right_fur == null or left_fur.multimesh.instance_count < 60 or right_fur.multimesh.instance_count < 60:
				failures.append("brown kangaroo legs are missing their instanced hairy surface detail")
			if str(avatar.get_meta("avatar_design", "")) != "white_body_black_forehead_horns_brown_hairy_kangaroo_legs":
				failures.append("avatar design metadata does not match the requested silhouette")
	var spawn_height: float = float(game.call("_height_at", spawned_player.position.x, spawned_player.position.z))
	if absf(spawned_player.position.y - spawn_height) > 0.30:
		failures.append("player spawn is not grounded at the terrain surface")
	if not spawned_player.is_on_floor():
		failures.append("player did not establish floor contact with ValleyTerrain after 30 physics frames")
	# World time must advance the persistent day counter, including multi-day catch-up.
	var original_day: int = int(game.get("world_day"))
	var original_time: float = float(game.get("world_time"))
	game.set("world_day", 8)
	game.set("world_time", 0.95)
	game.call("_advance_world_clock", float(game.get("DAY_LENGTH_SECONDS")) * 1.2)
	if int(game.get("world_day")) != 10:
		failures.append("world day counter did not advance across multiple completed day cycles")
	if absf(float(game.get("world_time")) - 0.15) > 0.001:
		failures.append("world clock did not preserve the fractional time after rollover")
	game.set("world_day", original_day)
	game.set("world_time", original_time)
	game.call("_update_day_cycle")

	var ground_query := PhysicsRayQueryParameters3D.create(
		Vector3(0.0, spawn_height + 4.0, 0.0),
		Vector3(0.0, spawn_height - 4.0, 0.0),
		1
	)
	var ground_hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(ground_query)
	if ground_hit.is_empty() or ground_hit.get("collider") != terrain_body:
		failures.append("terrain collision ray does not hit ValleyTerrain at the player spawn")
	# HUD buttons occupy this right-side region. _input must not capture their
	# touch before GUI Controls can consume it.
	var hud_touch := InputEventScreenTouch.new()
	hud_touch.index = 7
	hud_touch.position = Vector2(1030.0, 430.0)
	hud_touch.pressed = true
	game.call("_input", hud_touch)
	if int(game.get("active_look_touch")) != -1:
		failures.append("HUD button touch was incorrectly captured as camera-look input")
	game.call("_unhandled_input", hud_touch)
	if int(game.get("active_look_touch")) != 7:
		failures.append("unhandled world touch did not begin camera-look input")
	var starting_yaw: float = camera_pivot.rotation.y
	var starting_pitch: float = camera_arm.rotation_degrees.x
	var look_drag: InputEventScreenDrag = InputEventScreenDrag.new()
	look_drag.index = 7
	look_drag.position = Vector2(1110.0, 390.0)
	look_drag.relative = Vector2(80.0, -30.0)
	game.call("_unhandled_input", look_drag)
	if is_equal_approx(camera_pivot.rotation.y, starting_yaw):
		failures.append("touch-drag camera orbit did not change the third-person yaw")
	if is_equal_approx(camera_arm.rotation_degrees.x, starting_pitch):
		failures.append("touch-drag camera orbit did not change the third-person elevation")
	if camera_arm.rotation_degrees.x > -8.0 or camera_arm.rotation_degrees.x < -55.0:
		failures.append("touch-drag camera orbit escaped its safe overhead pitch limits")
	hud_touch.pressed = false
	game.call("_unhandled_input", hud_touch)
	if int(game.get("active_look_touch")) != -1:
		failures.append("camera-look touch was not released")
	# Left-thumb floating joystick must drive the actual player body, not only its visual knob.
	var move_touch := InputEventScreenTouch.new()
	move_touch.index = 4
	move_touch.position = Vector2(190.0, 520.0)
	move_touch.pressed = true
	game.call("_unhandled_input", move_touch)
	if int(game.get("active_joystick_touch")) != 4:
		failures.append("left-side touch did not acquire the movement joystick")
	var move_drag := InputEventScreenDrag.new()
	move_drag.index = 4
	move_drag.position = Vector2(250.0, 520.0)
	move_drag.relative = Vector2(60.0, 0.0)
	game.call("_unhandled_input", move_drag)
	if Vector2(game.get("joystick_vector")).x < 0.9:
		failures.append("floating joystick did not map thumb travel to movement input: vector=%s origin=%s" % [str(game.get("joystick_vector")), str(game.get("joystick_origin"))])
	var player_position_before_touch_move: Vector3 = spawned_player.global_position
	for _move_step in range(8):
		await physics_frame
	if spawned_player.global_position.distance_to(player_position_before_touch_move) < 0.08:
		failures.append("touch joystick input did not move the actual CharacterBody3D")
	move_touch.pressed = false
	game.call("_unhandled_input", move_touch)
	if int(game.get("active_joystick_touch")) != -1 or Vector2(game.get("joystick_vector")).length() > 0.001:
		failures.append("movement touch release did not clear joystick input")
	# Jump is buffered then consumed by the physics controller while grounded.
	spawned_player.global_position = Vector3(0.0, spawn_height + 0.20, 0.0)
	spawned_player.velocity = Vector3.ZERO
	game.set("jump_buffer_remaining", 0.0)
	await physics_frame
	game.call("_jump")
	if float(game.get("jump_buffer_remaining")) <= 0.0:
		failures.append("jump button did not set the jump input buffer")
	await physics_frame
	if spawned_player.velocity.y < 6.5:
		failures.append("grounded buffered jump did not reach the player body")
	spawned_player.global_position = Vector3(0.0, spawn_height + 0.20, 0.0)
	spawned_player.velocity = Vector3.ZERO
	game.set("jump_buffer_remaining", 0.0)
	await physics_frame
	if game.get("action_button") == null or game.get("tools_panel") == null:
		failures.append("contextual action button or tools tray is missing")
	if game.get_node_or_null("HUDLayer/MobileHUD/JoystickBase") == null:
		failures.append("floating movement joystick is missing from the HUD")
	# A menu opened while the movement finger is down must clear stale input.
	game.set("active_joystick_touch", 3)
	game.set("joystick_vector", Vector2(1.0, 0.0))
	game.call("_toggle_inventory")
	if int(game.get("active_joystick_touch")) != -1 or Vector2(game.get("joystick_vector")).length() > 0.001:
		failures.append("opening inventory did not clear active movement touch")
	game.call("_toggle_inventory")
	game.call("_toggle_tools")
	if not bool(game.get("is_paused")) or not bool((game.get("tools_panel") as Control).visible):
		failures.append("tools tray did not pause gameplay and open")
	game.call("_toggle_tools")
	if bool(game.get("is_paused")) or bool((game.get("tools_panel") as Control).visible):
		failures.append("closing tools tray did not resume gameplay")
	# The player must never leave the finite terrain or remain below its surface.
	var safe_radius: float = float(game.get("WORLD_RADIUS")) - 4.0
	spawned_player.global_position = Vector3(safe_radius + 30.0, spawn_height, 0.0)
	spawned_player.velocity = Vector3(5.0, 0.0, 0.0)
	game.call("_constrain_player_to_world")
	if Vector2(spawned_player.global_position.x, spawned_player.global_position.z).length() > safe_radius + 0.01:
		failures.append("player escaped the generated world boundary")
	if absf(spawned_player.velocity.x) > 0.01 or absf(spawned_player.velocity.z) > 0.01:
		failures.append("world boundary did not stop outward player velocity")
	spawned_player.global_position = Vector3(0.0, spawn_height - 20.0, 0.0)
	spawned_player.velocity = Vector3(0.0, -12.0, 0.0)
	game.call("_constrain_player_to_world")
	if spawned_player.global_position.y < spawn_height - 0.01 or spawned_player.velocity.length() > 0.01:
		failures.append("fall recovery did not return player to safe grounded spawn")
	spawned_player.global_position = Vector3(0.0, spawn_height + 0.20, 0.0)
	spawned_player.velocity = Vector3.ZERO
	if spawned_player.get_node_or_null("HornedKangarooMan/Torso") == null or spawned_player.get_node_or_null("HornedKangarooMan/HornLeft") == null:
		failures.append("player visual root is missing the horned humanoid avatar")
	if game.get("player_arm_pivots").size() != 2 or game.get("player_leg_pivots").size() != 2:
		failures.append("player walk-cycle limb pivots are incomplete")
	if game.get_tree().get_nodes_in_group("harvestable").size() < 60:
		failures.append("resource population is unexpectedly small")
	if game.get_tree().get_nodes_in_group("wildlife").size() < 4:
		failures.append("valley wildlife population is missing")
	if game.get("wildlife_agents").size() < 4:
		failures.append("wildlife animation agents are missing")
	else:
		var first_deer: Dictionary = game.get("wildlife_agents")[0]
		if (first_deer.get("leg_pivots", []) as Array).size() != 4:
			failures.append("deer locomotion rig is incomplete")
	var ground_details: MultiMeshInstance3D = game.get_node("World/GroundDetails") as MultiMeshInstance3D
	if ground_details.multimesh.instance_count < 400:
		failures.append("instanced ground detail population is missing")
	var meadow_pool: Array = game.get("meadow_candidate_points") as Array
	if meadow_pool.size() < 180:
		failures.append("open meadow candidate pool is too small for stable flower distribution")
	var grass_points: Array = ground_details.get_meta("placement_points", []) as Array
	if not ground_details.multimesh.use_colors:
		failures.append("meadow grass must use per-instance biome color variation")
	if not (ground_details.material_override is ShaderMaterial):
		failures.append("meadow grass is missing its shared wind-sway shader material")
	else:
		var grass_sway_material: ShaderMaterial = ground_details.material_override as ShaderMaterial
		if grass_sway_material.shader == null or grass_sway_material.shader.resource_path != "res://shaders/foliage_sway.gdshader":
			failures.append("meadow grass is not using the shared Compatibility-safe foliage sway shader")
	if grass_points.size() != ground_details.multimesh.instance_count:
		failures.append("meadow grass placement diagnostics do not match the rendered instance count")
	for grass_point_value in grass_points:
		if not bool(game.call("_is_meadow_detail_point_valid", grass_point_value)):
			failures.append("grass detail escaped the open meadow biome mask")
			break
	var wildflowers: MultiMeshInstance3D = game.get_node("World/WildflowerDrifts") as MultiMeshInstance3D
	if wildflowers == null or wildflowers.multimesh.instance_count < 150:
		failures.append("wildflower ground-cover family is missing")
	else:
		var flower_points: Array = wildflowers.get_meta("placement_points", []) as Array
		if flower_points.size() != wildflowers.multimesh.instance_count:
			failures.append("wildflower placement diagnostics do not match the rendered instance count")
		for i in range(flower_points.size()):
			var flower_point: Vector2 = flower_points[i]
			if not bool(game.call("_is_meadow_detail_point_valid", flower_point)):
				failures.append("wildflower escaped the open meadow biome mask")
				break
			for j in range(i + 1, flower_points.size()):
				if flower_point.distance_to(flower_points[j]) < 1.34:
					failures.append("wildflower drifts violate their minimum spacing")
					break
	if not (game.get("water_material") is ShaderMaterial):
		failures.append("river water is missing its Compatibility-safe animated shader")
	else:
		var river_shader_material: ShaderMaterial = game.get("water_material") as ShaderMaterial
		if river_shader_material.shader == null:
			failures.append("river water shader resource failed to load")
	var river_shader_source: String = FileAccess.get_file_as_string("res://shaders/river_water.gdshader")
	if not river_shader_source.contains("vec2(TIME * flow_speed, 0.0)"):
		failures.append("river water animation is not flowing along the river's longitudinal UV axis")
	var river_visual: MeshInstance3D = game.get_node_or_null("World/MosslightRiver") as MeshInstance3D
	if river_visual == null or not (river_visual.mesh is ArrayMesh):
		failures.append("river mesh is missing or has no ArrayMesh")
	else:
		var river_arrays: Array = (river_visual.mesh as ArrayMesh).surface_get_arrays(0)
		var river_vertices: PackedVector3Array = river_arrays[Mesh.ARRAY_VERTEX]
		var river_normals: PackedVector3Array = river_arrays[Mesh.ARRAY_NORMAL]
		var river_indices: PackedInt32Array = river_arrays[Mesh.ARRAY_INDEX]
		if river_vertices.size() != 387 or river_indices.size() != 1536:
			failures.append("river surface is not a shared three-lane indexed water ribbon")
		else:
			for row in range(129):
				var z_sample: float = -88.0 + float(row) * (176.0 / 128.0)
				var center_x_sample: float = float(game.call("_river_center", z_sample))
				var left_width_sample: float = float(game.call("_river_bank_distance_at", z_sample, -1.0))
				var right_width_sample: float = float(game.call("_river_bank_distance_at", z_sample, 1.0))
				var water_level_sample: float = float(game.call("_height_at", center_x_sample, z_sample)) + 0.52
				var row_vertices: Array[Vector3] = []
				for vertex in river_vertices:
					if absf(vertex.z - z_sample) < 0.0001:
						row_vertices.append(vertex)
				if row_vertices.size() != 3:
					failures.append("river row %d does not contain exactly three spatially aligned vertices" % row)
					break
				var row_min_y: float = INF
				var row_max_y: float = -INF
				var row_min_x: float = INF
				var row_max_x: float = -INF
				for vertex in row_vertices:
					row_min_y = minf(row_min_y, vertex.y)
					row_max_y = maxf(row_max_y, vertex.y)
					row_min_x = minf(row_min_x, vertex.x)
					row_max_x = maxf(row_max_x, vertex.x)
				if absf(row_min_y - water_level_sample) > 0.001 or absf(row_max_y - water_level_sample) > 0.001:
					failures.append("river row %d water surface varies across the channel: min=%.4f max=%.4f expected=%.4f" % [row, row_min_y, row_max_y, water_level_sample])
					break
				if absf(row_min_x - (center_x_sample - left_width_sample)) > 0.001 or absf(row_max_x - (center_x_sample + right_width_sample)) > 0.001:
					failures.append("river row %d shoreline width does not match the terrain-derived bank position" % row)
					break
				var left_shore_height: float = float(game.call("_height_at", row_min_x, z_sample))
				var right_shore_height: float = float(game.call("_height_at", row_max_x, z_sample))
				if absf(left_shore_height - water_level_sample) > 0.06 or absf(right_shore_height - water_level_sample) > 0.06:
					failures.append("river row %d water edge mismatch left=%.4f right=%.4f target=%.4f" % [row, left_shore_height, right_shore_height, water_level_sample])
					break
		if river_normals.size() != river_vertices.size():
			failures.append("river smooth-normal data does not match its indexed vertices")
		else:
			var river_min_normal_y: float = 1.0
			for normal in river_normals:
				river_min_normal_y = minf(river_min_normal_y, normal.y)
				if absf(normal.length() - 1.0) > 0.02:
					failures.append("river contains a non-normalized surface normal")
					break
			if river_min_normal_y <= 0.0:
				failures.append("river surface normals must face upward")
	var trail_visual: MeshInstance3D = game.get_node_or_null("World/MosslightTrail") as MeshInstance3D
	if trail_visual == null or not (trail_visual.mesh is ArrayMesh):
		failures.append("authored trail mesh is missing or has no ArrayMesh")
	else:
		var trail_arrays: Array = (trail_visual.mesh as ArrayMesh).surface_get_arrays(0)
		var trail_vertices: PackedVector3Array = trail_arrays[Mesh.ARRAY_VERTEX]
		var trail_normals: PackedVector3Array = trail_arrays[Mesh.ARRAY_NORMAL]
		var trail_indices: PackedInt32Array = trail_arrays[Mesh.ARRAY_INDEX]
		var authored_trail_points: Array = game.get("trail_points") as Array
		var trail_samples: Array = trail_visual.get_meta("sample_points", []) as Array
		var trail_sample_count: int = trail_samples.size()
		var expected_trail_vertices: int = trail_sample_count * 2
		var expected_trail_indices: int = (trail_sample_count - 1) * 6
		if trail_sample_count <= authored_trail_points.size() * 4:
			failures.append("trail was not subdivided into a smooth ground-following centerline")
		if trail_vertices.size() != expected_trail_vertices or trail_indices.size() != expected_trail_indices:
			failures.append("trail is not a single continuous, densely sampled miter-joined ribbon")
		else:
			for sample_index in range(trail_sample_count):
				var sample_point: Vector2 = trail_samples[sample_index]
				var left_vertex: Vector3 = trail_vertices[sample_index * 2]
				var right_vertex: Vector3 = trail_vertices[sample_index * 2 + 1]
				var cross_section_center: Vector2 = Vector2((left_vertex.x + right_vertex.x) * 0.5, (left_vertex.z + right_vertex.z) * 0.5)
				if cross_section_center.distance_to(sample_point) > 0.001:
					failures.append("trail cross-section drifted away from its generated centerline")
					break
				var left_offset: float = Vector2(left_vertex.x - sample_point.x, left_vertex.z - sample_point.y).length()
				var right_offset: float = Vector2(right_vertex.x - sample_point.x, right_vertex.z - sample_point.y).length()
				if left_offset > 2.56 or right_offset > 2.56 or left_offset < 1.20 or right_offset < 1.20:
					failures.append("trail miter width exceeded its safe join limit at sample %d" % sample_index)
					break
			for authored_value in authored_trail_points:
				var authored_point: Vector2 = authored_value
				var nearest_sample: float = INF
				for sample_value in trail_samples:
					nearest_sample = minf(nearest_sample, authored_point.distance_to(sample_value))
				if nearest_sample > 0.001:
					failures.append("smoothed trail omitted authored waypoint %s" % str(authored_point))
					break
		if trail_normals.size() != trail_vertices.size():
			failures.append("trail smooth-normal data does not match its indexed vertices")
		else:
			var trail_min_normal_y: float = 1.0
			for normal in trail_normals:
				trail_min_normal_y = minf(trail_min_normal_y, normal.y)
				if absf(normal.length() - 1.0) > 0.02:
					failures.append("trail contains a non-normalized surface normal")
					break
			if trail_min_normal_y <= 0.0:
				failures.append("trail surface normals must face upward")
	if game.get_node_or_null("World/OldTimberBridge") == null:
		failures.append("river crossing bridge is missing")
	else:
		var bridge_body: StaticBody3D = game.get_node("World/OldTimberBridge") as StaticBody3D
		var bridge_deck: MeshInstance3D = bridge_body.get_node("WeatheredDeck") as MeshInstance3D
		var bridge_box: BoxMesh = bridge_deck.mesh as BoxMesh
		if bridge_box.size.z < 3.6:
			failures.append("bridge deck is too narrow for the path's rounded bank transitions")
		var bridge_collision_count: int = 0
		for bridge_child in bridge_body.get_children():
			if bridge_child is CollisionShape3D:
				bridge_collision_count += 1
		if bridge_collision_count < 11:
			failures.append("bridge rails and deck do not all have collision proxies")
		var deck_top_y: float = bridge_body.position.y + bridge_box.size.y * 0.5
		var deck_half_width: float = bridge_box.size.x * 0.5
		var left_bank_x: float = bridge_body.position.x - deck_half_width
		var right_bank_x: float = bridge_body.position.x + deck_half_width
		var left_deck_y: float = deck_top_y - sin(bridge_body.rotation.z) * deck_half_width
		var right_deck_y: float = deck_top_y + sin(bridge_body.rotation.z) * deck_half_width
		if absf(left_deck_y - float(game.call("_height_at", left_bank_x, bridge_body.position.z))) > 0.16 or absf(right_deck_y - float(game.call("_height_at", right_bank_x, bridge_body.position.z))) > 0.16:
			failures.append("bridge deck ends do not meet both terrain banks")
	if game.get_node_or_null("World/WayfinderShrine") == null:
		failures.append("distant wayfinder landmark is missing")
	else:
		var shrine_collision_body: StaticBody3D = game.get_node("World/WayfinderShrine/ShrineCollision") as StaticBody3D
		if shrine_collision_body == null or shrine_collision_body.get_child_count() != 4:
			failures.append("shrine pillars and lintel are missing physical collision proxies")
	var river_center: float = float(game.call("_river_center", -26.0))
	var bridge: Node3D = game.get_node("World/OldTimberBridge") as Node3D
	if absf(bridge.position.x - river_center) > 0.1:
		failures.append("bridge is not aligned to the river crossing")
	if float(game.call("_distance_to_trail", Vector2(0.0, 0.0))) > 0.2:
		failures.append("trail does not begin at the player clearing")
	if float(game.call("_distance_to_trail", Vector2(48.0, -49.0))) > 0.2:
		failures.append("trail does not reach the shrine landmark")
	var route_points: Array = game.get("trail_points") as Array
	var river_crossing_is_perpendicular: bool = false
	var bridge_center_for_route: float = float(game.call("_river_center", -26.0))
	for route_index in range(route_points.size() - 1):
		var route_a: Vector2 = route_points[route_index]
		var route_b: Vector2 = route_points[route_index + 1]
		if absf(route_a.y + 26.0) < 0.001 and absf(route_b.y + 26.0) < 0.001 and absf(route_b.x - route_a.x) > 8.0:
			if absf((route_a.x + route_b.x) * 0.5 - bridge_center_for_route) < 0.1:
				river_crossing_is_perpendicular = true
	if not river_crossing_is_perpendicular:
		failures.append("main trail does not cross the river perpendicular to the channel over the bridge")
	var center_height: float = float(game.call("_height_at", 8.0, 0.0))
	var ridge_height: float = float(game.call("_height_at", 78.0, 72.0))
	if ridge_height < center_height + 0.8:
		failures.append("macro terrain does not form a readable ridge line")
	var river_bed: float = float(game.call("_height_at", river_center, -26.0))
	var bank_height: float = float(game.call("_height_at", river_center + 10.0, -26.0))
	if bank_height < river_bed + 0.35:
		failures.append("river channel is not carved below its banks")
	var pebble_layer: MultiMeshInstance3D = game.get_node_or_null("World/RiverbankPebbles") as MultiMeshInstance3D
	if pebble_layer == null or pebble_layer.multimesh.instance_count < 100:
		failures.append("riverbank pebble layer is missing or too sparse")
	var reed_layer: MultiMeshInstance3D = game.get_node_or_null("World/RiverbankReeds") as MultiMeshInstance3D
	if reed_layer == null or reed_layer.multimesh.instance_count < 90:
		failures.append("riverbank reed layer is missing or too sparse")
	if not (game.get("fern_material") is ShaderMaterial) or not (game.get("reed_material") is ShaderMaterial):
		failures.append("forest and riverbank foliage are missing shared wind-sway materials")
	if game.get_node_or_null("World/MosslightFalls/WaterCurtain") == null:
		failures.append("river waterfall curtain is missing")
	if int(game.get("nature_models_loaded")) < 9:
		failures.append("pinned CC0 nature models were not loaded")
	if game.get_node_or_null("World/tree_001/QuaterniusTreeModel") == null:
		failures.append("tree did not use its authored nature model")
	if game.get_node_or_null("World/plant_095/QuaterniusBushModel") == null:
		failures.append("gatherable bush did not use its authored nature model")
	var falls_center: float = float(game.call("_river_center", 42.0))
	var falls_top: float = float(game.call("_height_at", falls_center, 40.0))
	var falls_bottom: float = float(game.call("_height_at", falls_center, 44.0))
	if falls_top < falls_bottom + 0.8:
		failures.append("river waterfall does not have a readable elevation drop")
	var waterfall_curtain: MeshInstance3D = game.get_node("World/MosslightFalls/WaterCurtain") as MeshInstance3D
	if waterfall_curtain.material_override is not ShaderMaterial:
		failures.append("waterfall is missing its animated Compatibility-safe material")
	else:
		var waterfall_arrays: Array = (waterfall_curtain.mesh as ArrayMesh).surface_get_arrays(0)
		var waterfall_uvs: PackedVector2Array = waterfall_arrays[Mesh.ARRAY_TEX_UV]
		if waterfall_uvs.size() != 6:
			failures.append("waterfall curtain is missing its vertical flow UVs")
	var understory: MultiMeshInstance3D = game.get_node("World/ForestUnderstory") as MultiMeshInstance3D
	if understory == null or understory.multimesh.instance_count < 300:
		failures.append("forest understory instancing is missing")
	if understory != null:
		var fern_placement_points: Array = understory.get_meta("placement_points", []) as Array
		if fern_placement_points.size() != understory.multimesh.instance_count:
			failures.append("forest fern placement diagnostics do not match the rendered instance count")
		for fern_point_value in fern_placement_points:
			var fern_point: Vector2 = fern_point_value
			if float(game.call("_distance_to_trail", fern_point)) < 3.95:
				failures.append("forest fern placement overlaps the main trail clearance")
				break
			if float(sampler.call("moisture_at", fern_point.x, fern_point.y)) < 0.30:
				failures.append("forest fern escaped its damp understory habitat")
				break
	var tree_points: Array = game.get("forest_tree_points")
	if tree_points.size() != 60:
		failures.append("clustered forest placement must preserve all 60 resource trees")
	var forest_shrub_root: Node3D = game.get_node_or_null("World/ForestShrubs") as Node3D
	if forest_shrub_root == null:
		failures.append("forest mid-height shrub layer is missing")
	else:
		var shrub_points: Array = forest_shrub_root.get_meta("placement_points", []) as Array
		var shrub_cluster_counts: Array = forest_shrub_root.get_meta("cluster_counts", []) as Array
		if shrub_points.size() < 15 or shrub_points.size() != forest_shrub_root.get_child_count():
			failures.append("forest shrub placement count or scene instances are incomplete")
		if shrub_cluster_counts.size() != 6:
			failures.append("forest shrub cluster diagnostics are incomplete")
		else:
			for shrub_cluster_count_value in shrub_cluster_counts:
				if int(shrub_cluster_count_value) < 2:
					failures.append("a forest pocket is missing its mid-height shrub layer")
		for shrub_point_value in shrub_points:
			var shrub_point: Vector2 = shrub_point_value
			if not bool(game.call("_is_forest_detail_point_valid", shrub_point, 3.8, 0.48)) or float(game.call("_forest_influence", shrub_point)) < 0.55:
				failures.append("forest shrub escaped its valid understory biome")
				break
			for tree_point_value in tree_points:
				if shrub_point.distance_to(tree_point_value) < 3.59:
					failures.append("forest shrub overlaps a tree trunk clearance")
					break
	var tree_cluster_indices: Array = game.get("forest_tree_cluster_indices") as Array
	var tree_cluster_counts: Array = game.get("forest_cluster_tree_counts") as Array
	var tree_cluster_conifer_counts: Array = game.get("forest_cluster_conifer_counts") as Array
	if tree_cluster_indices.size() != 60 or tree_cluster_counts.size() != 6 or tree_cluster_conifer_counts.size() != 6:
		failures.append("forest cluster placement diagnostics are incomplete")
	else:
		var total_cluster_trees: int = 0
		for cluster_count_value in tree_cluster_counts:
			var cluster_count: int = int(cluster_count_value)
			total_cluster_trees += cluster_count
			if cluster_count < 8 or cluster_count > 12:
				failures.append("forest pocket population is unbalanced: %d trees" % cluster_count)
		if total_cluster_trees != 60:
			failures.append("forest pocket populations do not sum to 60 trees")
		var forest_resource_map: Dictionary = game.get("resource_nodes") as Dictionary
		var western_broadleaf_counts: Array[int] = [0, 0, 0]
		var eastern_conifer_counts: Array[int] = [0, 0, 0]
		for tree_index in range(60):
			var tree_id: String = "tree_%03d" % (tree_index + 1)
			var tree_node: Node = forest_resource_map.get(tree_id) as Node
			if tree_node == null:
				failures.append("stable forest resource ID is missing: %s" % tree_id)
				continue
			var tree_cluster_index: int = int(tree_node.get_meta("forest_cluster_index", -1))
			var species: String = str(tree_node.get_meta("tree_species", ""))
			if tree_cluster_index < 0 or tree_cluster_index >= 6:
				failures.append("tree was not assigned to a forest pocket")
			elif tree_cluster_index < 3 and species == "broadleaf":
				western_broadleaf_counts[tree_cluster_index] += 1
			elif tree_cluster_index >= 3 and species == "conifer":
				eastern_conifer_counts[tree_cluster_index - 3] += 1
		for pocket_index in range(3):
			if western_broadleaf_counts[pocket_index] < 6:
				failures.append("western forest pocket lost its broadleaf identity")
			if eastern_conifer_counts[pocket_index] < 5:
				failures.append("eastern forest pocket %d lost its conifer identity (%d)" % [pocket_index, eastern_conifer_counts[pocket_index]])
		for cluster_index in range(6):
			var actual_conifer_count: int = int(tree_cluster_counts[cluster_index]) - western_broadleaf_counts[cluster_index] if cluster_index < 3 else eastern_conifer_counts[cluster_index - 3]
			if int(tree_cluster_conifer_counts[cluster_index]) != actual_conifer_count:
				failures.append("forest species quota metadata disagrees with placed tree species")
	var forest_spacing_is_valid: bool = true
	for i in range(tree_points.size()):
		var point_a: Vector2 = tree_points[i]
		for j in range(i + 1, tree_points.size()):
			var point_b: Vector2 = tree_points[j]
			if point_a.distance_to(point_b) < 4.79:
				forest_spacing_is_valid = false
	if not forest_spacing_is_valid:
		failures.append("forest trees violate minimum spacing")
	var shrine_clearing_is_open: bool = true
	for point_value in tree_points:
		var forest_point: Vector2 = point_value
		if forest_point.distance_to(Vector2(48.0, -49.0)) < 12.0:
			shrine_clearing_is_open = false
	if not shrine_clearing_is_open:
		failures.append("forest scatter obscures the Wayfinder Shrine clearing")
	if game.get_node_or_null("World/WhisperingStoneCircle") == null:
		failures.append("secondary stone-circle landmark is missing")
	else:
		var circle_collision_body: StaticBody3D = game.get_node("World/WhisperingStoneCircle/StoneCircleCollision") as StaticBody3D
		if circle_collision_body == null or circle_collision_body.get_child_count() != 8:
			failures.append("stone circle monoliths and altar are missing physical collision proxies")
	var shrine_slope: float = float(sampler.call("slope_at", 48.0, -49.0))
	var stone_circle_slope: float = float(sampler.call("slope_at", -43.0, 34.0))
	if shrine_slope > 0.03 or stone_circle_slope > 0.03:
		failures.append("landmark foundations are not level enough: shrine=%.4f circle=%.4f" % [shrine_slope, stone_circle_slope])
	for tree_point_value in game.get("forest_tree_points") as Array:
		var tree_point: Vector2 = tree_point_value
		if float(sampler.call("slope_at", tree_point.x, tree_point.y)) > 0.56:
			failures.append("forest tree was placed on an excessive terrain slope")
			break
	for plant_point_value in game.get("river_plant_points") as Array:
		var plant_point: Vector2 = plant_point_value
		var plant_side: float = signf(plant_point.x - float(game.call("_river_center", plant_point.y)))
		var plant_bank_distance: float = float(game.call("_river_bank_distance_at", plant_point.y, plant_side))
		var plant_river_distance: float = absf(plant_point.x - float(game.call("_river_center", plant_point.y)))
		if plant_river_distance < plant_bank_distance + 0.55 or plant_river_distance > plant_bank_distance + 3.0:
			failures.append("riverbank resource plant is not placed in its moisture shelf")
			break
	var plant_points_for_spacing: Array = game.get("river_plant_points") as Array
	for i in range(plant_points_for_spacing.size()):
		for j in range(i + 1, plant_points_for_spacing.size()):
			if plant_points_for_spacing[i].distance_to(plant_points_for_spacing[j]) < 2.09:
				failures.append("riverbank resource plants violate their minimum spacing")
				break

	var moss_patches: MultiMeshInstance3D = game.get_node("World/ForestMossPatches") as MultiMeshInstance3D
	if moss_patches == null or moss_patches.multimesh.instance_count < 140:
		failures.append("forest floor moss detail layer is missing")
	else:
		var moss_points: Array = moss_patches.get_meta("placement_points", []) as Array
		for moss_point_value in moss_points:
			var moss_point: Vector2 = moss_point_value
			if float(sampler.call("moisture_at", moss_point.x, moss_point.y)) < 0.36:
				failures.append("moss patch escaped its damp forest-floor habitat")
				break
	var pebble_points_for_spacing: Array = (game.get_node("World/RiverbankPebbles") as MultiMeshInstance3D).get_meta("placement_points", []) as Array
	for i in range(pebble_points_for_spacing.size()):
		for j in range(i + 1, pebble_points_for_spacing.size()):
			if pebble_points_for_spacing[i].distance_to(pebble_points_for_spacing[j]) < 0.61:
				failures.append("riverbank pebbles overlap instead of forming separated shore clusters")
				break
	var reed_points_for_spacing: Array = (game.get_node("World/RiverbankReeds") as MultiMeshInstance3D).get_meta("placement_points", []) as Array
	for i in range(reed_points_for_spacing.size()):
		for j in range(i + 1, reed_points_for_spacing.size()):
			if reed_points_for_spacing[i].distance_to(reed_points_for_spacing[j]) < 0.81:
				failures.append("riverbank reeds violate their minimum spacing")
				break
	if game.get_node_or_null("World/FallenForestLogs") == null or game.get_node_or_null("World/RiverbankReeds") == null:
		failures.append("fallen logs or river reeds are missing")
	game.call("_spawn_gather_feedback", Vector3(0.0, 0.0, 0.0), "wood")
	if game.get_tree().get_nodes_in_group("transient_feedback").size() != 1:
		failures.append("gather feedback particles did not spawn")
	game.call("_trigger_camera_feedback", 0.05)
	if float(game.get("camera_feedback_strength")) < 0.049:
		failures.append("camera feedback impulse did not register")
	if game.get_node_or_null("HUDLayer/MobileHUD") == null:
		failures.append("mobile HUD is missing from its CanvasLayer")
	if game.get_node_or_null("World/Player/CameraPivot/CameraArm/ThirdPersonCamera") == null:
		failures.append("third-person camera is missing")
	if game.has_method("_add_item"):
		game.call("_add_item", "wood", 3)
		game.call("_add_item", "stone", 2)
		game.call("_craft_axe")
		if int(game.get("inventory").get("axe", 0)) != 1:
			failures.append("stone axe crafting failed")
		game.call("_add_item", "berries", 1)
		game.set("hunger", 40.0)
		game.call("_eat_berries")
		if float(game.get("hunger")) <= 40.0:
			failures.append("berry eating did not restore hunger")
		var player: Node3D = game.get_node("World/Player") as Node3D
		# Test the curved river away from its origin: fixed-X checks incorrectly
		# reject reachable banks where the channel has meandered east.
		var curved_river_z: float = 42.0
		var curved_river_x: float = float(game.call("_river_center", curved_river_z))
		player.global_position = Vector3(curved_river_x + 4.8, 2.0, curved_river_z)
		if not bool(game.call("_is_near_water")):
			failures.append("meandering river bank was not recognized as drinkable")
		player.global_position = Vector3(curved_river_x + 6.0, 2.0, curved_river_z)
		if bool(game.call("_is_near_water")):
			failures.append("river drinking range extends too far onto the bank")
		player.global_position = Vector3(curved_river_x + 4.8, 2.0, curved_river_z)
		game.set("thirst", 25.0)
		game.call("_drink_water")
		if float(game.get("thirst")) <= 25.0:
			failures.append("river drinking did not restore thirst at the curved bank")
		# Restore the original build-test location; the station recipes below
		# intentionally validate placement from the starter clearing.
		player.global_position = Vector3(20.0, 2.0, 0.0)
		game.call("_add_item", "wood", 12)
		game.call("_add_item", "fiber", 8)
		game.call("_build_shelter")
		if game.get("shelter_positions").size() != 1:
			failures.append("field shelter construction failed")
		game.call("_add_item", "wood", 8)
		game.call("_add_item", "stone", 5)
		game.call("_build_workbench")
		if game.get("workbench_positions").size() != 1:
			failures.append("workbench construction failed")
		game.call("_add_item", "wood", 4)
		game.call("_add_item", "stone", 4)
		game.call("_craft_pickaxe")
		if int(game.get("inventory").get("pickaxe", 0)) != 1:
			failures.append("workbench-gated pickaxe recipe failed")
		game.call("_add_item", "wood", 2)
		game.call("_add_item", "fiber", 2)
		game.call("_craft_torch")
		if int(game.get("inventory").get("torch", 0)) != 1:
			failures.append("field torch recipe failed")
		game.call("_add_item", "wood", 4)
		game.call("_add_item", "stone", 2)
		game.call("_build_campfire")
		if game.get("campfire_positions").size() != 1:
			failures.append("campfire construction failed")
		game.call("_set_torch_enabled", true)
		if not bool(game.get("torch_light").visible):
			failures.append("torch light did not equip")
		var resource_map: Dictionary = game.get("resource_nodes")
		var resource_keys: Array = resource_map.keys()
		if not resource_keys.is_empty():
			var resource_id: String = str(resource_keys[0])
			var resource_node: Node3D = resource_map[resource_id] as Node3D
			var resource_kind: String = str(resource_node.get_meta("resource_type"))
			var resource_amount: int = int(resource_node.get_meta("resource_amount"))
			var resource_position: Vector3 = resource_node.position
			resource_node.queue_free()
			resource_map.erase(resource_id)
			game.get("harvested_ids").append(resource_id)
			game.get("regrowth_data")[resource_id] = {
				"type": resource_kind,
				"position": [resource_position.x, resource_position.y, resource_position.z],
				"amount": resource_amount,
				"remaining": 0.01
			}
			game.get("regrowth_timers")[resource_id] = 0.01
			game.call("_update_resource_regrowth", 0.1)
			if not resource_map.has(resource_id):
				failures.append("resource regrowth did not restore a harvested node")
	else:
		failures.append("inventory API missing")
	game.set("world_day", 12)
	game.call("_save_game")
	if not FileAccess.file_exists("user://luo_craft_save.json"):
		failures.append("save file was not written")
	# Delete placed objects and reconstruct them from the saved data.
	for child in game.get_node("World").get_children():
		if child.name in ["FieldShelter", "FieldWorkbench", "Campfire"]:
			child.queue_free()
	game.get("shelter_positions").clear()
	game.get("shelter_facings").clear()
	game.get("workbench_positions").clear()
	game.get("workbench_facings").clear()
	game.get("campfire_positions").clear()
	await process_frame
	game.call("_load_game")
	if game.get("shelter_positions").size() != 1 or game.get_tree().get_nodes_in_group("placed_shelter").size() != 1:
		failures.append("saved field shelter did not restore")
	if game.get("workbench_positions").size() != 1 or game.get_tree().get_nodes_in_group("placed_workbench").size() != 1:
		failures.append("saved workbench did not restore")
	if game.get("campfire_positions").size() != 1 or game.get_tree().get_nodes_in_group("placed_campfire").size() != 1:
		failures.append("saved campfire did not restore")
	var save_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://luo_craft_save.json"))
	if not save_data is Dictionary or int(save_data.get("version", 0)) != 10:
		failures.append("version 9 save data was not written")
	if int(game.get("world_day")) != 12:
		failures.append("world day did not survive save and reload")
	var persisted_tower: Node = game.get("tower_system") as Node
	if persisted_tower == null or int(persisted_tower.call("get_highest_unlocked")) != 2 or not persisted_tower.call("get_cleared_floors").has(1):
		failures.append("tower floor unlock and clear state did not survive save and reload")
	if persisted_tower != null and int(persisted_tower.call("get_selected_floor")) != 2:
		failures.append("tower floor selection did not survive save and reload")
	if int(save_data.get("world_generation_version", 0)) != 8:
		failures.append("world generation version was not written")
	if not save_data.has("equipment") or not save_data.has("mana"):
		failures.append("RPG equipment and mana were not persisted")
	if not save_data.has("tower") or not save_data.get("tower", {}) is Dictionary:
		failures.append("100-stage tower progress was not included in the version 10 save")
	var test_inventory: Dictionary = game.get("inventory")
	test_inventory["iron_sword"] = 1
	game.call("_equip_item", "iron_sword")
	if int(game.get("character_attributes").get("strength", 0)) != 14:
		failures.append("equipped weapon did not apply its strength modifier")
	game.call("_unequip_slot", "weapon")
	if int(game.get("character_attributes").get("strength", 0)) != 10:
		failures.append("unequipping weapon did not restore base strength")
	if failures.is_empty():
		print("LUO_CRAFT_SMOKE_OK")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)



func _run_terrain_seed_sweep(failures: Array[String]) -> void:
	var unique_signatures: Dictionary = {}
	var seed_failure_count: int = 0
	var sample_points: Array[Vector2] = [
		Vector2(0.0, 0.0), Vector2(48.0, -49.0), Vector2(-43.0, 34.0),
		Vector2(78.0, 72.0), Vector2(-72.0, -64.0), Vector2(20.0, 42.0),
		Vector2(-38.0, -12.0), Vector2(61.0, 24.0), Vector2(-12.0, 73.0), Vector2(-18.0, -18.0)
	]
	for seed_index in range(200):
		var seed_value: int = seed_index + 1
		var candidate: RefCounted = TerrainSampler.new()
		candidate.call("configure_from_seed", seed_value, 92.0)
		var signature: String = ""
		var seed_failed: bool = false
		for point in sample_points:
			var elevation: float = float(candidate.call("height_at", point.x, point.y))
			if is_nan(elevation) or is_inf(elevation):
				seed_failed = true
				break
			signature += "%d|" % roundi(elevation * 1000.0)
			var normal: Vector3 = candidate.call("surface_normal", point.x, point.y)
			if normal.y <= 0.0 or is_nan(normal.length()) or is_inf(normal.length()):
				seed_failed = true
				break
		var spawn_slope: float = float(candidate.call("slope_at", 0.0, 0.0))
		var shrine_slope: float = float(candidate.call("slope_at", 48.0, -49.0))
		var circle_slope: float = float(candidate.call("slope_at", -43.0, 34.0))
		var tower_slope: float = float(candidate.call("slope_at", -18.0, -18.0))
		if spawn_slope > 0.03 or shrine_slope > 0.03 or circle_slope > 0.03 or tower_slope > 0.03:
			seed_failed = true
		var river_x: float = float(candidate.call("river_center", 0.0))
		var channel_height: float = float(candidate.call("height_at", river_x, 0.0))
		var bank_height: float = float(candidate.call("height_at", river_x + 5.5, 0.0))
		if bank_height < channel_height + 0.25:
			seed_failed = true
		if seed_index % 25 == 0:
			var replay: RefCounted = TerrainSampler.new()
			replay.call("configure_from_seed", seed_value, 92.0)
			var replay_height: float = float(replay.call("height_at", 17.25, -31.5))
			var original_height: float = float(candidate.call("height_at", 17.25, -31.5))
			if absf(replay_height - original_height) > 0.000001:
				seed_failed = true
		if seed_failed:
			seed_failure_count += 1
		else:
			unique_signatures[signature] = true
	if seed_failure_count > 0:
		failures.append("terrain seed sweep found %d invalid seeds out of 200" % seed_failure_count)
	if unique_signatures.size() < 190:
		failures.append("terrain seed sweep produced too few distinct maps: %d/200" % unique_signatures.size())
	print("TERRAIN_SEED_SWEEP seeds=200 unique=%d failures=%d" % [unique_signatures.size(), seed_failure_count])