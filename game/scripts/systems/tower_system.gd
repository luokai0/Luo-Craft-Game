extends Node3D

const TowerProgressionScript = preload("res://scripts/systems/tower_progression.gd")
const TowerStageGeneratorScript = preload("res://scripts/world/tower_stage_generator.gd")
const DuskfangScript = preload("res://scripts/actors/duskfang.gd")

const TOWER_LOCATION: Vector2 = Vector2(-18.0, -18.0)
const STAGE_HEIGHT: float = 1000.0
const CELL_SIZE: float = 4.0
const STAGE_HALF_EXTENT: float = 24.0

var controller: Node
var valley_root: Node3D
var hero: CharacterBody3D
var height_provider: Callable
var progression: RefCounted = TowerProgressionScript.new()
var stage_generator: RefCounted = TowerStageGeneratorScript.new()
var highest_unlocked: int = 1
var selected_floor: int = 1
var cleared_floors: Array[int] = []
var active_floor: int = 0
var is_inside: bool = false
var valley_return_position: Vector3 = Vector3.ZERO
var landmark: Node3D
var gate_interaction: StaticBody3D
var stage_root: Node3D
var guardian: CharacterBody3D
var guardian_defeated: bool = false
var floor_claimed: bool = false
var objective_interaction: StaticBody3D
var stage_theme: Dictionary = {}
var sky_material: ShaderMaterial
var environment_resource: Environment
var sun_light: DirectionalLight3D
var original_sky_top: Color = Color(0.14, 0.43, 0.78)
var original_sky_horizon: Color = Color(0.76, 0.88, 0.97)
var original_sky_cloud: Color = Color(0.98, 0.97, 0.91)
var original_fog_color: Color = Color(0.58, 0.75, 0.86)
var original_fog_density: float = 0.00092
var original_sun_color: Color = Color(1.0, 0.93, 0.82)
var original_sun_energy: float = 1.28


func _physics_process(_delta: float) -> void:
	_recover_from_stage_fall()


func _recover_from_stage_fall() -> void:
	if not is_inside or not is_instance_valid(hero) or not is_instance_valid(stage_root):
		return
	if hero.global_position.y >= STAGE_HEIGHT - 18.0:
		return
	var start_cell: Vector2i = stage_root.get_meta("stage_start", Vector2i(5, 10))
	hero.global_position = stage_root.global_position + _cell_position(start_cell) + Vector3(0.0, 0.22, 0.0)
	hero.velocity = Vector3.ZERO
	_show_message("THE VOID REJECTS YOU  •  RETURNED TO THE ISLAND GATE.", 2.4)


func configure(game_controller: Node, world: Node3D, player: CharacterBody3D, terrain_height: Callable) -> void:
	controller = game_controller
	valley_root = world
	hero = player
	height_provider = terrain_height
	sky_material = controller.get("sky_material") as ShaderMaterial
	environment_resource = controller.get("world_environment_resource") as Environment
	sun_light = controller.get("sun") as DirectionalLight3D
	if sky_material != null:
		original_sky_top = sky_material.get_shader_parameter("top_color")
		original_sky_horizon = sky_material.get_shader_parameter("horizon_color")
		original_sky_cloud = sky_material.get_shader_parameter("cloud_color")
	if environment_resource != null:
		original_fog_color = environment_resource.fog_light_color
		original_fog_density = environment_resource.fog_density
	if sun_light != null:
		original_sun_color = sun_light.light_color
		original_sun_energy = sun_light.light_energy
	_create_landmark()


func has_landmark() -> bool:
	return is_instance_valid(landmark) and is_instance_valid(gate_interaction)


func get_gate_interaction_node() -> Node3D:
	return gate_interaction


func get_highest_unlocked() -> int:
	return highest_unlocked


func get_selected_floor() -> int:
	return selected_floor


func cycle_floor_selection(direction: int) -> int:
	if is_inside or highest_unlocked <= 1:
		return selected_floor
	selected_floor = posmod(selected_floor - 1 + direction, highest_unlocked) + 1
	var theme: Dictionary = progression.call("floor_theme", selected_floor)
	_show_message("TOWER SELECT  •  FLOOR %03d  •  %s" % [selected_floor, str(theme.get("name", "UNKNOWN REALM")).to_upper()], 2.4)
	controller.call("_save_game")
	return selected_floor


func get_cleared_floors() -> Array[int]:
	return cleared_floors.duplicate()


func is_inside_tower() -> bool:
	return is_inside


func get_valley_return_position() -> Vector3:
	return valley_return_position if valley_return_position != Vector3.ZERO else hero.global_position


func handle_interaction(target: Node3D) -> bool:
	if not is_instance_valid(target):
		return false
	if target.has_meta("tower_select_previous"):
		cycle_floor_selection(-1)
		return true
	if target.has_meta("tower_select_next"):
		cycle_floor_selection(1)
		return true
	if target.has_meta("tower_gate"):
		enter_floor(selected_floor)
		return true
	if target.has_meta("tower_return"):
		return_to_valley()
		return true
	if target.has_meta("tower_next_floor"):
		if not floor_claimed:
			_show_message("THE EXIT SIGIL IS SEALED  •  CLAIM THE FLOOR SIGIL FIRST.", 2.5)
		elif active_floor >= 100:
			_show_message("THE CELESTIAL THRONE IS CONQUERED  •  THE TOWER REMEMBERS YOU.", 4.0)
		else:
			enter_floor(active_floor + 1)
		return true
	if target.has_meta("tower_objective"):
		if not guardian_defeated:
			_show_message("THE FLOOR GUARDIAN STILL STANDS  •  defeat it first.", 2.5)
		else:
			_complete_active_floor()
		return true
	return false


func enter_floor(floor: int) -> bool:
	if not progression.call("can_enter_floor", floor, highest_unlocked):
		_show_message("FLOOR %03d IS SEALED  •  conquer the previous floor." % floor, 2.5)
		return false
	if not is_inside:
		valley_return_position = hero.global_position
	else:
		_clear_active_stage()
	active_floor = floor
	selected_floor = floor
	is_inside = true
	guardian_defeated = false
	floor_claimed = false
	_build_stage_world(floor)
	var start_cell: Vector2i = stage_root.get_meta("stage_start")
	var spawn_position: Vector3 = _cell_position(start_cell)
	hero.global_position = stage_root.global_position + spawn_position + Vector3(0.0, 0.22, 0.0)
	hero.velocity = Vector3.ZERO
	var region_name: String = str(stage_theme.get("name", "Unknown Realm"))
	var boss_name: String = str(stage_theme.get("boss", "")) if bool(stage_theme.get("boss_floor", false)) else ""
	var entry_message: String = "FLOOR %03d  •  %s" % [floor, region_name.to_upper()]
	if boss_name != "":
		entry_message += "  •  BOSS: " + boss_name.to_upper()
	_show_message(entry_message, 3.5)
	return true


func return_to_valley() -> void:
	if not is_inside:
		return
	_clear_active_stage()
	_restore_valley_atmosphere()
	is_inside = false
	hero.global_position = valley_return_position
	hero.velocity = Vector3.ZERO
	_show_message("RETURNED TO MOSSLIGHT VALLEY  •  tower progress preserved.", 3.0)
	controller.call("_save_game")


func serialize_state() -> Dictionary:
	var return_coords: Array[float] = [valley_return_position.x, valley_return_position.y, valley_return_position.z]
	return {
		"highest_unlocked": highest_unlocked,
		"selected_floor": selected_floor,
		"cleared_floors": cleared_floors.duplicate(),
		"active_floor": active_floor,
		"return_position": return_coords
	}


func load_state(data: Dictionary) -> void:
	highest_unlocked = clampi(int(data.get("highest_unlocked", 1)), 1, 100)
	cleared_floors.clear()
	var saved_cleared: Variant = data.get("cleared_floors", [])
	if saved_cleared is Array:
		for value in saved_cleared:
			var floor_value: int = int(value)
			if bool(progression.call("validate_floor", floor_value)) and not cleared_floors.has(floor_value):
				cleared_floors.append(floor_value)
	cleared_floors.sort()
	selected_floor = clampi(int(data.get("selected_floor", highest_unlocked)), 1, highest_unlocked)
	active_floor = clampi(int(data.get("active_floor", 0)), 0, 100)
	var coords: Variant = data.get("return_position", [])
	if coords is Array and coords.size() == 3:
		valley_return_position = Vector3(float(coords[0]), float(coords[1]), float(coords[2]))
	is_inside = false


func _create_landmark() -> void:
	landmark = Node3D.new()
	landmark.name = "TowerOfOneHundredWorlds"
	var ground_height: float = float(height_provider.call(TOWER_LOCATION.x, TOWER_LOCATION.y))
	landmark.position = Vector3(TOWER_LOCATION.x, ground_height, TOWER_LOCATION.y)
	landmark.rotation.y = deg_to_rad(-135.0)
	add_child(landmark)
	var stone: StandardMaterial3D = _material(Color(0.19, 0.22, 0.31), 0.88)
	var stone_light: StandardMaterial3D = _material(Color(0.34, 0.38, 0.49), 0.82)
	var gold: StandardMaterial3D = _material(Color(0.92, 0.65, 0.24), 0.38)
	var cyan: StandardMaterial3D = _material(Color(0.16, 0.78, 0.91), 0.24, Color(0.05, 0.48, 0.72), 1.7)
	var violet: StandardMaterial3D = _material(Color(0.46, 0.27, 0.78), 0.3, Color(0.28, 0.10, 0.72), 1.2)
	var foundation: CylinderMesh = CylinderMesh.new()
	foundation.top_radius = 8.0
	foundation.bottom_radius = 8.8
	foundation.height = 1.5
	foundation.radial_segments = 20
	_add_mesh(landmark, "AncientTowerFoundation", foundation, stone, Vector3(0.0, 0.75, 0.0))
	var lower_step: CylinderMesh = CylinderMesh.new()
	lower_step.top_radius = 6.8
	lower_step.bottom_radius = 7.4
	lower_step.height = 0.65
	lower_step.radial_segments = 20
	_add_mesh(landmark, "FoundationGoldInlay", lower_step, gold, Vector3(0.0, 1.55, 0.0))
	var shaft: CylinderMesh = CylinderMesh.new()
	shaft.top_radius = 3.45
	shaft.bottom_radius = 5.15
	shaft.height = 23.0
	shaft.radial_segments = 16
	_add_mesh(landmark, "TowerShaft", shaft, stone_light, Vector3(0.0, 13.0, 0.0))
	_add_tower_shaft_collision(landmark)
	for band_index in range(4):
		var band: CylinderMesh = CylinderMesh.new()
		var radius: float = 5.0 - float(band_index) * 0.38
		band.top_radius = radius + 0.16
		band.bottom_radius = radius + 0.16
		band.height = 0.32
		band.radial_segments = 16
		_add_mesh(landmark, "GoldenRuneBand_%02d" % band_index, band, gold, Vector3(0.0, 4.2 + float(band_index) * 5.2, 0.0))
	for rib_index in range(8):
		var angle: float = TAU * float(rib_index) / 8.0
		var rib_position: Vector3 = Vector3(cos(angle) * 4.18, 12.6, sin(angle) * 4.18)
		_add_mesh(landmark, "TowerButtress_%02d" % rib_index, _box_mesh(Vector3(0.48, 20.5, 0.62)), stone, rib_position, Vector3.ONE, Vector3(0.0, -angle, 0.0))
		var rune: MeshInstance3D = _add_mesh(landmark, "ButtressRune_%02d" % rib_index, _box_mesh(Vector3(0.10, 8.0, 0.68)), cyan, rib_position + Vector3(0.0, 0.0, -0.30), Vector3.ONE, Vector3(0.0, -angle, 0.0))
		rune.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var crown: CylinderMesh = CylinderMesh.new()
	crown.top_radius = 0.0
	crown.bottom_radius = 3.8
	crown.height = 6.2
	crown.radial_segments = 16
	_add_mesh(landmark, "CelestialCrown", crown, stone, Vector3(0.0, 27.5, 0.0))
	var crown_light: CylinderMesh = CylinderMesh.new()
	crown_light.top_radius = 0.08
	crown_light.bottom_radius = 0.24
	crown_light.height = 4.0
	crown_light.radial_segments = 8
	_add_mesh(landmark, "CrownLight", crown_light, gold, Vector3(0.0, 32.4, 0.0))
	for side in [-1.0, 1.0]:
		_add_mesh(landmark, "GatePillar_%s" % str(side), _box_mesh(Vector3(0.9, 6.0, 1.0)), stone_light, Vector3(side * 2.55, 3.0, -7.2))
		_add_mesh(landmark, "GatePillarRune_%s" % str(side), _box_mesh(Vector3(0.16, 4.4, 1.08)), gold, Vector3(side * 2.55, 3.0, -7.75))
	_add_mesh(landmark, "GateLintel", _box_mesh(Vector3(6.0, 0.95, 1.15)), gold, Vector3(0.0, 6.0, -7.2))
	var portal: QuadMesh = QuadMesh.new()
	portal.size = Vector2(4.0, 5.0)
	var portal_visual: MeshInstance3D = _add_mesh(landmark, "AetherGatePortal", portal, cyan, Vector3(0.0, 3.0, -7.78))
	portal_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var inner_rune: SphereMesh = SphereMesh.new()
	inner_rune.radius = 0.48
	inner_rune.height = 0.96
	inner_rune.radial_segments = 10
	inner_rune.rings = 6
	_add_mesh(landmark, "TowerHeartCrystal", inner_rune, violet, Vector3(0.0, 34.2, 0.0), Vector3(0.7, 1.5, 0.7))
	gate_interaction = _add_interaction_body(landmark, "TowerEntranceInteraction", Vector3(0.0, 2.6, -7.45), Vector3(4.8, 5.2, 1.1), "tower_gate", true)
	for side in [-1.0, 1.0]:
		var selector_color: Color = Color(0.26, 0.82, 1.0) if side < 0.0 else Color(1.0, 0.72, 0.30)
		var selector_material: StandardMaterial3D = _material(selector_color, 0.3, selector_color * 0.55, 1.25)
		var selector_position: Vector3 = Vector3(side * 5.35, 1.8, -7.35)
		_add_mesh(landmark, "FloorSelectorPillar_%s" % str(side), _box_mesh(Vector3(1.05, 3.6, 1.0)), stone, selector_position)
		_add_mesh(landmark, "FloorSelectorRune_%s" % str(side), _box_mesh(Vector3(0.16, 2.3, 1.08)), selector_material, selector_position + Vector3(0.0, 0.0, -0.55))
		var arrow_direction: float = -1.0 if side < 0.0 else 1.0
		_add_mesh(landmark, "FloorSelectorArrowStem_%s" % str(side), _box_mesh(Vector3(0.14, 0.12, 0.78)), selector_material, selector_position + Vector3(0.0, 2.45, -0.62))
		_add_mesh(landmark, "FloorSelectorArrowHeadA_%s" % str(side), _box_mesh(Vector3(0.13, 0.12, 0.46)), selector_material, selector_position + Vector3(-0.15 * arrow_direction, 2.45, -0.87), Vector3.ONE, Vector3(0.0, deg_to_rad(arrow_direction * 35.0), 0.0))
		_add_mesh(landmark, "FloorSelectorArrowHeadB_%s" % str(side), _box_mesh(Vector3(0.13, 0.12, 0.46)), selector_material, selector_position + Vector3(0.15 * arrow_direction, 2.45, -0.87), Vector3.ONE, Vector3(0.0, deg_to_rad(-arrow_direction * 35.0), 0.0))
		var selector_meta: String = "tower_select_previous" if side < 0.0 else "tower_select_next"
		_add_interaction_body(landmark, "FloorSelectorInteraction_%s" % str(side), selector_position + Vector3(0.0, 1.0, -0.55), Vector3(1.7, 2.8, 1.2), selector_meta, true)
	var gate_light: OmniLight3D = OmniLight3D.new()
	gate_light.name = "AetherGateLight"
	gate_light.position = Vector3(0.0, 3.0, -8.0)
	gate_light.light_color = Color(0.22, 0.72, 1.0)
	gate_light.light_energy = 1.45
	gate_light.omni_range = 18.0
	gate_light.shadow_enabled = false
	landmark.add_child(gate_light)
	_create_tower_approach_path(ground_height, stone, gold)
	for monolith_index in range(4):
		var side: float = -1.0 if monolith_index % 2 == 0 else 1.0
		var forward: float = 1.0 if monolith_index < 2 else -1.0
		var monolith_position: Vector3 = Vector3(side * (10.0 + float(monolith_index % 2)), 2.2, forward * 10.0)
		_add_mesh(landmark, "ApproachMonolith_%02d" % monolith_index, _box_mesh(Vector3(1.0, 4.4, 1.0)), stone, monolith_position, Vector3.ONE, Vector3(0.0, float(monolith_index) * 0.42, 0.0))
		_add_mesh(landmark, "ApproachRune_%02d" % monolith_index, _box_mesh(Vector3(0.14, 2.2, 1.08)), cyan, monolith_position + Vector3(0.0, 0.0, -0.55))


func _build_stage_world(floor: int) -> void:
	if is_instance_valid(stage_root):
		stage_root.queue_free()
	stage_root = Node3D.new()
	stage_root.name = "TowerStage_%03d" % floor
	stage_root.position = Vector3(0.0, STAGE_HEIGHT, 0.0)
	valley_root.add_child(stage_root)
	var seed_value: int = int(progression.call("floor_seed", 734921, floor))
	var layout: Dictionary = stage_generator.call("generate_stage", floor, seed_value)
	stage_root.set_meta("stage_start", layout.get("start", Vector2i(5, 10)))
	stage_theme = progression.call("floor_theme", floor)
	_apply_stage_atmosphere()
	var palette: Array = stage_theme.get("palette", [])
	var primary: Color = palette[0] if palette.size() > 0 else Color(0.2, 0.5, 0.4)
	var secondary: Color = palette[1] if palette.size() > 1 else Color(0.6, 0.8, 0.6)
	var dark: Color = palette[2] if palette.size() > 2 else Color(0.1, 0.2, 0.2)
	var accent: Color = stage_theme.get("accent", Color(0.2, 0.9, 1.0))
	var rock: StandardMaterial3D = _material(dark, 0.92)
	var stone_light: StandardMaterial3D = _material(secondary, 0.82)
	var gold: StandardMaterial3D = _material(Color(0.92, 0.68, 0.30), 0.42)
	var tile_materials: Array[StandardMaterial3D] = [
		_material(primary, 0.9), _material(secondary, 0.88),
		_material(primary.lerp(secondary, 0.42), 0.86)
	]
	var glow: StandardMaterial3D = _material(accent, 0.28, accent * 0.55, 1.5)
	_create_stage_sky_islands(stage_root, rock, glow)
	_create_stage_motes(stage_root, glow)
	var island_mesh: CylinderMesh = CylinderMesh.new()
	island_mesh.top_radius = 27.0
	island_mesh.bottom_radius = 24.0
	island_mesh.height = 6.0
	island_mesh.radial_segments = 24
	_add_mesh(stage_root, "FloatingWorldFoundation", island_mesh, rock, Vector3(0.0, -3.0, 0.0))
	var platform_collision_root: Node3D = Node3D.new()
	platform_collision_root.name = "StageGroundCollision"
	stage_root.add_child(platform_collision_root)
	var walkable: Array = layout.get("walkable", [])
	var scenic_path: Array = layout.get("path", [])
	for crystal_index in range(2, scenic_path.size() - 1, 3):
		var crystal_cell: Vector2i = scenic_path[crystal_index]
		var crystal_mesh: CylinderMesh = CylinderMesh.new()
		crystal_mesh.top_radius = 0.0
		crystal_mesh.bottom_radius = 0.34
		crystal_mesh.height = 1.55 + float((crystal_index + floor) % 3) * 0.35
		crystal_mesh.radial_segments = 6
		var crystal_position: Vector3 = _cell_position(crystal_cell) + Vector3(1.22, crystal_mesh.height * 0.5, 0.0)
		_add_mesh(stage_root, "AnimePathCrystal_%02d" % crystal_index, crystal_mesh, glow, crystal_position, Vector3.ONE, Vector3(0.0, float(crystal_index) * 0.36, 0.0))
	for index in range(walkable.size()):
		var cell: Vector2i = walkable[index]
		var tile_position: Vector3 = _cell_position(cell) + Vector3(0.0, 0.10, 0.0)
		var tile_mesh: BoxMesh = _box_mesh(Vector3(3.72, 0.18, 3.72))
		_add_mesh(stage_root, "PathTile_%03d" % index, tile_mesh, tile_materials[index % tile_materials.size()], tile_position)
		var tile_body: StaticBody3D = StaticBody3D.new()
		tile_body.name = "PathPlatformCollision_%03d" % index
		tile_body.position = tile_position
		tile_body.collision_layer = 1
		tile_body.collision_mask = 1
		var tile_collision: CollisionShape3D = CollisionShape3D.new()
		var tile_shape: BoxShape3D = BoxShape3D.new()
		tile_shape.size = Vector3(3.72, 0.18, 3.72)
		tile_collision.shape = tile_shape
		tile_body.add_child(tile_collision)
		platform_collision_root.add_child(tile_body)
	var obstacles: Array = layout.get("obstacles", [])
	var prop_index: int = 0
	for obstacle_value in obstacles:
		if prop_index >= 30:
			break
		var obstacle: Vector2i = obstacle_value
		if prop_index % 3 == 0 and obstacle.x > 1 and obstacle.x < 9 and obstacle.y > 1 and obstacle.y < 9:
			var height: float = 2.0 + float((prop_index * 7 + floor) % 5) * 0.72
			var monolith: CylinderMesh = CylinderMesh.new()
			monolith.top_radius = 0.32
			monolith.bottom_radius = 0.72
			monolith.height = height
			monolith.radial_segments = 6
			var prop_position: Vector3 = _cell_position(obstacle) + Vector3(0.0, height * 0.5, 0.0)
			_add_mesh(stage_root, "FloatingWorldMonolith_%02d" % prop_index, monolith, rock, prop_position)
			if prop_index % 2 == 0:
				_add_mesh(stage_root, "MonolithRune_%02d" % prop_index, _box_mesh(Vector3(0.12, height * 0.58, 0.78)), glow, prop_position + Vector3(0.0, 0.0, -0.48))
		prop_index += 1
	_add_stage_wall(stage_root, "NorthBoundary", Vector3(0.0, 2.1, -22.5), Vector3(48.0, 4.2, 1.0), rock)
	_add_stage_wall(stage_root, "SouthBoundary", Vector3(0.0, 2.1, 22.5), Vector3(48.0, 4.2, 1.0), rock)
	_add_stage_wall(stage_root, "EastBoundary", Vector3(22.5, 2.1, 0.0), Vector3(1.0, 4.2, 48.0), rock)
	_add_stage_wall(stage_root, "WestBoundary", Vector3(-22.5, 2.1, 0.0), Vector3(1.0, 4.2, 48.0), rock)
	var path: Array = layout.get("path", [])
	var start_cell: Vector2i = layout.get("start", Vector2i(5, 10))
	var return_cell: Vector2i = path[1] if path.size() > 1 else start_cell
	_create_stage_portal("StageReturnPortal", _cell_position(return_cell), "tower_return", glow, stone_light)
	var objective_cell: Vector2i = layout.get("objective", Vector2i(5, 4))
	var objective_position: Vector3 = _cell_position(objective_cell)
	_create_objective_altar(objective_position, glow, gold)
	var objective_index: int = path.find(objective_cell)
	var guardian_cell: Vector2i = path[maxi(0, objective_index - 1)] if objective_index >= 0 and not path.is_empty() else objective_cell
	_spawn_stage_guardian(_cell_position(guardian_cell) + Vector3(0.0, 0.18, 0.0), floor, bool(stage_theme.get("boss_floor", false)))
	if floor < 100:
		var exit_cell: Vector2i = layout.get("exit", Vector2i(5, 0))
		_create_stage_portal("StageNextFloorPortal", _cell_position(exit_cell), "tower_next_floor", glow, stone_light)


func _spawn_stage_guardian(spawn_position: Vector3, floor: int, is_boss: bool) -> void:
	guardian = DuskfangScript.new() as CharacterBody3D
	guardian.name = "TowerGuardian_%03d" % floor
	guardian.position = spawn_position
	var guardian_id: String = "tower_guardian_%03d" % floor
	guardian.call("configure", hero, controller, Callable(self, "_stage_height"), guardian_id)
	var base_health: float = 72.0 + float(floor) * 1.35
	if is_boss:
		base_health *= 2.2
		guardian.scale = Vector3.ONE * float(progression.call("boss_scale_for_floor", floor))
	guardian.set("health", base_health)
	guardian.set("max_health", base_health)
	guardian.set("attack_damage", 9.0 + float(floor) * 0.12 + (5.0 if is_boss else 0.0))
	guardian.add_to_group("hostile")
	guardian.connect("defeated", Callable(controller, "_on_duskfang_defeated"))
	guardian.connect("defeated", Callable(self, "_on_guardian_defeated"))
	stage_root.add_child(guardian)
	if is_boss:
		call_deferred("_apply_boss_visual", guardian, stage_theme.get("accent", Color(0.65, 0.5, 1.0)))
	var enemies: Array = controller.get("hostile_agents")
	enemies.append(guardian)


func _on_guardian_defeated(_enemy_id: String) -> void:
	guardian_defeated = true
	if is_instance_valid(objective_interaction):
		objective_interaction.set_meta("activated", true)
	_show_message("GUARDIAN DEFEATED  •  claim the floor sigil.", 3.0)


func _complete_active_floor() -> void:
	if active_floor < 1:
		return
	var result: Dictionary = progression.call("complete_floor", active_floor, highest_unlocked, cleared_floors)
	if not bool(result.get("valid", false)):
		return
	floor_claimed = true
	highest_unlocked = int(result.get("highest_unlocked", highest_unlocked))
	selected_floor = highest_unlocked
	cleared_floors.clear()
	for value in result.get("cleared", []):
		cleared_floors.append(int(value))
	if bool(result.get("newly_cleared", false)):
		var rewards: Dictionary = progression.call("floor_reward", active_floor)
		var reward_summary: Array[String] = []
		for item_id in rewards:
			var reward_amount: int = int(rewards[item_id])
			controller.call("_add_item", str(item_id), reward_amount)
			reward_summary.append("%s x%d" % [str(item_id).replace("_", " ").to_upper(), reward_amount])
		if active_floor == 100:
			_show_message("THE CELESTIAL THRONE IS CONQUERED  •  ASTRAL CROWN CLAIMED!", 5.0)
		else:
			_show_message("FLOOR %03d CONQUERED  •  %s  •  NEXT FLOOR %03d" % [active_floor, "  /  ".join(reward_summary), highest_unlocked], 4.0)
	else:
		_show_message("FLOOR %03d REPLAY COMPLETE  •  progression preserved." % active_floor, 3.0)
	controller.call("_update_inventory_text")
	controller.call("_save_game")


func _apply_boss_visual(enemy: CharacterBody3D, accent: Color) -> void:
	if not is_instance_valid(enemy):
		return
	var body_visual: MeshInstance3D = enemy.get("body_visual") as MeshInstance3D
	if body_visual == null:
		return
	var source_material: Material = body_visual.material_override
	if source_material == null and body_visual.mesh != null and body_visual.mesh.get_surface_count() > 0:
		source_material = body_visual.mesh.surface_get_material(0)
	if source_material == null:
		return
	var boss_material: StandardMaterial3D = source_material.duplicate() as StandardMaterial3D
	if boss_material == null:
		return
	boss_material.albedo_color = boss_material.albedo_color.lerp(accent, 0.28)
	boss_material.emission_enabled = true
	boss_material.emission = accent
	boss_material.emission_energy_multiplier = 0.38
	body_visual.material_override = boss_material


func _clear_active_stage() -> void:
	if is_instance_valid(guardian):
		var enemies: Array = controller.get("hostile_agents")
		enemies.erase(guardian)
		guardian.queue_free()
	guardian = null
	if is_instance_valid(stage_root):
		stage_root.queue_free()
	stage_root = null


func _create_objective_altar(position_in_stage: Vector3, glow: StandardMaterial3D, gold: StandardMaterial3D) -> void:
	var pedestal: CylinderMesh = CylinderMesh.new()
	pedestal.top_radius = 1.25
	pedestal.bottom_radius = 1.55
	pedestal.height = 1.35
	pedestal.radial_segments = 8
	_add_mesh(stage_root, "FloorSigilPedestal", pedestal, gold, position_in_stage + Vector3(0.0, 0.68, 0.0))
	var crystal: SphereMesh = SphereMesh.new()
	crystal.radius = 0.52
	crystal.height = 1.2
	crystal.radial_segments = 8
	crystal.rings = 5
	_add_mesh(stage_root, "FloorSigilCrystal", crystal, glow, position_in_stage + Vector3(0.0, 1.8, 0.0), Vector3(0.72, 1.25, 0.72))
	objective_interaction = _add_interaction_body(stage_root, "FloorSigilInteraction", position_in_stage + Vector3(0.0, 1.6, 0.0), Vector3(2.8, 3.2, 2.8), "tower_objective", true)


func _create_stage_portal(portal_name: String, position_in_stage: Vector3, meta_key: String, glow: StandardMaterial3D, stone: StandardMaterial3D) -> void:
	for side in [-1.0, 1.0]:
		_add_mesh(stage_root, portal_name + "_Pillar_" + str(side), _box_mesh(Vector3(0.58, 3.6, 0.58)), stone, position_in_stage + Vector3(side * 1.25, 1.8, 0.0))
	_add_mesh(stage_root, portal_name + "_Lintel", _box_mesh(Vector3(3.1, 0.55, 0.65)), stone, position_in_stage + Vector3(0.0, 3.55, 0.0))
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(2.15, 3.1)
	_add_mesh(stage_root, portal_name + "_Glow", quad, glow, position_in_stage + Vector3(0.0, 1.8, -0.34))
	_add_interaction_body(stage_root, portal_name + "_Interaction", position_in_stage + Vector3(0.0, 1.8, 0.0), Vector3(2.8, 3.8, 1.0), meta_key, true)


func _add_stage_wall(parent: Node3D, wall_name: String, wall_position: Vector3, wall_size: Vector3, material: Material) -> void:
	_add_mesh(parent, wall_name + "_Visual", _box_mesh(wall_size), material, wall_position)
	var body: StaticBody3D = StaticBody3D.new()
	body.name = wall_name + "_Collision"
	body.position = wall_position
	body.collision_layer = 1
	body.collision_mask = 1
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = wall_size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)


func _add_interaction_body(parent: Node3D, body_name: String, body_position: Vector3, body_size: Vector3, meta_key: String, meta_value: bool) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = body_name
	body.position = body_position
	body.collision_layer = 1
	body.collision_mask = 1
	body.set_meta(meta_key, meta_value)
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = body_size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
	return body


func _cell_position(cell: Vector2i) -> Vector3:
	return Vector3((float(cell.x) - 5.0) * CELL_SIZE, 0.0, (float(cell.y) - 5.0) * CELL_SIZE)


func _stage_height(_x: float, _z: float) -> float:
	return STAGE_HEIGHT


func _show_message(message: String, seconds: float) -> void:
	if is_instance_valid(controller) and controller.has_method("_set_message"):
		controller.call("_set_message", message, seconds)


func _add_mesh(parent: Node3D, mesh_name: String, mesh: Mesh, material: Material, mesh_position: Vector3, mesh_scale: Vector3 = Vector3.ONE, mesh_rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = mesh_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = mesh_position
	instance.scale = mesh_scale
	instance.rotation = mesh_rotation
	parent.add_child(instance)
	return instance


func _box_mesh(size: Vector3) -> BoxMesh:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	return mesh


func _material(color: Color, roughness: float, emission_color: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	material.specular_mode = BaseMaterial3D.SPECULAR_TOON
	material.rim_enabled = true
	material.rim = 0.2
	material.rim_tint = 0.78
	if emission_energy > 0.0:
		material.emission_enabled = true
		material.emission = emission_color
		material.emission_energy_multiplier = emission_energy
	return material


func _add_tower_shaft_collision(parent: Node3D) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "TowerShaftCollision"
	body.position = Vector3(0.0, 13.0, 0.0)
	body.collision_layer = 1
	body.collision_mask = 1
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = 4.05
	shape.height = 22.5
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)


func _create_tower_approach_path(ground_height: float, stone: StandardMaterial3D, gold: StandardMaterial3D) -> void:
	for slab_index in range(7):
		var local_z: float = -10.0 - float(slab_index) * 3.25
		var global_point: Vector3 = landmark.to_global(Vector3(0.0, 0.0, local_z))
		var local_y: float = float(height_provider.call(global_point.x, global_point.z)) - ground_height + 0.12
		_add_mesh(landmark, "TowerApproachStone_%02d" % slab_index, _box_mesh(Vector3(3.15, 0.24, 3.35)), stone, Vector3(0.0, local_y, local_z))
		if slab_index % 2 == 0:
			_add_mesh(landmark, "TowerApproachGoldRune_%02d" % slab_index, _box_mesh(Vector3(0.10, 0.08, 2.2)), gold, Vector3(0.0, local_y + 0.16, local_z))


func _apply_stage_atmosphere() -> void:
	if stage_theme.is_empty():
		return
	var sky_color: Color = stage_theme.get("sky", Color(0.3, 0.4, 0.7))
	var palette: Array = stage_theme.get("palette", [])
	var horizon_color: Color = palette[1] if palette.size() > 1 else sky_color.lightened(0.25)
	var cloud_color: Color = horizon_color.lerp(Color.WHITE, 0.22)
	var accent: Color = stage_theme.get("accent", Color(0.3, 0.8, 1.0))
	if sky_material != null:
		sky_material.set_shader_parameter("top_color", sky_color.darkened(0.12))
		sky_material.set_shader_parameter("horizon_color", horizon_color)
		sky_material.set_shader_parameter("cloud_color", cloud_color)
	if environment_resource != null:
		environment_resource.fog_light_color = sky_color.lerp(accent, 0.14)
		environment_resource.fog_density = 0.00112
	if sun_light != null:
		sun_light.light_color = sky_color.lerp(Color(1.0, 0.88, 0.72), 0.28)
		sun_light.light_energy = 1.12


func _restore_valley_atmosphere() -> void:
	if sky_material != null:
		sky_material.set_shader_parameter("top_color", original_sky_top)
		sky_material.set_shader_parameter("horizon_color", original_sky_horizon)
		sky_material.set_shader_parameter("cloud_color", original_sky_cloud)
	if environment_resource != null:
		environment_resource.fog_light_color = original_fog_color
		environment_resource.fog_density = original_fog_density
	if sun_light != null:
		sun_light.light_color = original_sun_color
		sun_light.light_energy = original_sun_energy


func _create_stage_sky_islands(parent: Node3D, rock: StandardMaterial3D, glow: StandardMaterial3D) -> void:
	for island_index in range(4):
		var angle: float = TAU * float(island_index) / 4.0 + 0.35
		var island_position: Vector3 = Vector3(cos(angle) * 31.0, -2.7 + sin(float(island_index) * 1.7) * 1.1, sin(angle) * 31.0)
		var island_mesh: SphereMesh = SphereMesh.new()
		island_mesh.radius = 4.2
		island_mesh.height = 2.4
		island_mesh.radial_segments = 8
		island_mesh.rings = 4
		_add_mesh(parent, "FloatingSkyIsland_%02d" % island_index, island_mesh, rock, island_position, Vector3(1.3, 0.68, 1.0))
		var crystal: CylinderMesh = CylinderMesh.new()
		crystal.top_radius = 0.0
		crystal.bottom_radius = 0.62
		crystal.height = 2.2
		crystal.radial_segments = 6
		_add_mesh(parent, "SkyIslandCrystal_%02d" % island_index, crystal, glow, island_position + Vector3(0.0, 2.1, 0.0))


func _create_stage_motes(parent: Node3D, glow: StandardMaterial3D) -> void:
	var mote_mesh: SphereMesh = SphereMesh.new()
	mote_mesh.radius = 0.12
	mote_mesh.height = 0.24
	mote_mesh.radial_segments = 6
	mote_mesh.rings = 3
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mote_mesh
	multimesh.instance_count = 28
	for mote_index in range(multimesh.instance_count):
		var angle: float = float(mote_index) * 2.399963
		var radius: float = 5.0 + float(mote_index % 6) * 2.6
		var mote_position: Vector3 = Vector3(cos(angle) * radius, 1.8 + float(mote_index % 7) * 0.85, sin(angle) * radius)
		var mote_scale: float = 0.42 + float(mote_index % 3) * 0.16
		multimesh.set_instance_transform(mote_index, Transform3D(Basis().scaled(Vector3.ONE * mote_scale), mote_position))
	var motes: MultiMeshInstance3D = MultiMeshInstance3D.new()
	motes.name = "AnimeStageMotes"
	motes.multimesh = multimesh
	motes.material_override = glow
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(motes)
