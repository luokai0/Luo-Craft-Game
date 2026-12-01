extends Node3D

const WORLD_SEED: int = 734921
const WORLD_GENERATION_VERSION: int = 8
const SAVE_PATH: String = "user://luo_craft_save.json"
const DAY_LENGTH_SECONDS: float = 360.0
const SaveSystem = preload("res://scripts/systems/save_system.gd")
const CharacterScreen = preload("res://scripts/ui/character_screen.gd")
const TerrainSampler = preload("res://scripts/world/terrain_sampler.gd")
const Duskfang = preload("res://scripts/actors/duskfang.gd")
const TowerSystemScript = preload("res://scripts/systems/tower_system.gd")
const CRAFTING_RECIPES: Dictionary = {
	"stone_axe": preload("res://data/recipes/stone_axe.tres"),
	"stone_pickaxe": preload("res://data/recipes/stone_pickaxe.tres"),
	"torch": preload("res://data/recipes/torch.tres")
}
const GEAR_DATA: Dictionary = {
	"iron_sword": {"slot":"weapon","cost":{"wood":5,"stone":8},"stats":{"strength":4,"dexterity":2}},
	"hide_hood": {"slot":"head","cost":{"fiber":8,"berries":2},"stats":{"intelligence":2,"vitality":1}},
	"traveler_vest": {"slot":"chest","cost":{"fiber":12,"wood":4},"stats":{"vitality":3,"strength":1}},
	"grip_gloves": {"slot":"hands","cost":{"fiber":6,"wood":2},"stats":{"strength":1,"dexterity":1}},
	"trail_boots": {"slot":"legs","cost":{"fiber":8,"wood":3},"stats":{"dexterity":2,"vitality":1}},
	"wood_shield": {"slot":"shield","cost":{"wood":7,"fiber":4},"stats":{"vitality":2}},
	"astral_crown": {"slot":"head","cost":{},"stats":{"intelligence":12,"vitality":8,"dexterity":4}}
}
const WORLD_RADIUS: float = 92.0
const TERRAIN_SEGMENTS: int = 256
const FOREST_CLUSTER_CENTERS: Array[Vector2] = [
	Vector2(-45.0, -45.0), Vector2(-55.0, 8.0), Vector2(-47.0, 53.0),
	Vector2(55.0, -58.0), Vector2(58.0, 12.0), Vector2(53.0, 56.0)
]
const FOREST_CLUSTER_TREE_COUNTS: Array[int] = [11, 9, 10, 10, 9, 11]
const FOREST_CLUSTER_RADII: Array[float] = [18.0, 16.5, 19.0, 19.0, 16.5, 18.0]
const FOREST_CLUSTER_CONIFER_CHANCES: Array[float] = [0.14, 0.10, 0.18, 0.70, 0.58, 0.66]
const FOREST_CLUSTER_SHRUB_COUNTS: Array[int] = [3, 3, 3, 3, 3, 3]

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var terrain_sampler: RefCounted
var trail_points: Array[Vector2] = []
var trail_surface_points: Array[Vector2] = []
var meadow_candidate_points: Array[Vector2] = []
var forest_tree_points: Array[Vector2] = []
var forest_tree_cluster_indices: Array[int] = []
var forest_cluster_tree_counts: Array[int] = []
var forest_cluster_conifer_counts: Array[int] = []
var forest_shrub_points: Array[Vector2] = []
var forest_shrub_cluster_counts: Array[int] = []
var ridge_rock_points: Array[Vector2] = []
var river_plant_points: Array[Vector2] = []
var broadleaf_tree_models: Array[PackedScene] = []
var conifer_tree_models: Array[PackedScene] = []
var rock_model_scenes: Array[PackedScene] = []
var bush_model_scene: PackedScene
var berry_bush_model_scene: PackedScene
var nature_models_loaded: int = 0
var player: CharacterBody3D
var camera_pivot: Node3D
var camera_arm: Node3D
var camera_collision_ray: RayCast3D
var camera_distance: float = 7.4
var camera: Camera3D
var player_visual_root: Node3D
var player_arm_pivots: Array[Node3D] = []
var player_leg_pivots: Array[Node3D] = []
var player_hair_pivots: Array[Node3D] = []
var player_hair_base_rotations: Array[Vector3] = []
var player_eye_parts: Array[MeshInstance3D] = []
var player_eye_base_scales: Array[Vector3] = []
var player_blink_countdown: float = 3.8
var player_blink_phase: float = 0.0
var camera_follow_initialized: bool = false
var camera_bob_offset: float = 0.0
var interaction_ray: RayCast3D
var sun: DirectionalLight3D
var world_environment_resource: Environment
var sky_material: ShaderMaterial
var grass_detail_instances: MultiMeshInstance3D
var wildflower_instances: MultiMeshInstance3D
var understory_instances: MultiMeshInstance3D
var forest_floor_instances: MultiMeshInstance3D
var fallen_log_instances: MultiMeshInstance3D
var river_reed_instances: MultiMeshInstance3D
var world_root: Node3D
var tower_system: Node
var ui_layer: CanvasLayer
var hud: Control
var inventory_panel: PanelContainer
var character_screen: Control
var inventory_label: Label
var status_label: Label
var target_label: Label
var camera_hint_label: Label
var action_button: Button
var joystick_base: Panel
var joystick_knob: Panel
var tools_panel: PanelContainer
var day_label: Label
var message_label: Label
var torch_light: OmniLight3D
var torch_button: Button
var is_tools_open: bool = false
var camera_sensitivity: float = 1.0
var jump_buffer_remaining: float = 0.0
var coyote_remaining: float = 0.0
const JUMP_BUFFER_SECONDS: float = 0.16
const COYOTE_SECONDS: float = 0.13
const MOVE_ACCELERATION: float = 22.0
const MOVE_DECELERATION: float = 27.0
const AIR_CONTROL_ACCELERATION: float = 8.0
var resource_nodes: Dictionary = {}
var regrowth_data: Dictionary = {}
var regrowth_timers: Dictionary = {}
var wildlife_agents: Array[Dictionary] = []
var hostile_agents: Array[CharacterBody3D] = []
var tree_crowns: Array[Node3D] = []
var wildflower_material: ShaderMaterial
var anime_mote_instances: MultiMeshInstance3D
var anime_mote_positions: Array[Vector3] = []
var anime_mote_phases: Array[float] = []
var message_tween: Tween
var last_day_phase: String = ""
var campfire_lights: Array[OmniLight3D] = []
var campfire_flames: Array[MeshInstance3D] = []
var wind_clock: float = 0.0
var camera_feedback_strength: float = 0.0
var camera_feedback_clock: float = 0.0
var combo_index: int = 0
var combo_window: float = 0.0
var attack_recovery: float = 0.0
var dodge_remaining: float = 0.0
var invulnerability_remaining: float = 0.0
var dodge_direction: Vector3 = Vector3.ZERO
var dodge_cooldown: float = 0.0
var attack_swing: float = 0.0
var enemies_defeated_total: int = 0
var resources_gathered_total: int = 0
var quest_label: Label
var field_quest_completed: bool = false
var weather_intensity: float = 0.0
var weather_target: float = 0.0
var weather_change_timer: float = 48.0
var harvested_ids: Array[String] = []
var campfire_positions: Array[Vector3] = []
var inventory: Dictionary = {"wood": 0, "stone": 0, "fiber": 0, "berries": 0, "axe": 0, "pickaxe": 0, "torch": 0}
var hunger: float = 100.0
var thirst: float = 100.0
var health: float = 100.0
var stamina: float = 100.0
var mana: float = 100.0
var max_health: float = 100.0
var max_stamina: float = 100.0
var max_mana: float = 110.0
var character_attributes: Dictionary = {"strength":10,"dexterity":10,"intelligence":10,"vitality":10}
var equipment: Dictionary = {"head":"","chest":"","hands":"","legs":"","weapon":"","shield":""}
var ability_cooldowns: Dictionary = {"mend":0.0,"dash":0.0,"fortify":0.0,"forager":0.0,"emberlight":0.0,"watersense":0.0}
var ability_buffs: Dictionary = {"fortify":0.0,"forager":0.0,"dash":0.0,"emberlight":0.0}
var ability_light: OmniLight3D
var is_sprinting: bool = false
var survival_ui_timer: float = 0.0
var shelter_positions: Array[Vector3] = []
var shelter_facings: Array[float] = []
var workbench_positions: Array[Vector3] = []
var workbench_facings: Array[float] = []
var survival_label: Label
var world_time: float = 0.28
var world_day: int = 1
var autosave_elapsed: float = 0.0
const AUTOSAVE_INTERVAL_SECONDS: float = 60.0
var joystick_vector: Vector2 = Vector2.ZERO
var active_joystick_touch: int = -1
var active_look_touch: int = -1
var joystick_origin: Vector2 = Vector2.ZERO
var message_seconds: float = 0.0
var is_inventory_open: bool = false
var is_paused: bool = false
var move_speed: float = 5.2

var grass_material: ShaderMaterial
var grass_blade_material: ShaderMaterial
var trunk_material: StandardMaterial3D
var leaf_material: StandardMaterial3D
var canopy_materials: Array[StandardMaterial3D] = []
var rock_material: StandardMaterial3D
var plant_material: StandardMaterial3D
var berry_material: StandardMaterial3D
var deer_material: StandardMaterial3D
var deer_light_material: StandardMaterial3D
var deer_dark_material: StandardMaterial3D
var water_material: Material
var trail_material: StandardMaterial3D
var shore_material: StandardMaterial3D
var fern_material: Material
var rune_material: StandardMaterial3D
var moss_patch_material: StandardMaterial3D
var reed_material: Material
var stone_ring_material: StandardMaterial3D
var flame_material: StandardMaterial3D

func _ready() -> void:
	if OS.has_feature("android"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
	rng.seed = WORLD_SEED
	terrain_sampler = TerrainSampler.new()
	terrain_sampler.configure_from_seed(WORLD_SEED, WORLD_RADIUS)
	_create_materials()
	_load_nature_models()
	_create_world_environment()
	_create_terrain()
	_create_river()
	_create_mosslight_falls()
	_create_world_landmarks()
	_scatter_resources()
	_scatter_forest_shrubs()
	_build_meadow_candidate_pool()
	_scatter_ground_details()
	_scatter_wildflowers()
	_scatter_ferns()
	_scatter_forest_floor_details()
	_scatter_river_reeds()
	_create_whispering_stone_circle(Vector2(-43.0, 34.0))
	_scatter_wildlife()
	_create_anime_atmosphere()
	_create_player()
	tower_system = TowerSystemScript.new()
	tower_system.name = "TowerSystem"
	world_root.add_child(tower_system)
	tower_system.call("configure", self, world_root, player, Callable(self, "_height_at"))
	_create_hud()
	_load_game()
	_recalculate_character_stats()
	_spawn_duskfangs()
	_update_inventory_text()
	_set_message("Mosslight Valley — gather, craft, and make this place yours.", 5.0)
	print("AETHERWILD_GAMEPLAY_READY renderer=%s driver=%s" % [
		RenderingServer.get_current_rendering_method(),
		RenderingServer.get_current_rendering_driver_name()
	])

func _process(delta: float) -> void:
	if is_paused:
		return
	_advance_world_clock(delta)
	autosave_elapsed += delta
	if autosave_elapsed >= AUTOSAVE_INTERVAL_SECONDS:
		autosave_elapsed = 0.0
		_save_game()
	_update_day_cycle()
	_update_ability_timers(delta)
	_update_combat_timers(delta)
	_update_weather(delta)
	_update_survival(delta)
	_update_resource_regrowth(delta)
	_update_wildlife(delta)
	_update_world_ambience(delta)
	_update_player_animation(delta)
	_update_camera_follow(delta)
	_update_camera_feedback(delta)
	if message_seconds > 0.0:
		message_seconds -= delta
		if message_seconds <= 0.0 and is_instance_valid(message_label):
			message_seconds = -1.0
			if is_instance_valid(message_tween) and message_tween.is_running():
				message_tween.kill()
			message_tween = create_tween().set_ignore_time_scale(true)
			message_tween.tween_property(message_label, "modulate:a", 0.0, 0.18)
			message_tween.tween_callback(func() -> void:
				if message_seconds < 0.0 and is_instance_valid(message_label):
					message_label.text = ""
			)
	_update_target_hint()


func _advance_world_clock(delta: float) -> void:
	if delta <= 0.0:
		return
	var total_time: float = world_time + delta / DAY_LENGTH_SECONDS
	var completed_days: int = int(floorf(total_time))
	if completed_days > 0:
		world_day += completed_days
	world_time = fposmod(total_time, 1.0)


func _physics_process(delta: float) -> void:
	if is_paused or not is_instance_valid(player):
		return
	var input_vector: Vector2 = joystick_vector
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_vector.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_vector.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_vector.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_vector.y += 1.0
	var look_input: Vector2 = Vector2.ZERO
	for joy_id in Input.get_connected_joypads():
		var stick_move: Vector2 = Vector2(Input.get_joy_axis(joy_id, JOY_AXIS_LEFT_X), Input.get_joy_axis(joy_id, JOY_AXIS_LEFT_Y))
		if stick_move.length() > 0.18:
			input_vector += stick_move
		var stick_look: Vector2 = Vector2(Input.get_joy_axis(joy_id, JOY_AXIS_RIGHT_X), Input.get_joy_axis(joy_id, JOY_AXIS_RIGHT_Y))
		if stick_look.length() > 0.18:
			look_input = stick_look.limit_length(1.0)
			break
	if look_input.length() > 0.18:
		_rotate_camera(look_input * delta * 280.0)
	input_vector = input_vector.limit_length(1.0)
	var has_move_input: bool = input_vector.length_squared() > 0.012
	var sprint_requested: bool = is_sprinting or Input.is_key_pressed(KEY_SHIFT)
	var sprint_active: bool = sprint_requested and has_move_input and stamina > 0.5
	var current_speed: float = (8.2 if sprint_active else move_speed) * (1.22 if float(ability_buffs.get("dash",0.0)) > 0.0 else 1.0)
	if sprint_active:
		stamina = maxf(0.0, stamina - maxf(10.0, 22.0 - float(character_attributes.get("dexterity",10)) * 0.25) * delta)
		if stamina <= 0.5:
			is_sprinting = false
	else:
		var stamina_recovery: float = (18.0 if _is_inside_shelter() else 13.0) + float(character_attributes.get("dexterity",10)) * 0.16
		stamina = minf(max_stamina, stamina + stamina_recovery * delta)
	var forward: Vector3 = -camera_pivot.global_basis.z
	var right: Vector3 = camera_pivot.global_basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()
	var direction: Vector3 = (right * input_vector.x + forward * -input_vector.y).normalized()
	var target_horizontal: Vector2 = Vector2(direction.x, direction.z) * current_speed
	var current_horizontal: Vector2 = Vector2(player.velocity.x, player.velocity.z)
	var grounded: bool = player.is_on_floor()
	if grounded:
		coyote_remaining = COYOTE_SECONDS
	else:
		coyote_remaining = maxf(0.0, coyote_remaining - delta)
	var acceleration: float = MOVE_ACCELERATION if has_move_input else MOVE_DECELERATION
	if not grounded:
		acceleration = AIR_CONTROL_ACCELERATION
	current_horizontal = current_horizontal.move_toward(target_horizontal, acceleration * delta)
	player.velocity.x = current_horizontal.x
	player.velocity.z = current_horizontal.y
	if direction.length_squared() > 0.001:
		var turn_weight: float = 1.0 - exp(-12.0 * delta)
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-direction.x, -direction.z), turn_weight)
	if grounded and player.velocity.y < 0.0:
		player.velocity.y = -0.15
	else:
		player.velocity.y -= 19.0 * delta
	if jump_buffer_remaining > 0.0:
		if coyote_remaining > 0.0:
			_perform_jump()
		else:
			jump_buffer_remaining = maxf(0.0, jump_buffer_remaining - delta)
	if dodge_remaining > 0.0:
		player.velocity.x = dodge_direction.x * 12.5
		player.velocity.z = dodge_direction.z * 12.5
	player.move_and_slide()
	_constrain_player_to_world()
	_update_camera_collision()


func _update_camera_collision() -> void:
	if not is_instance_valid(camera_arm) or not is_instance_valid(camera) or not is_instance_valid(camera_collision_ray):
		return
	camera_collision_ray.force_raycast_update()
	camera_distance = 7.4
	if camera_collision_ray.is_colliding():
		var hit_local: Vector3 = camera_arm.to_local(camera_collision_ray.get_collision_point())
		camera_distance = clampf(hit_local.z - 0.32, 2.0, 7.4)
	camera.position = Vector3(0.0, 0.0, camera_distance)


func _constrain_player_to_world() -> void:
	if is_instance_valid(tower_system) and bool(tower_system.call("is_inside_tower")):
		return
	if not is_instance_valid(player):
		return
	var horizontal: Vector2 = Vector2(player.global_position.x, player.global_position.z)
	var safe_radius: float = WORLD_RADIUS - 4.0
	if horizontal.length() > safe_radius:
		horizontal = horizontal.normalized() * safe_radius
		var clamped_position: Vector3 = player.global_position
		clamped_position.x = horizontal.x
		clamped_position.z = horizontal.y
		var boundary_height: float = _height_at(clamped_position.x, clamped_position.z)
		if clamped_position.y < boundary_height + 0.18:
			clamped_position.y = boundary_height + 0.20
		player.global_position = clamped_position
		player.velocity.x = 0.0
		player.velocity.z = 0.0
		if message_seconds <= 0.0:
			_set_message("The valley ends beyond these ridges.", 1.8)
	if player.global_position.y < _height_at(player.global_position.x, player.global_position.z) - 8.0:
		_recover_player_to_safe_spawn("You were returned to safe ground.")

func _recover_player_to_safe_spawn(message: String) -> void:
	if not is_instance_valid(player):
		return
	player.global_position = Vector3(0.0, _height_at(0.0, 0.0) + 0.20, 0.0)
	player.velocity = Vector3.ZERO
	_set_message(message, 3.0)

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		var joy_button: InputEventJoypadButton = event as InputEventJoypadButton
		if joy_button.button_index == JOY_BUTTON_LEFT_STICK:
			is_sprinting = joy_button.pressed
			return
		if not joy_button.pressed:
			return
		match joy_button.button_index:
			JOY_BUTTON_A:
				if not is_paused:
					_jump()
			JOY_BUTTON_X:
				if not is_paused:
					_interact()
			JOY_BUTTON_Y, JOY_BUTTON_START:
				_toggle_inventory()
			JOY_BUTTON_B:
				_toggle_tools()
		return
	if not event is InputEventKey:
		return
	var key: InputEventKey = event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode == KEY_I or (key.keycode == KEY_ESCAPE and (is_inventory_open or is_tools_open)):
		if is_tools_open:
			_toggle_tools()
		else:
			_toggle_inventory()
		return
	if key.keycode == KEY_T:
		_toggle_tools()
		return
	if is_paused:
		return
	match key.keycode:
		KEY_E:
			_interact()
		KEY_SPACE:
			_jump()
		KEY_F5:
			_save_game()


func _unhandled_input(event: InputEvent) -> void:
	# GUI Controls get first refusal; only unhandled touches reach world controls.
	if is_paused:
		return
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			if active_joystick_touch == -1 and touch.position.x < viewport_size.x * 0.48 and touch.position.y > viewport_size.y * 0.38:
				active_joystick_touch = touch.index
				var pad_radius: float = 74.0
				joystick_origin = Vector2(
					clampf(touch.position.x, pad_radius + 12.0, viewport_size.x * 0.48 - pad_radius),
					clampf(touch.position.y, pad_radius + 12.0, viewport_size.y - pad_radius - 18.0)
				)
				if is_instance_valid(joystick_base):
					joystick_base.set_anchors_preset(Control.PRESET_TOP_LEFT)
					joystick_base.global_position = joystick_origin - joystick_base.size * 0.5
				_set_joystick(touch.position)
			elif active_look_touch == -1 and touch.position.x > viewport_size.x * 0.50:
				active_look_touch = touch.index
		else:
			if touch.index == active_joystick_touch:
				active_joystick_touch = -1
				joystick_vector = Vector2.ZERO
				if is_instance_valid(joystick_base):
					joystick_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
					joystick_base.position = Vector2(34.0, -188.0)
				_update_joystick_visual()
			if touch.index == active_look_touch:
				active_look_touch = -1
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if drag.index == active_joystick_touch:
			_set_joystick(drag.position)
		elif drag.index == active_look_touch:
			_rotate_camera(drag.relative)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_rotate_camera((event as InputEventMouseMotion).screen_relative)


func _load_nature_models() -> void:
	var broadleaf_paths: Array[String] = [
		"res://assets/third_party/quaternius/nature_pack/CommonTree_1.glb",
		"res://assets/third_party/quaternius/nature_pack/CommonTree_3.glb",
		"res://assets/third_party/quaternius/nature_pack/BirchTree_1.glb"
	]
	var conifer_paths: Array[String] = [
		"res://assets/third_party/quaternius/nature_pack/PineTree_1.glb",
		"res://assets/third_party/quaternius/nature_pack/PineTree_3.glb"
	]
	for path in broadleaf_paths:
		var resource: Resource = load(path)
		if resource is PackedScene:
			broadleaf_tree_models.append(resource as PackedScene)
			nature_models_loaded += 1
	for path in conifer_paths:
		var resource: Resource = load(path)
		if resource is PackedScene:
			conifer_tree_models.append(resource as PackedScene)
			nature_models_loaded += 1
	for path in [
		"res://assets/third_party/quaternius/nature_pack/Rock_1.glb",
		"res://assets/third_party/quaternius/nature_pack/Rock_4.glb"
	]:
		var resource: Resource = load(path)
		if resource is PackedScene:
			rock_model_scenes.append(resource as PackedScene)
			nature_models_loaded += 1
	var bush_resource: Resource = load("res://assets/third_party/quaternius/nature_pack/Bush_1.glb")
	if bush_resource is PackedScene:
		bush_model_scene = bush_resource as PackedScene
		nature_models_loaded += 1
	var berry_resource: Resource = load("res://assets/third_party/quaternius/nature_pack/BushBerries_1.glb")
	if berry_resource is PackedScene:
		berry_bush_model_scene = berry_resource as PackedScene
		nature_models_loaded += 1


func _create_materials() -> void:
	grass_material = ShaderMaterial.new()
	grass_material.shader = load("res://shaders/terrain_ground.gdshader") as Shader
	grass_material.set_shader_parameter("macro_scale", 0.24)
	grass_material.set_shader_parameter("micro_scale", 2.4)
	trunk_material = _material(Color(0.30, 0.19, 0.11), 0.9)
	leaf_material = _material(Color(0.17, 0.46, 0.23), 0.92)
	canopy_materials = [
		_material(Color(0.10, 0.31, 0.18), 0.94),
		_material(Color(0.17, 0.43, 0.22), 0.92),
		_material(Color(0.29, 0.54, 0.25), 0.90)
	]
	rock_material = _material(Color(0.38, 0.42, 0.43), 0.88)
	plant_material = _material(Color(0.48, 0.62, 0.30), 0.9)
	berry_material = _material(Color(0.68, 0.12, 0.20), 0.34)
	deer_material = _material(Color(0.40, 0.25, 0.15), 0.82)
	deer_light_material = _material(Color(0.66, 0.48, 0.29), 0.78)
	deer_dark_material = _material(Color(0.17, 0.12, 0.09), 0.9)
	var flowing_water: ShaderMaterial = ShaderMaterial.new()
	flowing_water.shader = load("res://shaders/river_water.gdshader") as Shader
	flowing_water.set_shader_parameter("deep_color", Color(0.035, 0.22, 0.31, 0.86))
	flowing_water.set_shader_parameter("shallow_color", Color(0.16, 0.48, 0.52, 0.72))
	flowing_water.set_shader_parameter("flow_speed", 0.035)
	water_material = flowing_water
	trail_material = _material(Color(0.25, 0.22, 0.16), 0.98)
	shore_material = _material(Color.WHITE, 0.94)
	shore_material.vertex_color_use_as_albedo = true
	var fern_sway: ShaderMaterial = ShaderMaterial.new()
	fern_sway.shader = load("res://shaders/foliage_sway.gdshader") as Shader
	fern_sway.set_shader_parameter("sway_strength", 0.055)
	fern_sway.set_shader_parameter("sway_speed", 0.82)
	fern_material = fern_sway
	var grass_sway: ShaderMaterial = ShaderMaterial.new()
	grass_sway.shader = load("res://shaders/foliage_sway.gdshader") as Shader
	grass_sway.set_shader_parameter("sway_strength", 0.12)
	grass_sway.set_shader_parameter("sway_speed", 0.74)
	grass_blade_material = grass_sway
	rune_material = _material(Color(0.32, 0.76, 0.68), 0.32)
	rune_material.emission_enabled = true
	rune_material.emission = Color(0.08, 0.42, 0.34)
	rune_material.emission_energy_multiplier = 0.65
	moss_patch_material = _material(Color.WHITE, 1.0)
	moss_patch_material.vertex_color_use_as_albedo = true
	var reed_sway: ShaderMaterial = ShaderMaterial.new()
	reed_sway.shader = load("res://shaders/foliage_sway.gdshader") as Shader
	reed_sway.set_shader_parameter("sway_strength", 0.085)
	reed_sway.set_shader_parameter("sway_speed", 1.08)
	reed_material = reed_sway
	wildflower_material = ShaderMaterial.new()
	wildflower_material.shader = load("res://shaders/foliage_sway.gdshader") as Shader
	wildflower_material.set_shader_parameter("sway_strength", 0.075)
	wildflower_material.set_shader_parameter("sway_speed", 0.96)
	stone_ring_material = _material(Color(0.25, 0.29, 0.30), 0.95)
	flame_material = _material(Color(1.0, 0.38, 0.07), 0.35)
	flame_material.emission_enabled = true
	flame_material.emission = Color(1.0, 0.19, 0.025)
	flame_material.emission_energy_multiplier = 2.4

func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_TOON
	mat.rim_enabled = true
	mat.rim = 0.18
	mat.rim_tint = 0.68
	return mat

func _apply_anime_material_style(root_node: Node) -> void:
	if root_node is MeshInstance3D:
		var mesh_instance: MeshInstance3D = root_node as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface_index in range(mesh_instance.mesh.get_surface_count()):
				var source_material: Material = mesh_instance.get_active_material(surface_index)
				if source_material is StandardMaterial3D:
					var stylized: StandardMaterial3D = (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
					stylized.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
					stylized.specular_mode = BaseMaterial3D.SPECULAR_TOON
					stylized.rim_enabled = true
					stylized.rim = 0.16
					stylized.rim_tint = 0.72
					stylized.roughness = maxf(stylized.roughness, 0.72)
					mesh_instance.set_surface_override_material(surface_index, stylized)
	for child in root_node.get_children():
		_apply_anime_material_style(child)

func _create_world_environment() -> void:
	world_root = Node3D.new()
	world_root.name = "World"
	add_child(world_root)
	world_environment_resource = Environment.new()
	world_environment_resource.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	sky_material = ShaderMaterial.new()
	sky_material.shader = load("res://shaders/anime_sky.gdshader") as Shader
	sky_material.set_shader_parameter("top_color", Color(0.14, 0.43, 0.78))
	sky_material.set_shader_parameter("horizon_color", Color(0.76, 0.88, 0.97))
	sky_material.set_shader_parameter("cloud_color", Color(0.98, 0.97, 0.91))
	sky_material.set_shader_parameter("cloud_strength", 0.72)
	sky_material.set_shader_parameter("stars_strength", 0.0)
	sky_material.set_shader_parameter("sun_strength", 1.0)
	sky.sky_material = sky_material
	world_environment_resource.sky = sky
	world_environment_resource.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	world_environment_resource.ambient_light_energy = 0.94
	world_environment_resource.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment_resource.fog_enabled = true
	world_environment_resource.fog_light_color = Color(0.58, 0.75, 0.86)
	world_environment_resource.fog_density = 0.00092
	var world_environment: WorldEnvironment = WorldEnvironment.new()
	world_environment.environment = world_environment_resource
	add_child(world_environment)
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-38.0, -28.0, 0.0)
	sun.light_energy = 1.28
	sun.light_color = Color(1.0, 0.93, 0.82)
	# Use one directional shadow caster on Vulkan Mobile for grounded silhouettes.
	# Keep shadows disabled on the GLES3 Compatibility fallback: older Android
	# drivers can exceed fragment-uniform limits with directional shadow variants.
	var active_renderer: String = RenderingServer.get_current_rendering_method()
	sun.shadow_enabled = active_renderer == "mobile"
	sun.directional_shadow_max_distance = 52.0
	sun.shadow_bias = 0.045
	sun.shadow_normal_bias = 1.0
	sun.shadow_opacity = 0.78
	sun.shadow_blur = 1.0
	add_child(sun)

func _river_center(z: float) -> float:
	return terrain_sampler.river_center(z)


func _river_bank_distance_at(z: float, side: float) -> float:
	var center_x: float = _river_center(z)
	var water_level: float = _height_at(center_x, z) + 0.52
	var low: float = 0.0
	var high: float = 12.0
	var found_crossing: bool = false
	# Find the first shoreline crossing before refining it. Small procedural
	# noise can make the bank profile locally non-monotonic.
	var previous_distance: float = 0.0
	for scan_step in range(1, 49):
		var candidate_distance: float = float(scan_step) * 0.25
		if _height_at(center_x + side * candidate_distance, z) >= water_level:
			low = previous_distance
			high = candidate_distance
			found_crossing = true
			break
		previous_distance = candidate_distance
	if not found_crossing:
		return high
	for _iteration in range(18):
		var middle: float = (low + high) * 0.5
		if _height_at(center_x + side * middle, z) < water_level:
			low = middle
		else:
			high = middle
	return (low + high) * 0.5


func _smooth_range(edge_a: float, edge_b: float, value: float) -> float:
	return terrain_sampler.smooth_range(edge_a, edge_b, value)


func _height_at(x: float, z: float) -> float:
	return terrain_sampler.height_at(x, z)

func _create_terrain() -> void:
	var segments: int = TERRAIN_SEGMENTS
	var extent: float = WORLD_RADIUS
	var step: float = extent * 2.0 / float(segments)
	var row_width: int = segments + 1
	var height_samples := PackedFloat32Array()
	height_samples.resize(row_width * row_width)
	# Sample the authoritative land surface once. The same immutable height
	# buffer drives vertex elevation, slope-aware biome colors and Jolt collision.
	for z_index in range(row_width):
		var sample_z: float = -extent + float(z_index) * step
		for x_index in range(row_width):
			var sample_x: float = -extent + float(x_index) * step
			height_samples[z_index * row_width + x_index] = _height_at(sample_x, sample_z)

	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Emit each shared grid vertex exactly once so smooth normals are generated
	# across cell boundaries without duplicate seam vertices.
	for z_index in range(row_width):
		var sample_z: float = -extent + float(z_index) * step
		for x_index in range(row_width):
			var sample_x: float = -extent + float(x_index) * step
			var sample_index: int = z_index * row_width + x_index
			var elevation: float = height_samples[sample_index]
			var local_slope: float = terrain_sampler.slope_from_grid(height_samples, row_width, x_index, z_index, step)
			surface.set_uv(Vector2(sample_x * 0.10, sample_z * 0.10))
			surface.set_color(_terrain_color(sample_x, sample_z, elevation, local_slope))
			surface.add_vertex(Vector3(sample_x, elevation, sample_z))
	# Preserve the original triangle winding while referencing the shared grid.
	for z_index in range(segments):
		for x_index in range(segments):
			var top_left: int = z_index * row_width + x_index
			var top_right: int = top_left + 1
			var bottom_left: int = top_left + row_width
			var bottom_right: int = bottom_left + 1
			surface.add_index(top_left)
			surface.add_index(top_right)
			surface.add_index(bottom_left)
			surface.add_index(top_right)
			surface.add_index(bottom_right)
			surface.add_index(bottom_left)
	surface.generate_normals()
	var terrain_mesh: ArrayMesh = surface.commit()
	var terrain_body: StaticBody3D = StaticBody3D.new()
	terrain_body.name = "ValleyTerrain"
	terrain_body.collision_layer = 1
	terrain_body.collision_mask = 1
	var terrain_visual: MeshInstance3D = MeshInstance3D.new()
	terrain_visual.name = "TerrainSurface"
	terrain_visual.mesh = terrain_mesh
	terrain_visual.material_override = grass_material
	terrain_body.add_child(terrain_visual)
	# Keep collision samples byte-for-byte aligned with the rendered heightfield.
	var heightmap: HeightMapShape3D = HeightMapShape3D.new()
	heightmap.map_width = row_width
	heightmap.map_depth = row_width
	heightmap.map_data = height_samples
	var terrain_collision: CollisionShape3D = CollisionShape3D.new()
	terrain_collision.name = "TerrainCollision"
	terrain_collision.shape = heightmap
	terrain_collision.scale = Vector3(step, 1.0, step)
	terrain_collision.disabled = false
	terrain_body.add_child(terrain_collision)
	world_root.add_child(terrain_body)


func _terrain_color(x: float, z: float, elevation: float, local_slope: float = -1.0) -> Color:
	return terrain_sampler.terrain_color(x, z, elevation, local_slope)

func _create_river() -> void:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments: int = 128
	var row_spacing: float = 176.0 / float(segments)
	# Each row has left bank, deepest channel and right bank vertices.
	for row in range(segments + 1):
		var z: float = -88.0 + float(row) * row_spacing
		var center_x: float = _river_center(z)
		var left_width: float = _river_bank_distance_at(z, -1.0)
		var right_width: float = _river_bank_distance_at(z, 1.0)
		var water_level: float = _height_at(center_x, z) + 0.52
		var left_x: float = center_x - left_width
		var right_x: float = center_x + right_width
		surface.set_color(Color(1.0, 1.0, 1.0, 1.0))
		surface.set_uv(Vector2(float(row) * 0.08, 0.0))
		surface.add_vertex(Vector3(left_x, water_level, z))
		surface.set_color(Color(0.0, 1.0, 1.0, 1.0))
		surface.set_uv(Vector2(float(row) * 0.08, 0.5))
		surface.add_vertex(Vector3(center_x, water_level, z))
		surface.set_color(Color(1.0, 1.0, 1.0, 1.0))
		surface.set_uv(Vector2(float(row) * 0.08, 1.0))
		surface.add_vertex(Vector3(right_x, water_level, z))
	for row in range(segments):
		var left_top: int = row * 3
		var center_top: int = left_top + 1
		var right_top: int = left_top + 2
		var left_bottom: int = left_top + 3
		var center_bottom: int = left_top + 4
		var right_bottom: int = left_top + 5
		surface.add_index(left_top)
		surface.add_index(center_top)
		surface.add_index(left_bottom)
		surface.add_index(center_top)
		surface.add_index(center_bottom)
		surface.add_index(left_bottom)
		surface.add_index(center_top)
		surface.add_index(right_top)
		surface.add_index(center_bottom)
		surface.add_index(right_top)
		surface.add_index(right_bottom)
		surface.add_index(center_bottom)
	surface.generate_normals()
	var river: MeshInstance3D = MeshInstance3D.new()
	river.name = "MosslightRiver"
	river.mesh = surface.commit()
	river.material_override = water_material
	world_root.add_child(river)

func _scatter_ground_details() -> void:
	var detail_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	detail_rng.seed = WORLD_SEED + 421
	var grass_points: Array[Vector2] = []
	var grass_palette: Array[Color] = [Color(0.31, 0.47, 0.20), Color(0.39, 0.55, 0.24), Color(0.45, 0.60, 0.29)]
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	var blade: CylinderMesh = CylinderMesh.new()
	blade.top_radius = 0.018
	blade.bottom_radius = 0.055
	blade.height = 0.62
	blade.radial_segments = 5
	multi.mesh = blade
	multi.instance_count = 420
	for i in range(multi.instance_count):
		var point: Vector2 = _random_meadow_point(detail_rng)
		grass_points.append(point)
		var scale_x: float = detail_rng.randf_range(0.65, 1.35)
		var scale_y: float = detail_rng.randf_range(0.65, 1.45)
		var yaw: float = detail_rng.randf_range(0.0, TAU)
		var basis: Basis = _terrain_aligned_basis(point.x, point.y, yaw, Vector3(scale_x, scale_y, scale_x))
		var transform: Transform3D = Transform3D(basis, Vector3(point.x, _height_at(point.x, point.y) + 0.28 * scale_y, point.y))
		multi.set_instance_transform(i, transform)
		multi.set_instance_color(i, grass_palette[detail_rng.randi_range(0, grass_palette.size() - 1)])
	grass_detail_instances = MultiMeshInstance3D.new()
	grass_detail_instances.name = "GroundDetails"
	grass_detail_instances.multimesh = multi
	grass_detail_instances.set_meta("placement_points", grass_points)
	grass_detail_instances.material_override = grass_blade_material
	world_root.add_child(grass_detail_instances)


func _scatter_wildflowers() -> void:
	var flower_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	flower_rng.seed = WORLD_SEED + 631
	var flower_points: Array[Vector2] = []
	var available_pool_indices: Array[int] = []
	for pool_index in range(meadow_candidate_points.size()):
		available_pool_indices.append(pool_index)
	var target_flower_count: int = mini(180, available_pool_indices.size())
	for i in range(target_flower_count):
		var chosen_slot: int = flower_rng.randi_range(0, available_pool_indices.size() - 1)
		var chosen_pool_index: int = available_pool_indices[chosen_slot]
		flower_points.append(meadow_candidate_points[chosen_pool_index])
		available_pool_indices.remove_at(chosen_slot)
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	var bloom: SphereMesh = SphereMesh.new()
	bloom.radius = 0.095
	bloom.height = 0.13
	bloom.radial_segments = 6
	bloom.rings = 3
	multi.mesh = bloom
	multi.instance_count = flower_points.size()
	var palette: Array[Color] = [Color(0.91, 0.78, 0.48), Color(0.78, 0.73, 0.88), Color(0.91, 0.88, 0.72), Color(0.76, 0.42, 0.38)]
	for i in range(multi.instance_count):
		var point: Vector2 = flower_points[i]
		var scale_value: float = flower_rng.randf_range(0.65, 1.25)
		var yaw: float = flower_rng.randf_range(0.0, TAU)
		var basis: Basis = _terrain_aligned_basis(point.x, point.y, yaw, Vector3.ONE * scale_value)
		multi.set_instance_transform(i, Transform3D(basis, Vector3(point.x, _height_at(point.x, point.y) + 0.22 * scale_value, point.y)))
		multi.set_instance_color(i, palette[flower_rng.randi_range(0, palette.size() - 1)])
	var bloom_material: StandardMaterial3D = _material(Color.WHITE, 0.72)
	bloom_material.vertex_color_use_as_albedo = true
	wildflower_instances = MultiMeshInstance3D.new()
	wildflower_instances.name = "WildflowerDrifts"
	wildflower_instances.multimesh = multi
	wildflower_instances.set_meta("placement_points", flower_points)
	wildflower_instances.material_override = wildflower_material
	world_root.add_child(wildflower_instances)



func _create_mosslight_falls() -> void:
	var center_x: float = _river_center(42.0)
	var upstream_y: float = _height_at(center_x, 40.0) + 0.52
	var downstream_y: float = _height_at(center_x, 44.0) + 0.52
	var half_width: float = 3.3
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left_top: Vector3 = Vector3(center_x - half_width, upstream_y, 42.0)
	var right_top: Vector3 = Vector3(center_x + half_width, upstream_y, 42.0)
	var left_bottom: Vector3 = Vector3(center_x - half_width, downstream_y, 42.0)
	var right_bottom: Vector3 = Vector3(center_x + half_width, downstream_y, 42.0)
	surface.set_color(Color(0.72, 0.88, 0.91, 0.72))
	surface.set_uv(Vector2(0.0, 0.0))
	surface.add_vertex(left_top)
	surface.set_color(Color(0.72, 0.88, 0.91, 0.72))
	surface.set_uv(Vector2(0.0, 1.0))
	surface.add_vertex(left_bottom)
	surface.set_color(Color(0.72, 0.88, 0.91, 0.72))
	surface.set_uv(Vector2(1.0, 0.0))
	surface.add_vertex(right_top)
	surface.set_color(Color(0.72, 0.88, 0.91, 0.72))
	surface.set_uv(Vector2(1.0, 0.0))
	surface.add_vertex(right_top)
	surface.set_color(Color(0.72, 0.88, 0.91, 0.72))
	surface.set_uv(Vector2(0.0, 1.0))
	surface.add_vertex(left_bottom)
	surface.set_color(Color(0.72, 0.88, 0.91, 0.72))
	surface.set_uv(Vector2(1.0, 1.0))
	surface.add_vertex(right_bottom)
	surface.generate_normals()
	var falls: Node3D = Node3D.new()
	falls.name = "MosslightFalls"
	var curtain: MeshInstance3D = MeshInstance3D.new()
	curtain.name = "WaterCurtain"
	curtain.mesh = surface.commit()
	var falls_material: ShaderMaterial = ShaderMaterial.new()
	falls_material.shader = load("res://shaders/waterfall.gdshader") as Shader
	falls_material.set_shader_parameter("water_tint", Color(0.78, 0.91, 0.94, 0.72))
	falls_material.set_shader_parameter("flow_speed", 0.92)
	curtain.material_override = falls_material
	falls.add_child(curtain)
	var mist: CPUParticles3D = CPUParticles3D.new()
	mist.name = "FallsMist"
	mist.amount = 28
	mist.lifetime = 1.25
	mist.emitting = true
	mist.direction = Vector3(0.0, 1.0, 0.0)
	mist.spread = 180.0
	mist.initial_velocity_min = 0.18
	mist.initial_velocity_max = 0.88
	mist.gravity = Vector3(0.0, -1.5, 0.0)
	mist.scale_amount_min = 0.035
	mist.scale_amount_max = 0.085
	mist.color = Color(0.72, 0.87, 0.91, 0.52)
	var mist_mesh: SphereMesh = SphereMesh.new()
	mist_mesh.radius = 0.09
	mist_mesh.height = 0.12
	mist_mesh.radial_segments = 5
	mist_mesh.rings = 3
	var mist_surface: StandardMaterial3D = StandardMaterial3D.new()
	mist_surface.albedo_color = Color(0.76, 0.89, 0.93, 0.52)
	mist_surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.mesh = mist_mesh
	mist.material_override = mist_surface
	mist.position = Vector3(center_x, downstream_y + 0.18, 44.5)
	falls.add_child(mist)
	world_root.add_child(falls)

func _create_world_landmarks() -> void:
	var bridge_center_x: float = _river_center(-26.0)
	trail_points = [
		Vector2(0.0, 0.0), Vector2(6.0, -5.0), Vector2(12.0, -12.0),
		Vector2(14.5, -19.0), Vector2(bridge_center_x - 4.4, -26.0),
		Vector2(bridge_center_x + 4.4, -26.0), Vector2(29.0, -34.0),
		Vector2(39.0, -42.0), Vector2(48.0, -49.0)
	]
	_create_trail()
	_create_bridge(-26.0)
	_create_wayfinder_shrine(Vector2(48.0, -49.0))
	_create_riverbank_details()


func _create_trail() -> void:
	if trail_points.size() < 2:
		return
	trail_surface_points = _build_trail_centerline()
	if trail_surface_points.size() < 2:
		return
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_width: float = 1.28
	var miter_limit: float = 2.0
	var sample_count: int = trail_surface_points.size()
	# Build a dense, ground-following ribbon. The river crossing and its two
	# approaches remain straight so the path meets the bridge perpendicular.
	for point_index in range(sample_count):
		var center: Vector2 = trail_surface_points[point_index]
		var side: Vector2
		if point_index == 0:
			var first_direction: Vector2 = (trail_surface_points[1] - center).normalized()
			side = Vector2(-first_direction.y, first_direction.x) * half_width
		elif point_index == sample_count - 1:
			var last_direction: Vector2 = (center - trail_surface_points[point_index - 1]).normalized()
			side = Vector2(-last_direction.y, last_direction.x) * half_width
		else:
			var incoming: Vector2 = (center - trail_surface_points[point_index - 1]).normalized()
			var outgoing: Vector2 = (trail_surface_points[point_index + 1] - center).normalized()
			var incoming_side: Vector2 = Vector2(-incoming.y, incoming.x)
			var outgoing_side: Vector2 = Vector2(-outgoing.y, outgoing.x)
			var miter_sum: Vector2 = incoming_side + outgoing_side
			if miter_sum.length_squared() < 0.0001:
				side = outgoing_side * half_width
			else:
				var miter_direction: Vector2 = miter_sum.normalized()
				var projection: float = maxf(absf(miter_direction.dot(outgoing_side)), 0.001)
				var miter_length: float = minf(half_width / projection, half_width * miter_limit)
				side = miter_direction * miter_length
		var left_x: float = center.x + side.x
		var left_z: float = center.y + side.y
		var right_x: float = center.x - side.x
		var right_z: float = center.y - side.y
		surface.set_color(Color(0.31, 0.27, 0.19))
		surface.add_vertex(Vector3(left_x, _height_at(left_x, left_z) + 0.12, left_z))
		surface.set_color(Color(0.31, 0.27, 0.19))
		surface.add_vertex(Vector3(right_x, _height_at(right_x, right_z) + 0.12, right_z))
	# Connect consecutive cross-sections into one continuous, indexed ribbon.
	for segment_index in range(sample_count - 1):
		var left_top: int = segment_index * 2
		var right_top: int = left_top + 1
		var left_bottom: int = left_top + 2
		var right_bottom: int = left_top + 3
		surface.add_index(left_top)
		surface.add_index(right_top)
		surface.add_index(left_bottom)
		surface.add_index(right_top)
		surface.add_index(right_bottom)
		surface.add_index(left_bottom)
	surface.generate_normals()
	var trail: MeshInstance3D = MeshInstance3D.new()
	trail.name = "MosslightTrail"
	trail.mesh = surface.commit()
	trail.material_override = trail_material
	trail.set_meta("sample_points", trail_surface_points.duplicate())
	world_root.add_child(trail)


func _build_trail_centerline() -> Array[Vector2]:
	var result: Array[Vector2] = []
	const SUBDIVISIONS: int = 8
	for segment_index in range(trail_points.size() - 1):
		var p1: Vector2 = trail_points[segment_index]
		var p2: Vector2 = trail_points[segment_index + 1]
		var p0: Vector2 = trail_points[maxi(0, segment_index - 1)]
		var p3: Vector2 = trail_points[mini(trail_points.size() - 1, segment_index + 2)]
		# Keep the three-part bridge approach/crossing/exit geometry straight.
		# Do not insert extra cross-sections inside these sharp miter joins:
		# the authored corner section already joins the adjacent straight spans.
		var preserve_route_line: bool = segment_index >= 2 and segment_index <= 5
		if preserve_route_line:
			result.append(p1)
		else:
			for subdivision in range(SUBDIVISIONS):
				var t: float = float(subdivision) / float(SUBDIVISIONS)
				result.append(_catmull_rom_2d(p0, p1, p2, p3, t))
	result.append(trail_points[trail_points.size() - 1])
	return result


func _catmull_rom_2d(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2: float = t * t
	var t3: float = t2 * t
	return (p1 * 2.0 + (p2 - p0) * t + (p0 * 2.0 - p1 * 5.0 + p2 * 4.0 - p3) * t2 + (-p0 + p1 * 3.0 - p2 * 3.0 + p3) * t3) * 0.5

func _add_box_collision(body: StaticBody3D, size: Vector3, local_position: Vector3) -> CollisionShape3D:
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	collision.position = local_position
	body.add_child(collision)
	return collision


func _add_cylinder_collision(body: StaticBody3D, radius: float, height: float, local_position: Vector3, local_rotation: Vector3 = Vector3.ZERO) -> CollisionShape3D:
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	collision.shape = shape
	collision.position = local_position
	collision.rotation = local_rotation
	body.add_child(collision)
	return collision


func _create_bridge(z: float) -> void:
	var center_x: float = _river_center(z)
	var deck_width: float = 9.2
	var deck_depth: float = 3.8
	var left_bank_height: float = _height_at(center_x - deck_width * 0.5, z)
	var right_bank_height: float = _height_at(center_x + deck_width * 0.5, z)
	var deck_slope: float = atan2(right_bank_height - left_bank_height, deck_width)
	var bridge: StaticBody3D = StaticBody3D.new()
	bridge.name = "OldTimberBridge"
	bridge.position = Vector3(center_x, (left_bank_height + right_bank_height) * 0.5 - 0.12, z)
	bridge.rotation.z = deck_slope
	bridge.collision_layer = 1
	bridge.collision_mask = 1
	bridge.set_meta("world_id", "old_timber_bridge")
	var deck_mesh: BoxMesh = BoxMesh.new()
	deck_mesh.size = Vector3(deck_width, 0.24, deck_depth)
	var deck: MeshInstance3D = MeshInstance3D.new()
	deck.name = "WeatheredDeck"
	deck.mesh = deck_mesh
	deck.material_override = trunk_material
	bridge.add_child(deck)
	var deck_collision: CollisionShape3D = CollisionShape3D.new()
	var deck_shape: BoxShape3D = BoxShape3D.new()
	deck_shape.size = deck_mesh.size
	deck_collision.shape = deck_shape
	bridge.add_child(deck_collision)
	for side_index in range(2):
		var side_z: float = -1.55 if side_index == 0 else 1.55
		var beam_mesh: BoxMesh = BoxMesh.new()
		beam_mesh.size = Vector3(deck_width - 0.2, 0.22, 0.20)
		var beam: MeshInstance3D = MeshInstance3D.new()
		beam.name = "BridgeRailBeam_%d" % side_index
		beam.mesh = beam_mesh
		beam.material_override = trunk_material
		beam.position = Vector3(0.0, 0.55, side_z)
		bridge.add_child(beam)
		_add_box_collision(bridge, beam_mesh.size, beam.position)
		for post_index in range(4):
			var post_mesh: BoxMesh = BoxMesh.new()
			post_mesh.size = Vector3(0.22, 0.86, 0.22)
			var post: MeshInstance3D = MeshInstance3D.new()
			post.name = "BridgeRailPost_%d_%d" % [side_index, post_index]
			post.mesh = post_mesh
			post.material_override = trunk_material
			post.position = Vector3(-3.75 + float(post_index) * 2.5, 0.48, side_z)
			bridge.add_child(post)
			_add_box_collision(bridge, post_mesh.size, post.position)
		var underside_mesh: BoxMesh = BoxMesh.new()
		underside_mesh.size = Vector3(deck_width - 0.4, 0.28, 0.28)
		var underside: MeshInstance3D = MeshInstance3D.new()
		underside.name = "BridgeStringer_%d" % side_index
		underside.mesh = underside_mesh
		underside.material_override = trunk_material
		underside.position = Vector3(0.0, -0.22, side_z * 0.78)
		bridge.add_child(underside)
	world_root.add_child(bridge)

func _create_wayfinder_shrine(location: Vector2) -> void:
	var shrine: Node3D = Node3D.new()
	shrine.name = "WayfinderShrine"
	shrine.position = Vector3(location.x, _height_at(location.x, location.y), location.y)
	world_root.add_child(shrine)
	var shrine_collision: StaticBody3D = StaticBody3D.new()
	shrine_collision.name = "ShrineCollision"
	shrine_collision.collision_layer = 1
	shrine_collision.collision_mask = 1
	shrine.add_child(shrine_collision)
	var foundation_mesh: BoxMesh = BoxMesh.new()
	foundation_mesh.size = Vector3(5.4, 0.48, 3.8)
	var foundation: MeshInstance3D = MeshInstance3D.new()
	foundation.name = "MossyFoundation"
	foundation.mesh = foundation_mesh
	foundation.material_override = rock_material
	foundation.position.y = 0.24
	shrine.add_child(foundation)
	for pillar_index in range(3):
		var pillar_mesh: CylinderMesh = CylinderMesh.new()
		pillar_mesh.top_radius = 0.34
		pillar_mesh.bottom_radius = 0.48
		pillar_mesh.height = 3.15
		pillar_mesh.radial_segments = 8
		var pillar: MeshInstance3D = MeshInstance3D.new()
		pillar.mesh = pillar_mesh
		pillar.material_override = rock_material
		pillar.position = Vector3(-1.85 + float(pillar_index) * 1.85, 1.82, -0.72)
		shrine.add_child(pillar)
		_add_cylinder_collision(shrine_collision, 0.46, pillar_mesh.height, pillar.position)
	var lintel_mesh: BoxMesh = BoxMesh.new()
	lintel_mesh.size = Vector3(4.8, 0.56, 0.82)
	var lintel: MeshInstance3D = MeshInstance3D.new()
	lintel.name = "BrokenStoneLintel"
	lintel.mesh = lintel_mesh
	lintel.material_override = rock_material
	lintel.position = Vector3(0.0, 3.52, -0.72)
	shrine.add_child(lintel)
	_add_box_collision(shrine_collision, lintel_mesh.size, lintel.position)
	var marker_mesh: SphereMesh = SphereMesh.new()
	marker_mesh.radius = 0.44
	marker_mesh.height = 0.82
	marker_mesh.radial_segments = 8
	marker_mesh.rings = 5
	var marker: MeshInstance3D = MeshInstance3D.new()
	marker.name = "WayfinderStone"
	marker.mesh = marker_mesh
	marker.material_override = canopy_materials[1]
	marker.position = Vector3(0.0, 2.35, 0.18)
	shrine.add_child(marker)
	var lantern_frame: MeshInstance3D = MeshInstance3D.new()
	var frame_mesh: CylinderMesh = CylinderMesh.new()
	frame_mesh.top_radius = 0.12
	frame_mesh.bottom_radius = 0.12
	frame_mesh.height = 0.58
	frame_mesh.radial_segments = 6
	lantern_frame.mesh = frame_mesh
	lantern_frame.material_override = trunk_material
	lantern_frame.position = Vector3(2.25, 2.75, 0.05)
	shrine.add_child(lantern_frame)
	var lantern_glow: MeshInstance3D = MeshInstance3D.new()
	var glow_mesh: SphereMesh = SphereMesh.new()
	glow_mesh.radius = 0.19
	glow_mesh.height = 0.32
	glow_mesh.radial_segments = 7
	glow_mesh.rings = 4
	lantern_glow.mesh = glow_mesh
	lantern_glow.material_override = flame_material
	lantern_glow.position = Vector3(2.25, 2.65, 0.05)
	shrine.add_child(lantern_glow)
	# Keep the lantern emissive rather than adding another point light: the
	# Compatibility renderer has a strict GLES3 fragment-uniform budget.


func _create_riverbank_details() -> void:
	var pebble_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	pebble_rng.seed = WORLD_SEED + 1973
	var pebble_points: Array[Vector2] = []
	for i in range(112):
		for attempt in range(18):
			var z: float = pebble_rng.randf_range(-84.0, 84.0)
			var side: float = -1.0 if i % 2 == 0 else 1.0
			var bank_distance: float = _river_bank_distance_at(z, side)
			var x: float = _river_center(z) + side * (bank_distance + pebble_rng.randf_range(0.18, 1.8))
			var point: Vector2 = Vector2(x, z)
			if _distance_to_trail(point) < 2.8 or terrain_sampler.slope_at(x, z) > 0.68:
				continue
			var overlaps_pebble: bool = false
			for existing in pebble_points:
				if point.distance_to(existing) < 0.62:
					overlaps_pebble = true
					break
			if overlaps_pebble:
				continue
			pebble_points.append(point)
			break
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	var pebble: SphereMesh = SphereMesh.new()
	pebble.radius = 0.32
	pebble.height = 0.28
	pebble.radial_segments = 6
	pebble.rings = 3
	multi.mesh = pebble
	multi.instance_count = pebble_points.size()
	for i in range(pebble_points.size()):
		var point: Vector2 = pebble_points[i]
		var scale_value: float = pebble_rng.randf_range(0.45, 1.45)
		var rotation: float = pebble_rng.randf_range(0.0, TAU)
		var basis: Basis = _terrain_aligned_basis(point.x, point.y, rotation, Vector3(scale_value * 1.4, scale_value * 0.55, scale_value))
		multi.set_instance_transform(i, Transform3D(basis, Vector3(point.x, _height_at(point.x, point.y) + 0.10, point.y)))
		var tint: float = pebble_rng.randf_range(0.78, 1.08)
		multi.set_instance_color(i, Color(0.38 * tint, 0.42 * tint, 0.41 * tint))
	var stones: MultiMeshInstance3D = MultiMeshInstance3D.new()
	stones.name = "RiverbankPebbles"
	stones.multimesh = multi
	stones.set_meta("placement_points", pebble_points)
	stones.material_override = shore_material
	world_root.add_child(stones)

func _scatter_ferns() -> void:
	var fern_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	fern_rng.seed = WORLD_SEED + 887
	var centers: Array[Vector2] = FOREST_CLUSTER_CENTERS
	var fern_points: Array[Vector2] = []
	for i in range(320):
		for attempt in range(24):
			var center: Vector2 = centers[fern_rng.randi_range(0, centers.size() - 1)]
			var angle: float = fern_rng.randf_range(0.0, TAU)
			var radius: float = fern_rng.randf_range(3.0, 18.0)
			var candidate: Vector2 = center + Vector2(cos(angle), sin(angle)) * radius
			if not _is_forest_detail_point_valid(candidate, 4.0, 0.48):
				continue
			if terrain_sampler.moisture_at(candidate.x, candidate.y) < 0.30:
				continue
			fern_points.append(candidate)
			break
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	var frond: CylinderMesh = CylinderMesh.new()
	frond.top_radius = 0.012
	frond.bottom_radius = 0.055
	frond.height = 0.82
	frond.radial_segments = 5
	multi.mesh = frond
	multi.instance_count = fern_points.size()
	for i in range(fern_points.size()):
		var point: Vector2 = fern_points[i]
		var facing: float = fern_rng.randf_range(0.0, TAU)
		var lean: float = fern_rng.randf_range(0.20, 0.62)
		var scale_value: float = fern_rng.randf_range(0.65, 1.35)
		var basis: Basis = _terrain_aligned_basis(point.x, point.y, facing) * Basis(Vector3.RIGHT, lean)
		basis = basis.scaled(Vector3(scale_value, scale_value, scale_value))
		multi.set_instance_transform(i, Transform3D(basis, Vector3(point.x, _height_at(point.x, point.y) + 0.30, point.y)))
		var tint: float = fern_rng.randf_range(0.78, 1.12)
		multi.set_instance_color(i, Color(0.24 * tint, 0.43 * tint, 0.23 * tint))
	understory_instances = MultiMeshInstance3D.new()
	understory_instances.name = "ForestUnderstory"
	understory_instances.multimesh = multi
	understory_instances.set_meta("placement_points", fern_points)
	understory_instances.material_override = fern_material
	world_root.add_child(understory_instances)



func _scatter_forest_floor_details() -> void:
	var detail_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	detail_rng.seed = WORLD_SEED + 1301
	var centers: Array[Vector2] = [
		Vector2(-45.0, -45.0), Vector2(-55.0, 8.0), Vector2(-47.0, 53.0),
		Vector2(55.0, -58.0), Vector2(58.0, 12.0), Vector2(53.0, 56.0)
	]
	var moss_points: Array[Vector2] = []
	for i in range(150):
		for attempt in range(24):
			var center: Vector2 = centers[detail_rng.randi_range(0, centers.size() - 1)]
			var angle: float = detail_rng.randf_range(0.0, TAU)
			var radius: float = detail_rng.randf_range(4.0, 17.0)
			var candidate: Vector2 = center + Vector2(cos(angle), sin(angle)) * radius
			if not _is_forest_detail_point_valid(candidate, 4.0, 0.38):
				continue
			if terrain_sampler.moisture_at(candidate.x, candidate.y) < 0.36:
				continue
			moss_points.append(candidate)
			break
	var moss_multi: MultiMesh = MultiMesh.new()
	moss_multi.transform_format = MultiMesh.TRANSFORM_3D
	moss_multi.use_colors = true
	var moss_mesh: SphereMesh = SphereMesh.new()
	moss_mesh.radius = 0.85
	moss_mesh.height = 0.20
	moss_mesh.radial_segments = 7
	moss_mesh.rings = 3
	moss_multi.mesh = moss_mesh
	moss_multi.instance_count = moss_points.size()
	for i in range(moss_points.size()):
		var point: Vector2 = moss_points[i]
		var scale_x: float = detail_rng.randf_range(0.7, 1.8)
		var scale_z: float = detail_rng.randf_range(0.7, 1.6)
		var moss_basis: Basis = _terrain_aligned_basis(point.x, point.y, detail_rng.randf_range(0.0, TAU), Vector3(scale_x, 0.16, scale_z))
		var transform: Transform3D = Transform3D(moss_basis, Vector3(point.x, _height_at(point.x, point.y) + 0.025, point.y))
		moss_multi.set_instance_transform(i, transform)
		var tint: float = detail_rng.randf_range(0.72, 1.12)
		moss_multi.set_instance_color(i, Color(0.18 * tint, 0.29 * tint, 0.16 * tint))
	forest_floor_instances = MultiMeshInstance3D.new()
	forest_floor_instances.name = "ForestMossPatches"
	forest_floor_instances.multimesh = moss_multi
	forest_floor_instances.set_meta("placement_points", moss_points)
	forest_floor_instances.material_override = moss_patch_material
	world_root.add_child(forest_floor_instances)

	var log_points: Array[Vector2] = []
	for i in range(16):
		for attempt in range(30):
			var center: Vector2 = centers[detail_rng.randi_range(0, centers.size() - 1)]
			var angle: float = detail_rng.randf_range(0.0, TAU)
			var candidate: Vector2 = center + Vector2(cos(angle), sin(angle)) * detail_rng.randf_range(5.0, 15.0)
			if not _is_forest_detail_point_valid(candidate, 4.0, 0.44):
				continue
			var overlaps_log: bool = false
			for existing in log_points:
				if candidate.distance_to(existing) < 3.0:
					overlaps_log = true
					break
			if overlaps_log:
				continue
			log_points.append(candidate)
			break
	var log_multi: MultiMesh = MultiMesh.new()
	log_multi.transform_format = MultiMesh.TRANSFORM_3D
	log_multi.use_colors = true
	var log_mesh: CylinderMesh = CylinderMesh.new()
	log_mesh.top_radius = 0.13
	log_mesh.bottom_radius = 0.18
	log_mesh.height = 2.8
	log_mesh.radial_segments = 6
	log_multi.mesh = log_mesh
	log_multi.instance_count = log_points.size()
	for i in range(log_points.size()):
		var point: Vector2 = log_points[i]
		var rotation: float = detail_rng.randf_range(0.0, TAU)
		var basis: Basis = _terrain_aligned_basis(point.x, point.y, rotation) * Basis(Vector3.RIGHT, PI * 0.5)
		basis = basis.scaled(Vector3(1.0, detail_rng.randf_range(0.8, 1.4), 1.0))
		log_multi.set_instance_transform(i, Transform3D(basis, Vector3(point.x, _height_at(point.x, point.y) + 0.22, point.y)))
		var tint: float = detail_rng.randf_range(0.78, 1.08)
		log_multi.set_instance_color(i, Color(0.42 * tint, 0.29 * tint, 0.18 * tint))
	var logs: MultiMeshInstance3D = MultiMeshInstance3D.new()
	logs.name = "FallenForestLogs"
	logs.multimesh = log_multi
	logs.set_meta("placement_points", log_points)
	logs.material_override = trunk_material
	trunk_material.vertex_color_use_as_albedo = true
	fallen_log_instances = logs
	world_root.add_child(logs)

func _scatter_river_reeds() -> void:
	var reed_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	reed_rng.seed = WORLD_SEED + 1559
	var reed_points: Array[Vector2] = []
	for i in range(108):
		for attempt in range(18):
			var z: float = reed_rng.randf_range(-82.0, 82.0)
			var side: float = -1.0 if i % 2 == 0 else 1.0
			var bank_distance: float = _river_bank_distance_at(z, side)
			var x: float = _river_center(z) + side * (bank_distance + reed_rng.randf_range(0.12, 1.35))
			var point: Vector2 = Vector2(x, z)
			if _distance_to_trail(point) < 3.2 or terrain_sampler.slope_at(x, z) > 0.62:
				continue
			var overlaps_reed: bool = false
			for existing in reed_points:
				if point.distance_to(existing) < 0.82:
					overlaps_reed = true
					break
			if overlaps_reed:
				continue
			reed_points.append(point)
			break
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	var reed_mesh: CylinderMesh = CylinderMesh.new()
	reed_mesh.top_radius = 0.008
	reed_mesh.bottom_radius = 0.035
	reed_mesh.height = 0.92
	reed_mesh.radial_segments = 5
	multi.mesh = reed_mesh
	multi.instance_count = reed_points.size()
	for i in range(reed_points.size()):
		var point: Vector2 = reed_points[i]
		var angle: float = reed_rng.randf_range(0.0, TAU)
		var lean: float = reed_rng.randf_range(-0.28, 0.28)
		var basis: Basis = _terrain_aligned_basis(point.x, point.y, angle) * Basis(Vector3.RIGHT, lean)
		var scale_value: float = reed_rng.randf_range(0.65, 1.3)
		basis = basis.scaled(Vector3(scale_value, scale_value, scale_value))
		multi.set_instance_transform(i, Transform3D(basis, Vector3(point.x, _height_at(point.x, point.y) + 0.40, point.y)))
		var tint: float = reed_rng.randf_range(0.78, 1.15)
		multi.set_instance_color(i, Color(0.31 * tint, 0.48 * tint, 0.24 * tint))
	river_reed_instances = MultiMeshInstance3D.new()
	river_reed_instances.name = "RiverbankReeds"
	river_reed_instances.multimesh = multi
	river_reed_instances.set_meta("placement_points", reed_points)
	river_reed_instances.material_override = reed_material
	world_root.add_child(river_reed_instances)

func _create_whispering_stone_circle(location: Vector2) -> void:
	var circle: Node3D = Node3D.new()
	circle.name = "WhisperingStoneCircle"
	circle.position = Vector3(location.x, _height_at(location.x, location.y), location.y)
	world_root.add_child(circle)
	var circle_collision: StaticBody3D = StaticBody3D.new()
	circle_collision.name = "StoneCircleCollision"
	circle_collision.collision_layer = 1
	circle_collision.collision_mask = 1
	circle.add_child(circle_collision)
	for i in range(7):
		var angle: float = TAU * float(i) / 7.0
		var radius: float = 3.25 + sin(float(i) * 2.1) * 0.22
		var height: float = 2.2 + float((i * 3) % 4) * 0.38
		var monolith_mesh: CylinderMesh = CylinderMesh.new()
		monolith_mesh.top_radius = 0.18
		monolith_mesh.bottom_radius = 0.42
		monolith_mesh.height = height
		monolith_mesh.radial_segments = 7
		var monolith: MeshInstance3D = MeshInstance3D.new()
		monolith.name = "StandingStone_%02d" % i
		monolith.mesh = monolith_mesh
		monolith.material_override = rock_material
		monolith.position = Vector3(cos(angle) * radius, height * 0.5, sin(angle) * radius)
		monolith.rotation_degrees = Vector3(sin(angle) * 5.0, rad_to_deg(angle), cos(angle) * -4.0)
		circle.add_child(monolith)
		_add_cylinder_collision(circle_collision, 0.40, height, monolith.position, monolith.rotation)
	var altar_mesh: CylinderMesh = CylinderMesh.new()
	altar_mesh.top_radius = 0.68
	altar_mesh.bottom_radius = 0.82
	altar_mesh.height = 0.42
	altar_mesh.radial_segments = 9
	var altar: MeshInstance3D = MeshInstance3D.new()
	altar.name = "MossAltar"
	altar.mesh = altar_mesh
	altar.material_override = stone_ring_material
	altar.position.y = 0.24
	circle.add_child(altar)
	_add_cylinder_collision(circle_collision, 0.78, altar_mesh.height, altar.position)
	var rune_mesh: SphereMesh = SphereMesh.new()
	rune_mesh.radius = 0.22
	rune_mesh.height = 0.34
	rune_mesh.radial_segments = 7
	rune_mesh.rings = 4
	var rune: MeshInstance3D = MeshInstance3D.new()
	rune.name = "LivingRune"
	rune.mesh = rune_mesh
	rune.material_override = rune_material
	rune.position.y = 0.62
	circle.add_child(rune)
	# The rune's restrained emissive material supplies its glow without a
	# second scene-wide point light on low-limit GLES3 devices.

func _scatter_resources() -> void:
	# Each forest pocket owns its own stream and target population. A change in
	# one cluster cannot shift another cluster, ridge rocks or river plants.
	forest_tree_points.clear()
	forest_tree_cluster_indices.clear()
	forest_cluster_tree_counts.clear()
	forest_cluster_conifer_counts.clear()
	for cluster_index in range(FOREST_CLUSTER_CENTERS.size()):
		forest_cluster_tree_counts.append(0)
		forest_cluster_conifer_counts.append(0)
	var rock_placement_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rock_placement_rng.seed = WORLD_SEED + 2017
	var plant_placement_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	plant_placement_rng.seed = WORLD_SEED + 3011
	var id_counter: int = 0
	for cluster_index in range(FOREST_CLUSTER_CENTERS.size()):
		var cluster_rng: RandomNumberGenerator = RandomNumberGenerator.new()
		cluster_rng.seed = WORLD_SEED + 1009 + cluster_index * 101
		for tree_index in range(FOREST_CLUSTER_TREE_COUNTS[cluster_index]):
			var point: Vector2 = _random_forest_point(cluster_rng, cluster_index)
			id_counter += 1
			_create_tree(point.x, point.y, "tree_%03d" % id_counter, cluster_index)
	for i in range(34):
		var point: Vector2 = _random_ridge_point(rock_placement_rng)
		id_counter += 1
		_create_rock(point.x, point.y, "rock_%03d" % id_counter)
	for i in range(54):
		var point: Vector2 = _random_plant_point(plant_placement_rng)
		id_counter += 1
		var plant_type: String = "berries" if i % 3 == 0 else "fiber"
		_create_plant(point.x, point.y, "plant_%03d" % id_counter, plant_type)

func _is_forest_detail_point_valid(point: Vector2, trail_clearance: float = 4.0, max_slope: float = 0.48) -> bool:
	if point.length() < 13.5 or point.length() > 84.0:
		return false
	if _distance_to_trail(point) < trail_clearance:
		return false
	if absf(point.x - _river_center(point.y)) < 9.0:
		return false
	if point.distance_to(Vector2(48.0, -49.0)) < 12.0 or point.distance_to(Vector2(-43.0, 34.0)) < 10.0:
		return false
	if terrain_sampler.slope_at(point.x, point.y) > max_slope:
		return false
	return true


func _forest_influence(point: Vector2) -> float:
	var nearest_cluster_distance: float = INF
	for center in FOREST_CLUSTER_CENTERS:
		nearest_cluster_distance = minf(nearest_cluster_distance, point.distance_to(center))
	return 1.0 - _smooth_range(11.0, 24.0, nearest_cluster_distance)


func _is_meadow_detail_point_valid(point: Vector2) -> bool:
	if point.length() < 14.0 or point.length() > 78.0:
		return false
	if _distance_to_trail(point) < 3.4:
		return false
	if absf(point.x - _river_center(point.y)) < 10.0:
		return false
	if terrain_sampler.slope_at(point.x, point.y) > 0.42:
		return false
	if _forest_influence(point) > 0.40:
		return false
	return true


func _scatter_forest_shrubs() -> void:
	forest_shrub_points.clear()
	forest_shrub_cluster_counts.clear()
	var shrub_root: Node3D = Node3D.new()
	shrub_root.name = "ForestShrubs"
	world_root.add_child(shrub_root)
	for cluster_index in range(FOREST_CLUSTER_CENTERS.size()):
		forest_shrub_cluster_counts.append(0)
		var shrub_rng: RandomNumberGenerator = RandomNumberGenerator.new()
		shrub_rng.seed = WORLD_SEED + 4201 + cluster_index * 101
		var cluster_center: Vector2 = FOREST_CLUSTER_CENTERS[cluster_index]
		for shrub_index in range(FOREST_CLUSTER_SHRUB_COUNTS[cluster_index]):
			var placed_shrub: bool = false
			for attempt in range(120):
				var angle: float = shrub_rng.randf_range(0.0, TAU)
				var radius: float = shrub_rng.randf_range(8.0, FOREST_CLUSTER_RADII[cluster_index])
				var candidate: Vector2 = cluster_center + Vector2(cos(angle), sin(angle)) * radius
				if _forest_influence(candidate) < 0.55 or not _is_forest_detail_point_valid(candidate, 3.8, 0.48):
					continue
				var overlaps_tree: bool = false
				for tree_point in forest_tree_points:
					if candidate.distance_to(tree_point) < 3.6:
						overlaps_tree = true
						break
				if overlaps_tree:
					continue
				var overlaps_rock: bool = false
				for rock_point in ridge_rock_points:
					if candidate.distance_to(rock_point) < 2.8:
						overlaps_rock = true
						break
				if overlaps_rock:
					continue
				var overlaps_shrub: bool = false
				for existing_shrub in forest_shrub_points:
					if candidate.distance_to(existing_shrub) < 3.0:
						overlaps_shrub = true
						break
				if overlaps_shrub:
					continue
				forest_shrub_points.append(candidate)
				forest_shrub_cluster_counts[cluster_index] += 1
				var shrub: Node3D
				if bush_model_scene != null:
					shrub = bush_model_scene.instantiate() as Node3D
					_apply_anime_material_style(shrub)
				else:
					shrub = Node3D.new()
					var fallback_canopy: MeshInstance3D = MeshInstance3D.new()
					var fallback_mesh: SphereMesh = SphereMesh.new()
					fallback_mesh.radius = 0.78
					fallback_mesh.height = 1.25
					fallback_mesh.radial_segments = 8
					fallback_mesh.rings = 4
					fallback_canopy.mesh = fallback_mesh
					fallback_canopy.material_override = leaf_material
					fallback_canopy.position.y = 0.55
					shrub.add_child(fallback_canopy)
				shrub.name = "ForestShrub_%02d" % forest_shrub_points.size()
				shrub.position = Vector3(candidate.x, _height_at(candidate.x, candidate.y), candidate.y)
				shrub.rotation.y = shrub_rng.randf_range(0.0, TAU)
				shrub.scale = Vector3.ONE * shrub_rng.randf_range(0.58, 0.82)
				shrub.set_meta("forest_cluster_index", cluster_index)
				shrub_root.add_child(shrub)
				placed_shrub = true
				break
			if not placed_shrub:
				print("FOREST_SHRUB_SLOT_SKIPPED cluster=%d slot=%d" % [cluster_index, shrub_index])
	shrub_root.set_meta("placement_points", forest_shrub_points.duplicate())
	shrub_root.set_meta("cluster_counts", forest_shrub_cluster_counts.duplicate())
	print("FOREST_SHRUBS_PLACED count=%d clusters=%s" % [forest_shrub_points.size(), str(forest_shrub_cluster_counts)])


func _build_meadow_candidate_pool() -> void:
	meadow_candidate_points.clear()
	var pool_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	pool_rng.seed = WORLD_SEED + 701
	for attempt in range(4800):
		var angle: float = pool_rng.randf_range(0.0, TAU)
		var radius: float = sqrt(pool_rng.randf()) * 78.0
		var candidate: Vector2 = Vector2(cos(angle), sin(angle)) * radius
		if not _is_meadow_detail_point_valid(candidate):
			continue
		var overlaps_pool_point: bool = false
		for existing in meadow_candidate_points:
			if candidate.distance_to(existing) < 1.8:
				overlaps_pool_point = true
				break
		if overlaps_pool_point:
			continue
		meadow_candidate_points.append(candidate)
		if meadow_candidate_points.size() >= 720:
			break
	print("MEADOW_CANDIDATE_POOL size=%d attempts=4800" % meadow_candidate_points.size())


func _random_meadow_point(source_rng: RandomNumberGenerator) -> Vector2:
	if meadow_candidate_points.is_empty():
		return Vector2(-24.0, 20.0)
	return meadow_candidate_points[source_rng.randi_range(0, meadow_candidate_points.size() - 1)]


func _terrain_aligned_basis(x: float, z: float, yaw: float, scale: Vector3 = Vector3.ONE) -> Basis:
	var surface_normal: Vector3 = terrain_sampler.surface_normal(x, z)
	var alignment_axis: Vector3 = Vector3.UP.cross(surface_normal)
	var alignment: Basis = Basis.IDENTITY
	if alignment_axis.length_squared() > 0.000001:
		var alignment_angle: float = acos(clampf(Vector3.UP.dot(surface_normal), -1.0, 1.0))
		alignment = Basis(alignment_axis.normalized(), alignment_angle)
	return (alignment * Basis(Vector3.UP, yaw)).scaled(scale)


func _distance_to_trail(point: Vector2) -> float:
	var path_points: Array[Vector2] = trail_surface_points if trail_surface_points.size() > 1 else trail_points
	if path_points.size() < 2:
		return INF
	var nearest: float = INF
	for i in range(path_points.size() - 1):
		var start: Vector2 = path_points[i]
		var segment: Vector2 = path_points[i + 1] - start
		var t: float = clampf((point - start).dot(segment) / maxf(0.001, segment.length_squared()), 0.0, 1.0)
		nearest = minf(nearest, point.distance_to(start + segment * t))
	return nearest


func _random_world_point(min_distance: float, max_distance: float, source_rng: RandomNumberGenerator = null) -> Vector2:
	var point_rng: RandomNumberGenerator = rng if source_rng == null else source_rng
	for attempt in range(90):
		var x: float = point_rng.randf_range(-max_distance, max_distance)
		var z: float = point_rng.randf_range(-max_distance, max_distance)
		var point: Vector2 = Vector2(x, z)
		if point.length() < maxf(min_distance, 13.5) or point.length() > max_distance:
			continue
		if absf(x - _river_center(z)) < 9.0:
			continue
		if _distance_to_trail(point) < 3.6:
			continue
		if terrain_sampler.slope_at(x, z) > 0.56:
			continue
		return point
	return Vector2(-62.0, 62.0)


func _random_forest_point(source_rng: RandomNumberGenerator, cluster_index: int) -> Vector2:
	var point_rng: RandomNumberGenerator = source_rng
	var center: Vector2 = FOREST_CLUSTER_CENTERS[cluster_index]
	var cluster_radius: float = FOREST_CLUSTER_RADII[cluster_index]
	for attempt in range(140):
		var angle: float = point_rng.randf_range(0.0, TAU)
		var radius: float = sqrt(point_rng.randf()) * cluster_radius
		var point: Vector2 = center + Vector2(cos(angle), sin(angle)) * radius
		if not _is_forest_detail_point_valid(point, 4.0, 0.56):
			continue
		var overlaps_tree: bool = false
		for existing in forest_tree_points:
			if point.distance_to(existing) < 4.8:
				overlaps_tree = true
				break
		if overlaps_tree:
			continue
		forest_tree_points.append(point)
		forest_tree_cluster_indices.append(cluster_index)
		forest_cluster_tree_counts[cluster_index] += 1
		return point
	# Deterministic fallback candidates remain inside the owning forest pocket.
	for ring_radius in [8.0, 12.0, 15.0, 17.0]:
		for direction_index in range(16):
			var angle: float = TAU * float(direction_index) / 16.0
			var fallback: Vector2 = center + Vector2(cos(angle), sin(angle)) * minf(ring_radius, cluster_radius)
			if not _is_forest_detail_point_valid(fallback, 4.0, 0.56):
				continue
			var overlaps_fallback: bool = false
			for existing in forest_tree_points:
				if fallback.distance_to(existing) < 4.8:
					overlaps_fallback = true
					break
			if overlaps_fallback:
				continue
			forest_tree_points.append(fallback)
			forest_tree_cluster_indices.append(cluster_index)
			forest_cluster_tree_counts[cluster_index] += 1
			return fallback
	var safe_fallback: Vector2 = center + Vector2(cluster_radius * 0.72, 0.0)
	forest_tree_points.append(safe_fallback)
	forest_tree_cluster_indices.append(cluster_index)
	forest_cluster_tree_counts[cluster_index] += 1
	return safe_fallback


func _random_ridge_point(source_rng: RandomNumberGenerator = null) -> Vector2:
	var point_rng: RandomNumberGenerator = rng if source_rng == null else source_rng
	var centers: Array[Vector2] = [Vector2(-63.0, -61.0), Vector2(63.0, -58.0), Vector2(-62.0, 60.0), Vector2(62.0, 61.0)]
	for attempt in range(60):
		var center: Vector2 = centers[point_rng.randi_range(0, centers.size() - 1)]
		var angle: float = point_rng.randf_range(0.0, TAU)
		var radius: float = sqrt(point_rng.randf()) * 13.0
		var point: Vector2 = center + Vector2(cos(angle), sin(angle)) * radius
		if point.length() > 84.0 or _distance_to_trail(point) < 4.0:
			continue
		if terrain_sampler.slope_at(point.x, point.y) > 0.58:
			continue
		var overlaps_rock: bool = false
		for existing in ridge_rock_points:
			if point.distance_to(existing) < 4.2:
				overlaps_rock = true
				break
		if overlaps_rock:
			continue
		ridge_rock_points.append(point)
		return point
	for attempt in range(90):
		var fallback: Vector2 = _random_world_point(30.0, 78.0, point_rng)
		if terrain_sampler.slope_at(fallback.x, fallback.y) > 0.58:
			continue
		var overlaps_fallback: bool = false
		for existing in ridge_rock_points:
			if fallback.distance_to(existing) < 4.2:
				overlaps_fallback = true
				break
		if not overlaps_fallback:
			ridge_rock_points.append(fallback)
			return fallback
	var safe_fallback: Vector2 = Vector2(-63.0, -61.0)
	ridge_rock_points.append(safe_fallback)
	return safe_fallback


func _random_plant_point(source_rng: RandomNumberGenerator = null) -> Vector2:
	var point_rng: RandomNumberGenerator = rng if source_rng == null else source_rng
	for attempt in range(120):
		var z: float = point_rng.randf_range(-76.0, 76.0)
		var side: float = -1.0 if point_rng.randf() < 0.5 else 1.0
		var bank_distance: float = _river_bank_distance_at(z, side)
		var x: float = _river_center(z) + side * (bank_distance + point_rng.randf_range(0.7, 2.8))
		var point: Vector2 = Vector2(x, z)
		if _distance_to_trail(point) < 3.2 or terrain_sampler.slope_at(x, z) > 0.52:
			continue
		var overlaps_plant: bool = false
		for existing in river_plant_points:
			if point.distance_to(existing) < 2.1:
				overlaps_plant = true
				break
		if overlaps_plant:
			continue
		river_plant_points.append(point)
		return point
	for z_value in [-70.0, -50.0, -30.0, -10.0, 10.0, 30.0, 50.0, 70.0]:
		for side_value in [-1.0, 1.0]:
			var bank_distance: float = _river_bank_distance_at(z_value, side_value)
			var fallback: Vector2 = Vector2(_river_center(z_value) + side_value * (bank_distance + 1.6), z_value)
			if _distance_to_trail(fallback) < 3.2 or terrain_sampler.slope_at(fallback.x, fallback.y) > 0.52:
				continue
			var overlaps_fallback: bool = false
			for existing in river_plant_points:
				if fallback.distance_to(existing) < 2.1:
					overlaps_fallback = true
					break
			if not overlaps_fallback:
				river_plant_points.append(fallback)
				return fallback
	return Vector2(_river_center(0.0) + 6.0, 0.0)

func _create_tree(x: float, z: float, world_id: String, cluster_index: int = -1) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = world_id
	body.position = Vector3(x, _height_at(x, z), z)
	body.set_meta("world_id", world_id)
	body.set_meta("resource_type", "wood")
	body.set_meta("resource_amount", 3)
	body.set_meta("forest_cluster_index", cluster_index)
	body.add_to_group("harvestable")
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = 0.48
	shape.height = 3.7
	collision.shape = shape
	collision.position.y = 1.8
	body.add_child(collision)
	# Each tree owns a deterministic visual stream so canopy variation cannot reshuffle world placement.
	var tree_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	tree_rng.seed = WORLD_SEED + int(world_id.substr(5)) * 7919
	body.rotation.y = tree_rng.randf_range(0.0, TAU)
	var use_conifer: bool = false
	if cluster_index >= 0 and cluster_index < FOREST_CLUSTER_CONIFER_CHANCES.size():
		# Stochastic allocation with a remaining-quota correction guarantees the
		# intended dominant mix without tying species to tree IDs or positions.
		var target_conifers: int = roundi(float(FOREST_CLUSTER_TREE_COUNTS[cluster_index]) * FOREST_CLUSTER_CONIFER_CHANCES[cluster_index])
		var placed_in_cluster: int = forest_cluster_tree_counts[cluster_index]
		var trees_remaining: int = maxi(1, FOREST_CLUSTER_TREE_COUNTS[cluster_index] - (placed_in_cluster - 1))
		var conifers_needed: int = maxi(0, target_conifers - forest_cluster_conifer_counts[cluster_index])
		var selection_chance: float = clampf(float(conifers_needed) / float(trees_remaining), 0.0, 1.0)
		use_conifer = tree_rng.randf() < selection_chance
		if use_conifer:
			forest_cluster_conifer_counts[cluster_index] += 1
	else:
		use_conifer = tree_rng.randf() < (0.58 if x > 0.0 else 0.16)
	body.set_meta("tree_species", "conifer" if use_conifer else "broadleaf")
	var model_list: Array[PackedScene] = conifer_tree_models if use_conifer else broadleaf_tree_models
	if not model_list.is_empty():
		var model_scene: PackedScene = model_list[tree_rng.randi_range(0, model_list.size() - 1)]
		var tree_model: Node3D = model_scene.instantiate() as Node3D
		tree_model.name = "QuaterniusTreeModel"
		tree_model.scale = Vector3.ONE * tree_rng.randf_range(1.24, 1.48)
		_apply_anime_material_style(tree_model)
		body.add_child(tree_model)
		tree_crowns.append(tree_model)
	else:
		# Offline fallback: retain the authored procedural silhouette if the optional pack is unavailable.
		var trunk: MeshInstance3D = MeshInstance3D.new()
		var trunk_mesh: CylinderMesh = CylinderMesh.new()
		trunk_mesh.top_radius = 0.19
		trunk_mesh.bottom_radius = 0.34
		trunk_mesh.height = 3.0
		trunk.mesh = trunk_mesh
		trunk.material_override = trunk_material
		trunk.position.y = 1.5
		body.add_child(trunk)
		var canopy_scale: float = tree_rng.randf_range(0.86, 1.20)
		if use_conifer:
			for tier in range(3):
				var crown: MeshInstance3D = MeshInstance3D.new()
				crown.name = "PineTier_%02d" % tier
				var cone: CylinderMesh = CylinderMesh.new()
				cone.top_radius = 0.025
				cone.bottom_radius = 1.18 - float(tier) * 0.19
				cone.height = 2.45 - float(tier) * 0.22
				cone.radial_segments = 8
				crown.mesh = cone
				crown.material_override = canopy_materials[tier % canopy_materials.size()]
				crown.position.y = 2.55 + float(tier) * 0.72
				crown.scale = Vector3(canopy_scale, canopy_scale, canopy_scale)
				body.add_child(crown)
				tree_crowns.append(crown)
		else:
			for canopy_index in range(5):
				var crown: MeshInstance3D = MeshInstance3D.new()
				crown.name = "CanopyCluster_%02d" % canopy_index
				var crown_mesh: SphereMesh = SphereMesh.new()
				crown_mesh.radius = tree_rng.randf_range(0.82, 1.12)
				crown_mesh.height = tree_rng.randf_range(1.55, 2.15)
				crown_mesh.radial_segments = 8
				crown_mesh.rings = 5
				crown.mesh = crown_mesh
				crown.material_override = canopy_materials[tree_rng.randi_range(0, canopy_materials.size() - 1)]
				var angle: float = TAU * float(canopy_index) / 5.0
				crown.position = Vector3(cos(angle) * 0.62, 3.30 + tree_rng.randf_range(-0.12, 0.42), sin(angle) * 0.62)
				crown.scale = Vector3(canopy_scale * 0.9, canopy_scale, canopy_scale * 0.9)
				body.add_child(crown)
				tree_crowns.append(crown)
			var crown_top: MeshInstance3D = MeshInstance3D.new()
			crown_top.name = "CanopyHeart"
			var top_mesh: SphereMesh = SphereMesh.new()
			top_mesh.radius = 0.96 * canopy_scale
			top_mesh.height = 1.9 * canopy_scale
			top_mesh.radial_segments = 8
			top_mesh.rings = 5
			crown_top.mesh = top_mesh
			crown_top.material_override = canopy_materials[1]
			crown_top.position = Vector3(0.0, 4.18 * canopy_scale, 0.0)
			body.add_child(crown_top)
			tree_crowns.append(crown_top)
	world_root.add_child(body)
	resource_nodes[world_id] = body

func _create_rock(x: float, z: float, world_id: String) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = world_id
	body.position = Vector3(x, _height_at(x, z), z)
	body.set_meta("world_id", world_id)
	body.set_meta("resource_type", "stone")
	body.set_meta("resource_amount", 2)
	body.add_to_group("harvestable")
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = 0.85
	collision.shape = shape
	collision.position.y = 0.55
	body.add_child(collision)
	var rock_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rock_rng.seed = WORLD_SEED + int(world_id.substr(5)) * 3571
	var rock_normal: Vector3 = terrain_sampler.surface_normal(x, z)
	body.rotation = Vector3(atan2(rock_normal.z, rock_normal.y) * 0.28, rock_rng.randf_range(0.0, TAU), -atan2(rock_normal.x, rock_normal.y) * 0.28)
	if not rock_model_scenes.is_empty():
		for rock_index in range(3):
			var model_scene: PackedScene = rock_model_scenes[rock_rng.randi_range(0, rock_model_scenes.size() - 1)]
			var visual: Node3D = model_scene.instantiate() as Node3D
			visual.name = "QuaterniusOutcrop_%02d" % rock_index
			var side: float = 0.0 if rock_index == 0 else (-1.0 if rock_index == 1 else 1.0)
			visual.position = Vector3(side * rock_rng.randf_range(0.55, 0.82), 0.02, rock_rng.randf_range(-0.42, 0.42))
			var scale_value: float = 1.20 if rock_index == 0 else rock_rng.randf_range(0.72, 0.92)
			visual.scale = Vector3.ONE * scale_value
			visual.rotation_degrees = Vector3(rock_rng.randf_range(-12.0, 12.0), rock_rng.randf_range(0.0, 360.0), rock_rng.randf_range(-9.0, 9.0))
			_apply_anime_material_style(visual)
			body.add_child(visual)
	else:
		for rock_index in range(3):
			var visual: MeshInstance3D = MeshInstance3D.new()
			visual.name = "OutcropStone_%02d" % rock_index
			var rock_mesh: SphereMesh = SphereMesh.new()
			rock_mesh.radius = 0.78 if rock_index == 0 else rock_rng.randf_range(0.34, 0.52)
			rock_mesh.height = 1.15 if rock_index == 0 else rock_rng.randf_range(0.58, 0.86)
			rock_mesh.radial_segments = 7
			rock_mesh.rings = 4
			visual.mesh = rock_mesh
			visual.material_override = rock_material if rock_index != 2 else stone_ring_material
			if rock_index == 0:
				visual.position = Vector3(0.0, 0.58, 0.0)
				visual.scale = Vector3(1.0, 0.72, 1.12)
			else:
				var side: float = -1.0 if rock_index == 1 else 1.0
				visual.position = Vector3(side * rock_rng.randf_range(0.55, 0.82), 0.24, rock_rng.randf_range(-0.42, 0.42))
				visual.scale = Vector3(0.82, 0.68, 0.90)
			visual.rotation_degrees = Vector3(rock_rng.randf_range(-12.0, 12.0), rock_rng.randf_range(0.0, 360.0), rock_rng.randf_range(-9.0, 9.0))
			body.add_child(visual)
	world_root.add_child(body)
	resource_nodes[world_id] = body

func _create_plant(x: float, z: float, world_id: String, resource_type: String) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = world_id
	body.position = Vector3(x, _height_at(x, z), z)
	body.set_meta("world_id", world_id)
	body.set_meta("resource_type", resource_type)
	body.set_meta("resource_amount", 3 if resource_type == "berries" else 2)
	body.add_to_group("harvestable")
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = 0.34
	collision.shape = shape
	collision.position.y = 0.35
	body.add_child(collision)
	var selected_bush: PackedScene = berry_bush_model_scene if resource_type == "berries" else bush_model_scene
	if selected_bush != null:
		var bush_model: Node3D = selected_bush.instantiate() as Node3D
		bush_model.name = "QuaterniusBushModel"
		bush_model.scale = Vector3.ONE * 1.12
		body.add_child(bush_model)
		shape.radius = 0.58
		collision.position.y = 0.52
	else:
		for i in range(3):
			var leaf: MeshInstance3D = MeshInstance3D.new()
			var leaf_mesh: SphereMesh = SphereMesh.new()
			leaf_mesh.radius = 0.24
			leaf_mesh.height = 0.68
			leaf.mesh = leaf_mesh
			leaf.material_override = plant_material
			leaf.position = Vector3(float(i - 1) * 0.18, 0.32 + float(i % 2) * 0.12, 0.0)
			leaf.scale = Vector3(0.55, 1.0, 0.65)
			body.add_child(leaf)
		if resource_type == "berries":
			for i in range(4):
				var berry: MeshInstance3D = MeshInstance3D.new()
				var berry_mesh: SphereMesh = SphereMesh.new()
				berry_mesh.radius = 0.105
				berry_mesh.height = 0.19
				berry.mesh = berry_mesh
				berry.material_override = berry_material
				var berry_angle: float = TAU * float(i) / 4.0
				berry.position = Vector3(cos(berry_angle) * 0.19, 0.48 + float(i % 2) * 0.10, sin(berry_angle) * 0.19)
				body.add_child(berry)
	world_root.add_child(body)
	resource_nodes[world_id] = body

func _scatter_wildlife() -> void:
	var wildlife_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	wildlife_rng.seed = WORLD_SEED + 2017
	for i in range(5):
		var point: Vector2 = _random_world_point(26.0, 72.0, wildlife_rng)
		_create_deer(point.x, point.y, i)

func _create_deer(x: float, z: float, deer_index: int) -> void:
	var deer_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	deer_rng.seed = WORLD_SEED + 5003 + deer_index * 7919
	var deer: Node3D = Node3D.new()
	deer.name = "MosslightDeer_%02d" % deer_index
	deer.position = Vector3(x, _height_at(x, z), z)
	deer.add_to_group("wildlife")
	var body: MeshInstance3D = MeshInstance3D.new()
	var body_mesh: CapsuleMesh = CapsuleMesh.new()
	body_mesh.radius = 0.38
	body_mesh.height = 1.55
	body.mesh = body_mesh
	body.material_override = deer_material
	body.position = Vector3(0.0, 1.05, 0.0)
	body.scale = Vector3(0.90, 0.80, 1.45)
	deer.add_child(body)
	var neck: MeshInstance3D = MeshInstance3D.new()
	var neck_mesh: CylinderMesh = CylinderMesh.new()
	neck_mesh.top_radius = 0.12
	neck_mesh.bottom_radius = 0.22
	neck_mesh.height = 0.78
	neck.mesh = neck_mesh
	neck.material_override = deer_light_material
	neck.position = Vector3(0.0, 1.48, -0.48)
	neck.rotation_degrees.x = -28.0
	deer.add_child(neck)
	var head: MeshInstance3D = MeshInstance3D.new()
	var head_mesh: SphereMesh = SphereMesh.new()
	head_mesh.radius = 0.25
	head_mesh.height = 0.48
	head.mesh = head_mesh
	head.material_override = deer_light_material
	head.position = Vector3(0.0, 1.82, -0.78)
	deer.add_child(head)
	var muzzle: MeshInstance3D = MeshInstance3D.new()
	var muzzle_mesh: SphereMesh = SphereMesh.new()
	muzzle_mesh.radius = 0.13
	muzzle_mesh.height = 0.22
	muzzle.mesh = muzzle_mesh
	muzzle.material_override = deer_dark_material
	muzzle.position = Vector3(0.0, 1.72, -0.98)
	deer.add_child(muzzle)
	var leg_pivots: Array[Node3D] = []
	for leg_x in [-0.22, 0.22]:
		for leg_z in [-0.40, 0.42]:
			var pivot: Node3D = Node3D.new()
			pivot.name = "LegPivot_%d_%d" % [int(leg_x * 10.0), int(leg_z * 10.0)]
			pivot.position = Vector3(leg_x, 0.76, leg_z)
			deer.add_child(pivot)
			var leg: MeshInstance3D = MeshInstance3D.new()
			var leg_mesh: CylinderMesh = CylinderMesh.new()
			leg_mesh.top_radius = 0.065
			leg_mesh.bottom_radius = 0.09
			leg_mesh.height = 0.68
			leg.mesh = leg_mesh
			leg.material_override = deer_dark_material
			leg.position.y = -0.34
			pivot.add_child(leg)
			var hoof: MeshInstance3D = MeshInstance3D.new()
			var hoof_mesh: BoxMesh = BoxMesh.new()
			hoof_mesh.size = Vector3(0.12, 0.10, 0.16)
			hoof.mesh = hoof_mesh
			hoof.material_override = deer_dark_material
			hoof.position = Vector3(0.0, -0.67, -0.025)
			pivot.add_child(hoof)
			leg_pivots.append(pivot)
	var tail: MeshInstance3D = MeshInstance3D.new()
	var tail_mesh: SphereMesh = SphereMesh.new()
	tail_mesh.radius = 0.13
	tail_mesh.height = 0.30
	tail.mesh = tail_mesh
	tail.material_override = deer_light_material
	tail.position = Vector3(0.0, 1.22, 0.66)
	tail.rotation_degrees.x = 28.0
	deer.add_child(tail)
	for eye_side in [-1.0, 1.0]:
		var eye_node: MeshInstance3D = MeshInstance3D.new()
		var eye_mesh: SphereMesh = SphereMesh.new()
		eye_mesh.radius = 0.035
		eye_mesh.height = 0.05
		eye_node.mesh = eye_mesh
		eye_node.material_override = deer_dark_material
		eye_node.position = Vector3(eye_side * 0.20, 1.88, -0.90)
		deer.add_child(eye_node)
	var ear: MeshInstance3D = MeshInstance3D.new()
	var ear_mesh: SphereMesh = SphereMesh.new()
	ear_mesh.radius = 0.10
	ear_mesh.height = 0.28
	ear.mesh = ear_mesh
	ear.material_override = deer_dark_material
	ear.position = Vector3(0.20, 2.02, -0.72)
	ear.scale = Vector3(0.65, 1.0, 0.55)
	deer.add_child(ear)
	world_root.add_child(deer)
	wildlife_agents.append({
		"node": deer,
		"direction": Vector3(deer_rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized(),
		"turn_timer": rng.randf_range(1.5, 4.0),
		"state": "wander",
		"leg_pivots": leg_pivots,
		"body": body,
		"tail": tail,
		"gait_phase": rng.randf_range(0.0, TAU)
	})

func _update_wildlife(delta: float) -> void:
	if not is_instance_valid(player):
		return
	for i in range(wildlife_agents.size()):
		var agent: Dictionary = wildlife_agents[i]
		var deer: Node3D = agent.get("node") as Node3D
		if not is_instance_valid(deer):
			continue
		var direction: Vector3 = agent.get("direction", Vector3.FORWARD) as Vector3
		var to_player: Vector3 = player.global_position - deer.global_position
		var distance_squared: float = Vector2(to_player.x, to_player.z).length_squared()
		var state: String = str(agent.get("state", "wander"))
		if distance_squared < 144.0:
			state = "flee"
		elif distance_squared > 289.0:
			state = "wander"
		var speed: float = 1.25
		var turn_timer: float = float(agent.get("turn_timer", 0.0)) - delta
		if state == "flee":
			direction = Vector3(-to_player.x, 0.0, -to_player.z).normalized()
			speed = 5.8
			turn_timer = 0.35
		elif turn_timer <= 0.0:
			direction = Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized()
			turn_timer = rng.randf_range(1.8, 4.8)
		var next_x: float = deer.position.x + direction.x * speed * delta
		var next_z: float = deer.position.z + direction.z * speed * delta
		if absf(next_x) > 80.0:
			direction.x = -signf(next_x)
		if absf(next_z) > 80.0:
			direction.z = -signf(next_z)
		if absf(next_x - 20.0) < 6.5:
			direction.x = -1.0 if deer.position.x < 20.0 else 1.0
		direction = direction.normalized()
		deer.position.x += direction.x * speed * delta
		deer.position.z += direction.z * speed * delta
		deer.position.y = _height_at(deer.position.x, deer.position.z)
		if direction.length_squared() > 0.01:
			deer.rotation.y = lerp_angle(deer.rotation.y, atan2(-direction.x, -direction.z), delta * 4.0)
		var gait_phase: float = float(agent.get("gait_phase", 0.0)) + delta * (speed * 2.8)
		var gait_amount: float = 0.68 if state == "flee" else 0.34
		var legs: Array = agent.get("leg_pivots", [])
		for leg_index in range(legs.size()):
			var leg_pivot: Node3D = legs[leg_index] as Node3D
			if is_instance_valid(leg_pivot):
				var phase_offset: float = 0.0 if leg_index == 0 or leg_index == 3 else PI
				leg_pivot.rotation.x = sin(gait_phase + phase_offset) * gait_amount
		var body_visual: MeshInstance3D = agent.get("body") as MeshInstance3D
		if is_instance_valid(body_visual):
			body_visual.position.y = 1.05 + absf(sin(gait_phase * 2.0)) * 0.035
		var tail_visual: MeshInstance3D = agent.get("tail") as MeshInstance3D
		if is_instance_valid(tail_visual):
			tail_visual.rotation.z = sin(gait_phase * 0.7) * 0.12
		agent["gait_phase"] = gait_phase
		agent["direction"] = direction
		agent["turn_timer"] = turn_timer
		agent["state"] = state
		wildlife_agents[i] = agent

func _update_world_ambience(delta: float) -> void:
	wind_clock += delta
	_update_anime_atmosphere()
	for i in range(tree_crowns.size()):
		var crown: Node3D = tree_crowns[i]
		if is_instance_valid(crown):
			var phase: float = wind_clock * 0.62 + float(i) * 0.37
			var breeze: float = 0.72 + sin(wind_clock * 0.19 + float(i) * 0.11) * 0.28
			crown.rotation.z = sin(phase) * 0.012 * breeze
			crown.rotation.x = cos(phase * 0.82 + float(i) * 0.29) * 0.009 * breeze
	for i in range(campfire_lights.size()):
		var light: OmniLight3D = campfire_lights[i]
		var flame: MeshInstance3D = campfire_flames[i]
		if is_instance_valid(light):
			light.light_energy = 1.05 + sin(wind_clock * 8.5 + float(i)) * 0.18
		if is_instance_valid(flame):
			flame.scale.y = 1.12 + sin(wind_clock * 9.0 + float(i) * 1.4) * 0.12
			flame.rotation.y = sin(wind_clock * 2.4 + float(i)) * 0.12
	if is_instance_valid(player_visual_root):
		var torso: MeshInstance3D = player_visual_root.get_node_or_null("Torso") as MeshInstance3D
		if is_instance_valid(torso):
			torso.scale.y = 1.0 + sin(wind_clock * 2.1) * 0.012
	if is_instance_valid(torch_light) and torch_light.visible:
		torch_light.light_energy = 1.75 + sin(wind_clock * 7.5) * 0.12
	if is_instance_valid(ability_light) and ability_light.visible:
		ability_light.light_energy = 1.65 + sin(wind_clock * 5.8) * 0.16

func _create_player_visual() -> void:
	# Preserve Luo's horned, digitigrade hero silhouette while giving it a readable
	# anime-adventure face, layered hair and a bright traveler's outfit.
	player_visual_root = Node3D.new()
	player_visual_root.name = "HornedKangarooMan"
	player_visual_root.set_meta("avatar_design", "white_body_black_forehead_horns_brown_hairy_kangaroo_legs")
	player.add_child(player_visual_root)

	var body_white: StandardMaterial3D = _material(Color(0.94, 0.95, 0.97), 0.78)
	var horn_black: StandardMaterial3D = _material(Color(0.018, 0.019, 0.022), 0.34)
	var eye_black: StandardMaterial3D = _material(Color(0.018, 0.025, 0.055), 0.24)
	var eye_white: StandardMaterial3D = _material(Color(0.98, 0.99, 1.0), 0.22)
	var iris_material: StandardMaterial3D = _material(Color(0.12, 0.72, 0.88), 0.22)
	iris_material.emission_enabled = true
	iris_material.emission = Color(0.025, 0.22, 0.34)
	iris_material.emission_energy_multiplier = 0.35
	var hair_material: StandardMaterial3D = _material(Color(0.045, 0.075, 0.15), 0.72)
	var coat_material: StandardMaterial3D = _material(Color(0.10, 0.22, 0.42), 0.76)
	var gold_trim_material: StandardMaterial3D = _material(Color(0.94, 0.67, 0.25), 0.42)
	var leg_brown: StandardMaterial3D = _material(Color(0.30, 0.16, 0.075), 0.96)
	var fur_material: StandardMaterial3D = _material(Color.WHITE, 0.98)
	fur_material.vertex_color_use_as_albedo = true

	var torso: CapsuleMesh = CapsuleMesh.new()
	torso.radius = 0.36
	torso.height = 1.12
	torso.radial_segments = 12
	_add_player_part("Torso", torso, body_white, Vector3(0.0, 1.98, 0.0), Vector3.ZERO, Vector3(1.12, 1.0, 0.92))
	var chest: SphereMesh = SphereMesh.new()
	chest.radius = 0.34
	chest.height = 0.48
	chest.radial_segments = 12
	chest.rings = 6
	_add_player_part("Chest", chest, body_white, Vector3(0.0, 2.18, -0.045), Vector3.ZERO, Vector3(1.18, 0.72, 0.90))
	var neck: CylinderMesh = CylinderMesh.new()
	neck.top_radius = 0.13
	neck.bottom_radius = 0.15
	neck.height = 0.25
	neck.radial_segments = 10
	_add_player_part("Neck", neck, body_white, Vector3(0.0, 2.48, 0.0), Vector3.ZERO, Vector3.ONE)

	var head: SphereMesh = SphereMesh.new()
	head.radius = 0.245
	head.height = 0.49
	head.radial_segments = 14
	head.rings = 8
	_add_player_part("Head", head, body_white, Vector3(0.0, 2.66, 0.0), Vector3.ZERO, Vector3(0.98, 1.04, 0.92))
	var hair_cap: SphereMesh = SphereMesh.new()
	hair_cap.radius = 0.255
	hair_cap.height = 0.30
	hair_cap.radial_segments = 12
	hair_cap.rings = 7
	_add_player_part("AnimeHairCap", hair_cap, hair_material, Vector3(0.0, 2.82, 0.025), Vector3.ZERO, Vector3(1.10, 0.66, 1.02))
	for lock_index in range(3):
		var hair_lock: CylinderMesh = CylinderMesh.new()
		hair_lock.bottom_radius = 0.075
		hair_lock.top_radius = 0.004
		hair_lock.height = 0.27
		hair_lock.radial_segments = 6
		var lock_x: float = (float(lock_index) - 1.0) * 0.13
		var hair_pivot: Node3D = _add_player_limb("AnimeHairPivot_%d" % lock_index, "AnimeHairLock_%d" % lock_index, hair_lock, hair_material, Vector3(lock_x, 2.76, -0.17), Vector3.ZERO, Vector3.ONE)
		hair_pivot.rotation_degrees = Vector3(-30.0, 0.0, float(lock_index - 1) * 16.0)
		player_hair_pivots.append(hair_pivot)
		player_hair_base_rotations.append(hair_pivot.rotation)
	for side in [-1.0, 1.0]:
		var eye_socket: SphereMesh = SphereMesh.new()
		eye_socket.radius = 0.073
		eye_socket.height = 0.125
		eye_socket.radial_segments = 12
		eye_socket.rings = 7
		var eye_white_part: MeshInstance3D = _add_player_child_mesh(player_visual_root, "EyeWhiteLeft" if side < 0.0 else "EyeWhiteRight", eye_socket, eye_white, Vector3(side * 0.085, 2.67, -0.219), Vector3.ZERO, Vector3(1.0, 1.10, 0.48))
		player_eye_parts.append(eye_white_part)
		player_eye_base_scales.append(eye_white_part.scale)
		var iris: SphereMesh = SphereMesh.new()
		iris.radius = 0.045
		iris.height = 0.075
		iris.radial_segments = 12
		iris.rings = 7
		var eye_iris_part: MeshInstance3D = _add_player_child_mesh(player_visual_root, "AnimeIrisLeft" if side < 0.0 else "AnimeIrisRight", iris, iris_material, Vector3(side * 0.085, 2.67, -0.253), Vector3.ZERO, Vector3(1.0, 1.08, 0.42))
		player_eye_parts.append(eye_iris_part)
		player_eye_base_scales.append(eye_iris_part.scale)
		var pupil: SphereMesh = SphereMesh.new()
		pupil.radius = 0.022
		pupil.height = 0.04
		var eye_pupil_part: MeshInstance3D = _add_player_child_mesh(player_visual_root, "AnimePupilLeft" if side < 0.0 else "AnimePupilRight", pupil, eye_black, Vector3(side * 0.085, 2.665, -0.273), Vector3.ZERO, Vector3(1.0, 1.0, 0.40))
		player_eye_parts.append(eye_pupil_part)
		player_eye_base_scales.append(eye_pupil_part.scale)
		var eye_glint: SphereMesh = SphereMesh.new()
		eye_glint.radius = 0.012
		eye_glint.height = 0.018
		var eye_glint_part: MeshInstance3D = _add_player_child_mesh(player_visual_root, "EyeGlintLeft" if side < 0.0 else "EyeGlintRight", eye_glint, eye_white, Vector3(side * 0.085 - 0.014, 2.689, -0.282), Vector3.ZERO, Vector3(1.0, 1.0, 0.4))
		player_eye_parts.append(eye_glint_part)
		player_eye_base_scales.append(eye_glint_part.scale)
		var brow: BoxMesh = BoxMesh.new()
		brow.size = Vector3(0.12, 0.026, 0.028)
		_add_player_part("BrowLeft" if side < 0.0 else "BrowRight", brow, hair_material, Vector3(side * 0.085, 2.755, -0.225), Vector3(0.0, 0.0, side * -8.0), Vector3.ONE)
		var horn_base: SphereMesh = SphereMesh.new()
		horn_base.radius = 0.105
		horn_base.height = 0.14
		_add_player_part("HornRootLeft" if side < 0.0 else "HornRootRight", horn_base, horn_black, Vector3(side * 0.145, 2.82, -0.17), Vector3.ZERO, Vector3(0.9, 0.72, 0.9))
		var horn: CylinderMesh = CylinderMesh.new()
		horn.bottom_radius = 0.095
		horn.top_radius = 0.008
		horn.height = 0.48
		horn.radial_segments = 8
		_add_player_part("HornLeft" if side < 0.0 else "HornRight", horn, horn_black, Vector3(side * 0.155, 2.94, -0.19), Vector3(-16.0, 0.0, side * 23.0), Vector3.ONE)

	var adventurer_coat: CapsuleMesh = CapsuleMesh.new()
	adventurer_coat.radius = 0.375
	adventurer_coat.height = 0.96
	adventurer_coat.radial_segments = 12
	_add_player_part("AnimeAdventurerCoat", adventurer_coat, coat_material, Vector3(0.0, 1.98, 0.005), Vector3.ZERO, Vector3(1.10, 0.98, 0.98))
	var collar: TorusMesh = TorusMesh.new()
	collar.inner_radius = 0.105
	collar.outer_radius = 0.16
	collar.rings = 8
	collar.ring_segments = 12
	_add_player_part("GoldCollar", collar, gold_trim_material, Vector3(0.0, 2.48, -0.005), Vector3.ZERO, Vector3(1.0, 0.55, 1.0))
	var belt: BoxMesh = BoxMesh.new()
	belt.size = Vector3(0.62, 0.105, 0.42)
	_add_player_part("TravelBelt", belt, gold_trim_material, Vector3(0.0, 1.63, 0.0), Vector3.ZERO, Vector3.ONE)

	for side in [-1.0, 1.0]:
		var arm: CapsuleMesh = CapsuleMesh.new()
		arm.radius = 0.125
		arm.height = 0.78
		arm.radial_segments = 10
		var arm_pivot: Node3D = _add_player_limb("ArmPivot", "WhiteArm", arm, body_white, Vector3(side * 0.43, 2.18, 0.0), Vector3(0.0, -0.37, 0.0), Vector3.ONE)
		player_arm_pivots.append(arm_pivot)
		var hand: SphereMesh = SphereMesh.new()
		hand.radius = 0.12
		hand.height = 0.20
		_add_player_limb("HandPivot", "WhiteHand", hand, body_white, Vector3(side * 0.43, 2.18, 0.0), Vector3(0.0, -0.78, -0.015), Vector3(0.95, 1.0, 0.9))

		var leg_root: Node3D = Node3D.new()
		leg_root.name = "KangarooLegLeft" if side < 0.0 else "KangarooLegRight"
		leg_root.position = Vector3(side * 0.235, 1.43, 0.015)
		player_visual_root.add_child(leg_root)
		var thigh: CapsuleMesh = CapsuleMesh.new()
		thigh.radius = 0.255
		thigh.height = 1.02
		thigh.radial_segments = 12
		_add_player_child_mesh(leg_root, "PowerThigh", thigh, leg_brown, Vector3(0.0, -0.40, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 0.94))
		var hock: CapsuleMesh = CapsuleMesh.new()
		hock.radius = 0.145
		hock.height = 0.92
		hock.radial_segments = 10
		_add_player_child_mesh(leg_root, "LongHock", hock, leg_brown, Vector3(0.0, -1.02, 0.035), Vector3(0.0, 0.0, 0.0), Vector3(0.92, 1.0, 0.9))
		var ankle: SphereMesh = SphereMesh.new()
		ankle.radius = 0.16
		ankle.height = 0.24
		_add_player_child_mesh(leg_root, "HockJoint", ankle, leg_brown, Vector3(0.0, -1.39, 0.015), Vector3.ZERO, Vector3(0.9, 1.0, 0.9))
		var foot: SphereMesh = SphereMesh.new()
		foot.radius = 0.25
		foot.height = 0.28
		foot.radial_segments = 10
		foot.rings = 5
		_add_player_child_mesh(leg_root, "LongKangarooFoot", foot, leg_brown, Vector3(0.0, -1.43, -0.22), Vector3.ZERO, Vector3(0.92, 0.58, 1.65))
		var claw_material: StandardMaterial3D = _material(Color(0.12, 0.075, 0.04), 0.76)
		for toe_index in range(3):
			var toe: CylinderMesh = CylinderMesh.new()
			toe.bottom_radius = 0.035
			toe.top_radius = 0.004
			toe.height = 0.16
			toe.radial_segments = 6
			var toe_x: float = (float(toe_index) - 1.0) * 0.105
			_add_player_child_mesh(leg_root, "ToeClaw%d" % toe_index, toe, claw_material, Vector3(toe_x, -1.47, -0.49), Vector3(-90.0, 0.0, 0.0), Vector3.ONE)
		_create_kangaroo_fur(leg_root, 8201 if side < 0.0 else 8202, fur_material)
		player_leg_pivots.append(leg_root)


	_build_player_anime_outlines()

func _build_player_anime_outlines() -> void:
	var outline_material: ShaderMaterial = ShaderMaterial.new()
	outline_material.shader = load("res://shaders/anime_outline.gdshader") as Shader
	for child in player_visual_root.get_children():
		_add_player_anime_outlines_recursive(child, outline_material)

func _add_player_anime_outlines_recursive(node: Node, outline_material: ShaderMaterial) -> void:
	if node is MeshInstance3D:
		var source: MeshInstance3D = node as MeshInstance3D
		var outlined_parts: Array[String] = ["Torso", "Chest", "Head", "AnimeHairCap", "AnimeAdventurerCoat", "HornLeft", "HornRight", "WhiteArm", "PowerThigh", "LongHock"]
		if source.name in outlined_parts and source.mesh != null:
			var outline: MeshInstance3D = MeshInstance3D.new()
			outline.name = "AnimeInkOutline"
			outline.mesh = source.mesh
			outline.material_override = outline_material
			outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			outline.position = Vector3.ZERO
			outline.rotation = Vector3.ZERO
			outline.scale = Vector3.ONE
			source.add_child(outline)
	for child in node.get_children():
		if child.name != "AnimeInkOutline":
			_add_player_anime_outlines_recursive(child, outline_material)

func _add_player_part(part_name: String, mesh: Mesh, material: Material, part_position: Vector3, part_rotation: Vector3, part_scale: Vector3) -> void:
	_add_player_child_mesh(player_visual_root, part_name, mesh, material, part_position, part_rotation, part_scale)


func _add_player_child_mesh(parent: Node3D, part_name: String, mesh: Mesh, material: Material, part_position: Vector3, part_rotation: Vector3, part_scale: Vector3) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.material_override = material
	part.position = part_position
	part.rotation_degrees = part_rotation
	part.scale = part_scale
	parent.add_child(part)
	return part


func _add_player_limb(pivot_name: String, part_name: String, mesh: Mesh, material: Material, pivot_position: Vector3, mesh_offset: Vector3, part_scale: Vector3) -> Node3D:
	var pivot: Node3D = Node3D.new()
	pivot.name = pivot_name
	pivot.position = pivot_position
	player_visual_root.add_child(pivot)
	_add_player_child_mesh(pivot, part_name, mesh, material, mesh_offset, Vector3.ZERO, part_scale)
	return pivot


func _create_kangaroo_fur(leg_root: Node3D, seed_value: int, fur_material: StandardMaterial3D) -> void:
	var fur_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	fur_rng.seed = seed_value
	var fur_multi: MultiMesh = MultiMesh.new()
	fur_multi.transform_format = MultiMesh.TRANSFORM_3D
	fur_multi.use_colors = true
	var strand_mesh: CylinderMesh = CylinderMesh.new()
	strand_mesh.bottom_radius = 0.026
	strand_mesh.top_radius = 0.001
	strand_mesh.height = 0.14
	strand_mesh.radial_segments = 4
	fur_multi.mesh = strand_mesh
	fur_multi.instance_count = 64
	var fur_palette: Array[Color] = [
		Color(0.24, 0.115, 0.045),
		Color(0.36, 0.19, 0.085),
		Color(0.46, 0.27, 0.13),
		Color(0.31, 0.15, 0.065)
	]
	for i in range(fur_multi.instance_count):
		var on_thigh: bool = i < 40
		var angle: float = fur_rng.randf_range(0.0, TAU)
		var normal: Vector3 = Vector3(cos(angle), fur_rng.randf_range(-0.12, 0.12), sin(angle)).normalized()
		var radius: float = 0.252 if on_thigh else 0.145
		var center_y: float = -0.40 if on_thigh else -1.02
		var half_height: float = 0.36 if on_thigh else 0.31
		var surface_y: float = center_y + fur_rng.randf_range(-half_height, half_height)
		var axis: Vector3 = Vector3.UP.cross(normal)
		var strand_basis: Basis = Basis.IDENTITY
		if axis.length_squared() > 0.000001:
			strand_basis = Basis(axis.normalized(), acos(clampf(Vector3.UP.dot(normal), -1.0, 1.0)))
		strand_basis = strand_basis.scaled(Vector3.ONE * fur_rng.randf_range(0.75, 1.18))
		var strand_position: Vector3 = Vector3(normal.x * radius, surface_y, normal.z * radius)
		fur_multi.set_instance_transform(i, Transform3D(strand_basis, strand_position))
		fur_multi.set_instance_color(i, fur_palette[fur_rng.randi_range(0, fur_palette.size() - 1)])
	var fur_instances: MultiMeshInstance3D = MultiMeshInstance3D.new()
	fur_instances.name = "FurTufts"
	fur_instances.multimesh = fur_multi
	fur_instances.material_override = fur_material
	leg_root.add_child(fur_instances)


func _update_player_animation(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(player_visual_root):
		return
	var horizontal_speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	var moving: bool = horizontal_speed > 0.35 and player.is_on_floor()
	var gait_rate: float = 11.2 if is_sprinting else 8.2
	var gait: float = sin(wind_clock * gait_rate) if moving else sin(wind_clock * 1.45) * 0.025
	var airborne: bool = not player.is_on_floor()
	var run_weight: float = clampf(horizontal_speed / 5.2, 0.0, 1.0) if moving else 0.0
	player_visual_root.position.y = 0.035 + (absf(gait) * 0.075 if moving else sin(wind_clock * 1.45) * 0.014)
	player_visual_root.rotation.z = clampf(-player.velocity.x * 0.018, -0.085, 0.085)
	for i in range(player_hair_pivots.size()):
		var base_rotation: Vector3 = player_hair_base_rotations[i]
		var hair_motion: float = sin(wind_clock * 2.4 + float(i) * 0.9) * (0.045 if moving else 0.022)
		player_hair_pivots[i].rotation = base_rotation + Vector3(hair_motion * 0.35, 0.0, hair_motion)
	_update_player_blink(delta)
	if attack_swing > 0.0:
		var swing_curve: float = sin((1.0 - attack_swing / 0.28) * PI)
		for arm_index in range(player_arm_pivots.size()):
			player_arm_pivots[arm_index].rotation.z = (0.72 if arm_index == 0 else -0.22) * swing_curve
	else:
		for arm_pivot in player_arm_pivots:
			arm_pivot.rotation.z = move_toward(arm_pivot.rotation.z, 0.0, delta * 8.0)
	player_visual_root.rotation.x = -0.075 * run_weight if moving else 0.0
	if airborne:
		player_visual_root.rotation.x = -0.10 if player.velocity.y > 0.0 else 0.12
		player_visual_root.position.y = 0.06
	if is_instance_valid(camera):
		camera.fov = lerpf(camera.fov, 70.0 if is_sprinting and moving else 66.0, delta * 3.8)
	camera_bob_offset = sin(wind_clock * gait_rate * 2.0) * 0.035 if moving else sin(wind_clock * 1.45) * 0.008
	for i in range(player_arm_pivots.size()):
		var phase: float = gait if i == 0 else -gait
		player_arm_pivots[i].rotation.x = phase * (0.68 if moving else 0.055)
		if airborne:
			player_arm_pivots[i].rotation.x = -0.48 if i == 0 else -0.58
	for i in range(player_leg_pivots.size()):
		var phase: float = gait if i == 0 else -gait
		player_leg_pivots[i].rotation.x = -phase * (0.52 if moving else 0.025)
		if airborne:
			player_leg_pivots[i].rotation.x = 0.24 if i == 0 else -0.18


func _update_player_blink(delta: float) -> void:
	if player_eye_parts.is_empty():
		return
	if player_blink_phase <= 0.0:
		player_blink_countdown -= delta
		if player_blink_countdown <= 0.0:
			player_blink_phase = 0.15
			player_blink_countdown = rng.randf_range(3.2, 5.6)
	else:
		player_blink_phase = maxf(0.0, player_blink_phase - delta)
	var blink_progress: float = 1.0 - player_blink_phase / 0.15 if player_blink_phase > 0.0 else 1.0
	var blink_amount: float = 0.10 if player_blink_phase > 0.075 else lerpf(0.10, 1.0, clampf(blink_progress, 0.0, 1.0))
	for i in range(player_eye_parts.size()):
		var eye_scale: Vector3 = player_eye_base_scales[i]
		eye_scale.y *= blink_amount
		player_eye_parts[i].scale = eye_scale


func _create_anime_atmosphere() -> void:
	var mote_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	mote_rng.seed = WORLD_SEED + 9067
	var mote_mesh: SphereMesh = SphereMesh.new()
	mote_mesh.radius = 0.045
	mote_mesh.height = 0.12
	mote_mesh.radial_segments = 6
	mote_mesh.rings = 4
	var mote_multi: MultiMesh = MultiMesh.new()
	mote_multi.transform_format = MultiMesh.TRANSFORM_3D
	mote_multi.use_colors = true
	mote_multi.mesh = mote_mesh
	mote_multi.instance_count = 32
	var palette: Array[Color] = [
		Color(1.0, 0.78, 0.76, 0.92),
		Color(1.0, 0.91, 0.68, 0.92),
		Color(0.72, 0.88, 1.0, 0.88)
	]
	for i in range(mote_multi.instance_count):
		var angle: float = mote_rng.randf_range(0.0, TAU)
		var radius: float = mote_rng.randf_range(5.0, 36.0)
		var point: Vector3 = Vector3(cos(angle) * radius, mote_rng.randf_range(0.8, 4.8), sin(angle) * radius)
		anime_mote_positions.append(point)
		anime_mote_phases.append(mote_rng.randf_range(0.0, TAU))
		var transform: Transform3D = Transform3D(Basis(Vector3.UP, angle), point)
		transform.basis = transform.basis.scaled(Vector3(0.9, mote_rng.randf_range(0.8, 1.4), 0.32))
		mote_multi.set_instance_transform(i, transform)
		mote_multi.set_instance_color(i, palette[mote_rng.randi_range(0, palette.size() - 1)])
	var mote_material: StandardMaterial3D = StandardMaterial3D.new()
	mote_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_material.vertex_color_use_as_albedo = true
	mote_material.albedo_color = Color.WHITE
	mote_material.emission_enabled = true
	mote_material.emission = Color(0.34, 0.24, 0.16)
	mote_material.emission_energy_multiplier = 0.35
	anime_mote_instances = MultiMeshInstance3D.new()
	anime_mote_instances.name = "AnimeAtmosphereMotes"
	anime_mote_instances.multimesh = mote_multi
	anime_mote_instances.material_override = mote_material
	world_root.add_child(anime_mote_instances)

func _update_anime_atmosphere() -> void:
	if not is_instance_valid(anime_mote_instances) or anime_mote_instances.multimesh == null:
		return
	var multi: MultiMesh = anime_mote_instances.multimesh
	for i in range(anime_mote_positions.size()):
		var base: Vector3 = anime_mote_positions[i]
		var phase: float = anime_mote_phases[i]
		var drift: Vector3 = Vector3(
			sin(wind_clock * 0.34 + phase) * 1.1,
			sin(wind_clock * 0.72 + phase * 1.7) * 0.48,
			cos(wind_clock * 0.27 + phase) * 0.8
		)
		var transform: Transform3D = Transform3D(Basis(Vector3.UP, phase + wind_clock * 0.32), base + drift)
		transform.basis = transform.basis.scaled(Vector3(0.9, 1.0 + sin(wind_clock + phase) * 0.22, 0.30))
		multi.set_instance_transform(i, transform)

func _create_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	# The capsule encloses the taller horned silhouette and remains foot-grounded.
	player.position = Vector3(0.0, _height_at(0.0, 0.0) + 0.20, 0.0)
	player.collision_layer = 2
	player.collision_mask = 1
	player.up_direction = Vector3.UP
	player.floor_max_angle = deg_to_rad(52.0)
	player.floor_snap_length = 0.45
	player.safe_margin = 0.04
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.name = "BodyCollision"
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 3.05
	collision.shape = capsule
	collision.position.y = 1.525
	player.add_child(collision)
	_create_player_visual()

	torch_light = OmniLight3D.new()
	torch_light.name = "TorchLight"
	torch_light.light_color = Color(1.0, 0.62, 0.28)
	torch_light.light_energy = 1.8
	torch_light.omni_range = 11.0
	torch_light.shadow_enabled = false
	torch_light.position = Vector3(0.0, 2.05, -0.42)
	torch_light.visible = false
	player.add_child(torch_light)
	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.position = Vector3(0.0, 2.02, 0.0)
	camera_pivot.top_level = true
	player.add_child(camera_pivot)
	camera_arm = Node3D.new()
	camera_arm.name = "CameraArm"
	camera_arm.rotation_degrees.x = -28.0
	camera_pivot.add_child(camera_arm)
	camera_collision_ray = RayCast3D.new()
	camera_collision_ray.name = "CameraCollisionRay"
	camera_collision_ray.target_position = Vector3(0.0, 0.0, 7.4)
	camera_collision_ray.collision_mask = 1
	camera_collision_ray.add_exception(player)
	camera_collision_ray.enabled = true
	camera_arm.add_child(camera_collision_ray)
	camera = Camera3D.new()
	camera.name = "ThirdPersonCamera"
	camera.position = Vector3(0.0, 0.0, 7.4)
	camera.rotation_degrees.x = 0.0
	camera.current = true
	camera.fov = 66.0
	camera.near = 0.08
	camera.far = 180.0
	camera_arm.add_child(camera)
	interaction_ray = RayCast3D.new()
	interaction_ray.name = "InteractionRay"
	interaction_ray.target_position = Vector3(0.0, 0.0, -7.0)
	interaction_ray.collision_mask = 1
	interaction_ray.add_exception(player)
	interaction_ray.enabled = true
	camera.add_child(interaction_ray)
	world_root.add_child(player)
	camera_pivot.global_position = player.global_position + Vector3(0.0, 2.02, 0.0)
	camera_follow_initialized = true


func _update_camera_follow(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(camera_pivot):
		return
	var target_position: Vector3 = player.get_global_transform_interpolated().origin + Vector3(0.0, 2.02 + camera_bob_offset, 0.0)
	if not camera_follow_initialized:
		camera_pivot.global_position = target_position
		camera_follow_initialized = true
		return
	var follow_weight: float = 1.0 - exp(-14.0 * maxf(delta, 0.0))
	camera_pivot.global_position = camera_pivot.global_position.lerp(target_position, follow_weight)


func _create_hud() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.name = "HUDLayer"
	ui_layer.layer = 10
	add_child(ui_layer)
	hud = Control.new()
	hud.name = "MobileHUD"
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(hud)

	var top_panel: PanelContainer = PanelContainer.new()
	top_panel.name = "StatusPanel"
	top_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	top_panel.position = Vector2(22.0, 18.0)
	top_panel.custom_minimum_size = Vector2(370.0, 120.0)
	top_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.055, 0.12, 0.92)))
	hud.add_child(top_panel)
	var top_box: VBoxContainer = VBoxContainer.new()
	top_box.add_theme_constant_override("separation", 2)
	top_panel.add_child(top_box)
	var title: Label = Label.new()
	title.text = "AETHERWILD  /  M O S S L I G H T"
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(0.48, 0.85, 1.0))
	top_box.add_child(title)
	day_label = Label.new()
	day_label.text = "DAY 01  •  DAWN"
	day_label.add_theme_font_size_override("font_size", 13)
	day_label.add_theme_color_override("font_color", Color(0.91, 0.93, 0.84))
	top_box.add_child(day_label)
	status_label = Label.new()
	status_label.text = "WOOD 0   STONE 0   FIBER 0"
	status_label.add_theme_font_size_override("font_size", 13)
	status_label.add_theme_color_override("font_color", Color(0.98, 0.82, 0.48))
	top_box.add_child(status_label)
	survival_label = Label.new()
	survival_label.text = "HP 100   FOOD 100   WATER 100   ENERGY 100"
	survival_label.add_theme_font_size_override("font_size", 12)
	survival_label.add_theme_color_override("font_color", Color(0.65, 0.86, 0.98))
	top_box.add_child(survival_label)
	quest_label = Label.new()
	quest_label.name = "FieldQuestTracker"
	quest_label.text = "FIELD JOURNAL  •  Defeat Duskfangs 0/3"
	quest_label.add_theme_font_size_override("font_size", 12)
	quest_label.add_theme_color_override("font_color", Color(0.70, 0.88, 1.0))
	top_box.add_child(quest_label)

	message_label = Label.new()
	message_label.name = "WorldMessage"
	message_label.position = Vector2(24.0, 148.0)
	message_label.custom_minimum_size = Vector2(500.0, 38.0)
	message_label.add_theme_font_size_override("font_size", 16)
	message_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.76))
	hud.add_child(message_label)

	camera_hint_label = Label.new()
	camera_hint_label.name = "CameraHint"
	camera_hint_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	camera_hint_label.position = Vector2(-300.0, 24.0)
	camera_hint_label.size = Vector2(276.0, 30.0)
	camera_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	camera_hint_label.text = "DRAG RIGHT SIDE TO LOOK"
	camera_hint_label.add_theme_font_size_override("font_size", 13)
	camera_hint_label.add_theme_color_override("font_color", Color(0.83, 0.87, 0.77, 0.88))
	hud.add_child(camera_hint_label)

	target_label = Label.new()
	target_label.name = "ContextHint"
	target_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	target_label.position = Vector2(-230.0, -112.0)
	target_label.size = Vector2(460.0, 34.0)
	target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target_label.add_theme_font_size_override("font_size", 15)
	target_label.add_theme_color_override("font_color", Color(0.98, 0.94, 0.78))
	hud.add_child(target_label)

	joystick_base = Panel.new()
	joystick_base.name = "JoystickBase"
	joystick_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick_base.position = Vector2(34.0, -188.0)
	joystick_base.size = Vector2(148.0, 148.0)
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_base.add_theme_stylebox_override("panel", _panel_style(Color(0.10, 0.17, 0.14, 0.52), 74))
	hud.add_child(joystick_base)
	joystick_knob = Panel.new()
	joystick_knob.name = "JoystickKnob"
	joystick_knob.position = Vector2(48.0, 48.0)
	joystick_knob.size = Vector2(52.0, 52.0)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_knob.add_theme_stylebox_override("panel", _panel_style(Color(0.82, 0.82, 0.66, 0.88), 26))
	joystick_base.add_child(joystick_knob)
	var move_label: Label = Label.new()
	move_label.name = "MoveLabel"
	move_label.text = "MOVE"
	move_label.position = Vector2(0.0, 112.0)
	move_label.size = Vector2(148.0, 22.0)
	move_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	move_label.add_theme_font_size_override("font_size", 11)
	move_label.add_theme_color_override("font_color", Color(0.92, 0.92, 0.80, 0.88))
	joystick_base.add_child(move_label)

	action_button = _add_hud_button("ACTION", Vector2(-156.0, -72.0), Callable(self, "_interact"), Vector2(140.0, 58.0))
	_add_hud_button("JUMP", Vector2(-156.0, -138.0), Callable(self, "_jump"), Vector2(112.0, 50.0))
	_add_hud_button("STRIKE", Vector2(-284.0, -192.0), Callable(self, "_combat_attack_from_ray"), Vector2(112.0, 50.0))
	_add_hud_button("DODGE", Vector2(-284.0, -252.0), Callable(self, "_dodge"), Vector2(112.0, 50.0))
	_add_toggle_hud_button("SPRINT", Vector2(-284.0, -72.0), Callable(self, "_set_sprinting"), Vector2(112.0, 50.0))
	_add_hud_button("BAG", Vector2(-284.0, -132.0), Callable(self, "_toggle_inventory"), Vector2(112.0, 50.0))
	_add_hud_button("TOOLS", Vector2(-156.0, -198.0), Callable(self, "_toggle_tools"), Vector2(112.0, 46.0))

	tools_panel = PanelContainer.new()
	tools_panel.name = "ToolsPanel"
	tools_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	tools_panel.position = Vector2(-330.0, -528.0)
	tools_panel.size = Vector2(310.0, 340.0)
	tools_panel.visible = false
	tools_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	tools_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.055, 0.05, 0.97)))
	hud.add_child(tools_panel)
	var tools_box: VBoxContainer = VBoxContainer.new()
	tools_box.add_theme_constant_override("separation", 7)
	tools_panel.add_child(tools_box)
	var tools_title: Label = Label.new()
	tools_title.text = "FIELD ACTIONS"
	tools_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tools_title.add_theme_font_size_override("font_size", 17)
	tools_title.add_theme_color_override("font_color", Color(0.86, 0.80, 0.57))
	tools_box.add_child(tools_title)
	var tools_grid: GridContainer = GridContainer.new()
	tools_grid.columns = 3
	tools_grid.add_theme_constant_override("h_separation", 7)
	tools_grid.add_theme_constant_override("v_separation", 7)
	tools_box.add_child(tools_grid)
	_add_panel_button(tools_grid, "CRAFT AXE", Callable(self, "_run_tool_action").bind(Callable(self, "_craft_axe")))
	_add_panel_button(tools_grid, "CRAFT PICK", Callable(self, "_run_tool_action").bind(Callable(self, "_craft_pickaxe")))
	_add_panel_button(tools_grid, "BUILD FIRE", Callable(self, "_run_tool_action").bind(Callable(self, "_build_campfire")))
	_add_panel_button(tools_grid, "SHELTER", Callable(self, "_run_tool_action").bind(Callable(self, "_build_shelter")))
	_add_panel_button(tools_grid, "WORKBENCH", Callable(self, "_run_tool_action").bind(Callable(self, "_build_workbench")))
	_add_panel_button(tools_grid, "EAT BERRIES", Callable(self, "_run_tool_action").bind(Callable(self, "_eat_berries")))
	_add_panel_button(tools_grid, "CRAFT BLADE", Callable(self, "_run_tool_action").bind(Callable(self, "_craft_gear").bind("iron_sword")))
	_add_panel_button(tools_grid, "CRAFT HOOD", Callable(self, "_run_tool_action").bind(Callable(self, "_craft_gear").bind("hide_hood")))
	_add_panel_button(tools_grid, "CRAFT VEST", Callable(self, "_run_tool_action").bind(Callable(self, "_craft_gear").bind("traveler_vest")))
	_add_panel_button(tools_grid, "CRAFT GLOVES", Callable(self, "_run_tool_action").bind(Callable(self, "_craft_gear").bind("grip_gloves")))
	_add_panel_button(tools_grid, "CRAFT BOOTS", Callable(self, "_run_tool_action").bind(Callable(self, "_craft_gear").bind("trail_boots")))
	_add_panel_button(tools_grid, "CRAFT SHIELD", Callable(self, "_run_tool_action").bind(Callable(self, "_craft_gear").bind("wood_shield")))
	torch_button = _add_panel_toggle_button(tools_grid, "TORCH", Callable(self, "_set_torch_enabled"))

	inventory_panel = PanelContainer.new()
	inventory_panel.name = "InventoryPanel"
	inventory_panel.set_anchors_preset(Control.PRESET_CENTER)
	inventory_panel.position = Vector2(-220.0, -240.0)
	inventory_panel.size = Vector2(440.0, 480.0)
	inventory_panel.visible = false
	inventory_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	inventory_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.055, 0.05, 0.98)))
	hud.add_child(inventory_panel)
	var inventory_box: VBoxContainer = VBoxContainer.new()
	inventory_box.name = "InventoryContents"
	inventory_box.add_theme_constant_override("separation", 10)
	inventory_panel.add_child(inventory_box)
	var inventory_title: Label = Label.new()
	inventory_title.text = "FIELD PACK"
	inventory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inventory_title.add_theme_font_size_override("font_size", 23)
	inventory_title.add_theme_color_override("font_color", Color(0.86, 0.80, 0.57))
	inventory_box.add_child(inventory_title)
	inventory_label = Label.new()
	inventory_label.custom_minimum_size = Vector2(350.0, 112.0)
	inventory_label.add_theme_font_size_override("font_size", 16)
	inventory_label.add_theme_color_override("font_color", Color(0.91, 0.94, 0.86))
	inventory_box.add_child(inventory_label)
	var craft_button: Button = _add_panel_button(inventory_box, "STONE AXE  •  3 WOOD + 2 STONE", Callable(self, "_craft_axe"))
	craft_button.name = "CraftAxeButton"
	var pickaxe_button: Button = _add_panel_button(inventory_box, "STONE PICKAXE  •  4 WOOD + 4 STONE (BENCH)", Callable(self, "_craft_pickaxe"))
	pickaxe_button.name = "CraftPickaxeButton"
	var torch_craft_button: Button = _add_panel_button(inventory_box, "FIELD TORCH  •  2 WOOD + 2 FIBER", Callable(self, "_craft_torch"))
	torch_craft_button.name = "CraftTorchButton"
	var save_button: Button = _add_panel_button(inventory_box, "SAVE WORLD", Callable(self, "_save_game"))
	save_button.name = "SaveButton"
	var close_button: Button = _add_panel_button(inventory_box, "CLOSE  •  RESUME", Callable(self, "_toggle_inventory"))
	close_button.name = "CloseButton"
	character_screen = CharacterScreen.new()
	character_screen.name = "CharacterScreen"
	character_screen.visible = false
	character_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	character_screen.connect("close_requested", _toggle_inventory)
	character_screen.connect("equip_requested", _equip_item)
	character_screen.connect("unequip_requested", _unequip_slot)
	character_screen.connect("use_requested", _use_inventory_item)
	character_screen.connect("ability_requested", _activate_ability)
	hud.add_child(character_screen)


func _panel_style(color: Color, radius: int = 14) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.38, 0.72, 0.94, 0.66)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	return style

func _add_hud_button(text_value: String, bottom_right_offset: Vector2, action: Callable, button_size: Vector2 = Vector2(148.0, 44.0)) -> Button:
	var button: Button = Button.new()
	button.text = text_value
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.position = bottom_right_offset
	button.size = button_size
	button.custom_minimum_size = button_size
	_style_hud_button(button)
	button.pressed.connect(action)
	hud.add_child(button)
	return button

func _add_toggle_hud_button(text_value: String, bottom_right_offset: Vector2, action: Callable, button_size: Vector2 = Vector2(154.0, 50.0)) -> Button:
	var button: Button = Button.new()
	button.text = text_value
	button.toggle_mode = true
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.position = bottom_right_offset
	button.size = button_size
	button.custom_minimum_size = button_size
	_style_hud_button(button)
	button.toggled.connect(action)
	hud.add_child(button)
	return button

func _add_panel_button(parent: Control, text_value: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(0.0, 42.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_hud_button(button)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _add_panel_toggle_button(parent: Control, text_value: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text_value
	button.toggle_mode = true
	button.custom_minimum_size = Vector2(0.0, 42.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_hud_button(button)
	button.toggled.connect(action)
	parent.add_child(button)
	return button

func _style_hud_button(button: Button) -> void:
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	button.add_theme_stylebox_override("normal", _panel_style(Color(0.035, 0.075, 0.15, 0.96), 12))
	button.add_theme_stylebox_override("hover", _panel_style(Color(0.08, 0.22, 0.38, 0.98), 12))
	button.add_theme_stylebox_override("pressed", _panel_style(Color(0.08, 0.34, 0.43, 0.99), 12))
	button.add_theme_stylebox_override("focus", _panel_style(Color(0.12, 0.25, 0.40, 1.0), 12))


func _set_sprinting(enabled: bool) -> void:
	is_sprinting = enabled

func _set_joystick(position_on_screen: Vector2) -> void:
	if not is_instance_valid(joystick_base) or not is_instance_valid(joystick_knob):
		return
	joystick_vector = ((position_on_screen - joystick_origin) / 58.0).limit_length(1.0)
	_update_joystick_visual()

func _update_joystick_visual() -> void:
	if not is_instance_valid(joystick_knob):
		return
	joystick_knob.position = Vector2(48.0, 48.0) + joystick_vector * 43.0

func _rotate_camera(relative: Vector2) -> void:
	if not is_instance_valid(camera_pivot) or not is_instance_valid(camera_arm):
		return
	camera_pivot.rotation.y -= relative.x * 0.0045 * camera_sensitivity
	camera_arm.rotation_degrees.x = clampf(camera_arm.rotation_degrees.x - relative.y * 0.16 * camera_sensitivity, -55.0, -8.0)

func _jump() -> void:
	if is_instance_valid(player):
		jump_buffer_remaining = JUMP_BUFFER_SECONDS

func _perform_jump() -> void:
	if not is_instance_valid(player) or stamina < 10.0:
		jump_buffer_remaining = 0.0
		if stamina < 10.0:
			_set_message("Too exhausted to jump. Catch your breath.", 1.8)
		return
	stamina -= 10.0
	jump_buffer_remaining = 0.0
	coyote_remaining = 0.0
	_trigger_camera_feedback(0.035)
	player.velocity.y = 7.0


func _interact() -> void:
	interaction_ray.force_raycast_update()
	if not interaction_ray.is_colliding():
		if _is_near_water():
			_drink_water()
		else:
			_set_message("Nothing in reach. Gather resources or find the river.", 2.0)
		return
	var target: Object = interaction_ray.get_collider()
	if target is Node3D and is_instance_valid(tower_system) and bool(tower_system.call("handle_interaction", target as Node3D)):
		return
	if target is Node3D and target.has_meta("enemy_id"):
		_attack_enemy(target as Node3D)
		return
	if not target is Node3D or not target.has_meta("resource_type"):
		if _is_near_water():
			_drink_water()
		else:
			_set_message("Nothing to gather here.", 1.8)
		return
	var node: Node3D = target as Node3D
	var world_id: String = str(node.get_meta("world_id", ""))
	var resource_type: String = str(node.get_meta("resource_type", ""))
	resources_gathered_total += 1
	_update_field_quest()
	var amount: int = int(node.get_meta("resource_amount", 1))
	if float(ability_buffs.get("forager",0.0)) > 0.0:
		amount += 1
	amount += int(floor(float(character_attributes.get("strength",10) - 10) / 3.0))
	if resource_type == "wood" and int(inventory.get("axe", 0)) > 0:
		amount += 2
	if resource_type == "stone" and int(inventory.get("pickaxe", 0)) > 0:
		amount += 2
	var label: String = resource_type.to_upper()
	_add_item(resource_type, amount)
	var base_amount: int = int(node.get_meta("resource_amount", 1))
	var resource_position: Vector3 = node.position
	_spawn_gather_feedback(resource_position, resource_type)
	_trigger_camera_feedback(0.045)
	var regrow_seconds: float = _regrowth_duration(resource_type)
	regrowth_data[world_id] = {
		"type": resource_type,
		"position": [resource_position.x, resource_position.y, resource_position.z],
		"amount": base_amount,
		"remaining": regrow_seconds
	}
	regrowth_timers[world_id] = regrow_seconds
	harvested_ids.append(world_id)
	resource_nodes.erase(world_id)
	node.queue_free()
	_set_message("+%d %s  •  gathered" % [amount, label], 2.0)
	_update_inventory_text()


func _spawn_duskfangs() -> void:
	var spawn_points: Array[Vector2] = [Vector2(-34.0, -43.0), Vector2(46.0, 39.0), Vector2(48.0, -48.0)]
	for i in range(spawn_points.size()):
		var point: Vector2 = spawn_points[i]
		var enemy: CharacterBody3D = Duskfang.new() as CharacterBody3D
		enemy.name = "Duskfang_%02d" % (i + 1)
		enemy.position = Vector3(point.x, _height_at(point.x, point.y) + 0.05, point.y)
		enemy.call("configure", player, self, Callable(self, "_height_at"), "duskfang_%02d" % (i + 1))
		enemy.add_to_group("hostile")
		enemy.tree_entered.connect(func() -> void: pass, CONNECT_ONE_SHOT)
		enemy.connect("defeated", _on_duskfang_defeated)
		world_root.add_child(enemy)
		hostile_agents.append(enemy)


func _attack_enemy(enemy: Node3D) -> void:
	if attack_recovery > 0.0 or not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
		return
	var strength: float = float(character_attributes.get("strength", 10))
	var damage: float = 9.0 + maxf(0.0, strength - 10.0) * 1.35
	var weapon_id: String = str(equipment.get("weapon", ""))
	if weapon_id != "":
		damage += 17.0
	if combo_window > 0.0:
		combo_index = (combo_index % 3) + 1
	else:
		combo_index = 1
	combo_window = 0.72
	attack_recovery = 0.24 if combo_index < 3 else 0.38
	attack_swing = 0.28
	damage *= [1.0, 1.18, 1.48][combo_index - 1]
	var hit: bool = bool(enemy.call("take_damage", damage, player))
	if hit:
		_trigger_camera_feedback(0.045 + float(combo_index) * 0.018)
		if enemy.has_method("apply_hit_reaction"):
			enemy.call("apply_hit_reaction", player.global_position, combo_index)
		_set_message("COMBO %d  •  %d DAMAGE" % [combo_index, int(round(damage))], 1.5)
	else:
		_set_message("The creature is already down.", 1.2)


func receive_enemy_damage(damage: float, source: Node3D) -> void:
	if health <= 0.0 or invulnerability_remaining > 0.0:
		if invulnerability_remaining > 0.0:
			_set_message("PERFECT DODGE  •  NO DAMAGE", 1.0)
		return
	var defense: float = maxf(0.0, float(character_attributes.get("vitality", 10)) * 1.5)
	if str(equipment.get("shield", "")) != "":
		defense += 12.0
	var final_damage: float = maxf(1.0, damage * 100.0 / (100.0 + defense))
	health = maxf(0.0, health - final_damage)
	_trigger_camera_feedback(0.085)
	_set_message("DUSKFANG HIT  •  -%d HP" % int(round(final_damage)), 1.8)


func _on_duskfang_defeated(enemy_id: String) -> void:
	for enemy in hostile_agents.duplicate():
		if not is_instance_valid(enemy) or str(enemy.get_meta("enemy_id", "")) == enemy_id:
			hostile_agents.erase(enemy)
	_add_item("fiber", 2)
	_add_item("berries", 1)
	enemies_defeated_total += 1
	_update_field_quest()
	_set_message("DUSKFANG DEFEATED  •  +2 FIBER  +1 BERRY", 3.0)
	_update_inventory_text()


func _combat_attack_from_ray() -> void:
	if attack_recovery > 0.0 or not is_instance_valid(interaction_ray):
		return
	interaction_ray.force_raycast_update()
	if interaction_ray.is_colliding():
		var target: Object = interaction_ray.get_collider()
		if target is Node3D and target.has_meta("enemy_id"):
			_attack_enemy(target as Node3D)
			return
	_set_message("No hostile target in range.", 1.1)


func _dodge() -> void:
	if dodge_cooldown > 0.0 or stamina < 18.0 or not is_instance_valid(player):
		_set_message("Dodge unavailable  •  recover stamina.", 1.0)
		return
	var forward: Vector3 = -camera_pivot.global_basis.z
	var right: Vector3 = camera_pivot.global_basis.x
	forward.y = 0.0
	right.y = 0.0
	var desired: Vector3 = right * joystick_vector.x + forward * -joystick_vector.y
	if desired.length_squared() < 0.01:
		desired = -player.global_basis.z
	dodge_direction = desired.normalized()
	dodge_remaining = 0.34
	invulnerability_remaining = 0.30
	dodge_cooldown = 1.05
	stamina = maxf(0.0, stamina - 18.0)
	combo_window = 0.0
	_trigger_camera_feedback(0.035)
	_set_message("EVASIVE STEP", 0.75)


func _update_combat_timers(delta: float) -> void:
	combo_window = maxf(0.0, combo_window - delta)
	attack_recovery = maxf(0.0, attack_recovery - delta)
	attack_swing = maxf(0.0, attack_swing - delta)
	dodge_remaining = maxf(0.0, dodge_remaining - delta)
	invulnerability_remaining = maxf(0.0, invulnerability_remaining - delta)
	dodge_cooldown = maxf(0.0, dodge_cooldown - delta)
	if combo_window <= 0.0:
		combo_index = 0


func _update_weather(delta: float) -> void:
	weather_change_timer -= delta
	if weather_change_timer <= 0.0:
		weather_change_timer = rng.randf_range(42.0, 78.0)
		weather_target = 0.22 if weather_target < 0.1 else 0.0
	weather_intensity = move_toward(weather_intensity, weather_target, delta * 0.012)
	if is_instance_valid(world_environment_resource):
		var daylight: float = clampf(sin(world_time * TAU - PI * 0.5) * 0.5 + 0.58, 0.0, 1.0)
		var fog_base: Color = Color(0.20, 0.18, 0.38).lerp(Color(0.62, 0.79, 0.91), daylight)
		world_environment_resource.fog_density = 0.0018 + weather_intensity * 0.0022
		world_environment_resource.fog_light_color = fog_base.lerp(Color(0.55, 0.66, 0.76), weather_intensity)
	if is_instance_valid(sky_material):
		sky_material.set_shader_parameter("cloud_strength", 0.72 + weather_intensity * 0.24)


func _update_field_quest() -> void:
	if not is_instance_valid(quest_label):
		return
	if field_quest_completed:
		quest_label.text = "FIELD JOURNAL  •  VALLEY SCOUT COMPLETE  ★"
	elif enemies_defeated_total < 3:
		quest_label.text = "FIELD JOURNAL  •  Duskfangs %d/3" % enemies_defeated_total
	elif resources_gathered_total < 8:
		quest_label.text = "FIELD JOURNAL  •  Gather resources %d/8" % resources_gathered_total
	else:
		field_quest_completed = true
		character_attributes["dexterity"] = int(character_attributes.get("dexterity", 10)) + 1
		_recalculate_character_stats()
		quest_label.text = "FIELD JOURNAL  •  VALLEY SCOUT COMPLETE  ★"
		_set_message("SCOUT QUEST COMPLETE  •  +1 DEXTERITY", 3.5)


func _spawn_gather_feedback(position_in_world: Vector3, resource_type: String) -> void:
	var burst: CPUParticles3D = CPUParticles3D.new()
	burst.name = "GatherBurst"
	burst.add_to_group("transient_feedback")
	burst.position = position_in_world + Vector3(0.0, 0.55, 0.0)
	burst.amount = 12
	burst.lifetime = 0.52
	burst.one_shot = true
	burst.explosiveness = 0.94
	burst.emitting = false
	burst.direction = Vector3(0.0, 1.0, 0.0)
	burst.spread = 180.0
	burst.initial_velocity_min = 1.1
	burst.initial_velocity_max = 2.6
	burst.gravity = Vector3(0.0, -4.8, 0.0)
	burst.scale_amount_min = 0.045
	burst.scale_amount_max = 0.11
	match resource_type:
		"wood":
			burst.color = Color(0.62, 0.43, 0.25)
		"stone":
			burst.color = Color(0.58, 0.64, 0.66)
		"berries":
			burst.color = Color(0.78, 0.22, 0.28)
		_:
			burst.color = Color(0.48, 0.68, 0.34)
	var particle_mesh: SphereMesh = SphereMesh.new()
	particle_mesh.radius = 0.075
	particle_mesh.height = 0.13
	particle_mesh.radial_segments = 5
	particle_mesh.rings = 3
	var particle_surface: StandardMaterial3D = StandardMaterial3D.new()
	particle_surface.vertex_color_use_as_albedo = true
	particle_surface.roughness = 0.9
	particle_mesh.material = particle_surface
	burst.mesh = particle_mesh
	world_root.add_child(burst)
	burst.emitting = true
	burst.finished.connect(burst.queue_free)

func _trigger_camera_feedback(strength: float) -> void:
	camera_feedback_strength = maxf(camera_feedback_strength, clampf(strength, 0.0, 0.12))

func _update_camera_feedback(delta: float) -> void:
	if not is_instance_valid(camera):
		return
	camera_feedback_strength = move_toward(camera_feedback_strength, 0.0, delta * 2.2)
	if camera_feedback_strength <= 0.0005:
		camera_feedback_strength = 0.0
		camera.position = Vector3(0.0, 0.0, camera_distance)
		return
	camera_feedback_clock += delta * 34.0
	var feedback_offset: Vector2 = Vector2(
		sin(camera_feedback_clock * 1.7),
		sin(camera_feedback_clock * 2.3) * 0.45
	) * camera_feedback_strength * 0.065
	camera.position = Vector3(feedback_offset.x, feedback_offset.y, camera_distance)

func _craft_axe() -> void:
	_craft_recipe("stone_axe")

func _craft_pickaxe() -> void:
	_craft_recipe("stone_pickaxe")

func _craft_torch() -> void:
	_craft_recipe("torch")

func _craft_recipe(recipe_id: String) -> void:
	var recipe: CraftingRecipe = CRAFTING_RECIPES.get(recipe_id) as CraftingRecipe
	if recipe == null:
		_set_message("Unknown crafting recipe.", 1.8)
		return
	var output_item: String = str(recipe.get("output_item"))
	if int(inventory.get(output_item, 0)) > 0:
		_set_message("You already crafted this tool.", 2.0)
		return
	if str(recipe.get("station")) == "workbench" and not _is_near_workbench():
		_set_message("This recipe requires a nearby workbench.", 2.5)
		return
	var ingredients: Dictionary = recipe.get("ingredients")
	for item_id in ingredients:
		if int(inventory.get(str(item_id), 0)) < int(ingredients[item_id]):
			_set_message("Missing ingredients for this recipe.", 2.0)
			return
	for item_id in ingredients:
		_consume_item(str(item_id), int(ingredients[item_id]))
	_add_item(output_item, int(recipe.get("output_amount")))
	_set_message(str(recipe.get("success_message")), 3.0)
	_update_inventory_text()

func _set_torch_enabled(enabled: bool) -> void:
	if int(inventory.get("torch", 0)) < 1:
		if is_instance_valid(torch_button):
			torch_button.set_pressed_no_signal(false)
		if is_instance_valid(torch_light):
			torch_light.visible = false
		_set_message("Craft a field torch first: 2 wood + 2 fiber.", 2.2)
		return
	torch_light.visible = enabled

func _eat_berries() -> void:
	if int(inventory.get("berries", 0)) < 1:
		_set_message("No berries in your pack. Forage the red berry bushes.", 2.0)
		return
	_consume_item("berries", 1)
	hunger = minf(100.0, hunger + 30.0)
	thirst = minf(100.0, thirst + 5.0)
	_set_message("WILD BERRIES EATEN  •  hunger restored.", 2.0)
	_update_inventory_text()

func _drink_water() -> void:
	if not _is_near_water():
		_set_message("Move closer to the river to drink.", 2.0)
		return
	thirst = minf(100.0, thirst + 38.0)
	_set_message("FRESH RIVER WATER  •  thirst restored.", 2.0)

func _is_near_water() -> bool:
	if not is_instance_valid(player):
		return false
	var river_distance: float = absf(player.global_position.x - _river_center(player.global_position.z))
	return river_distance < 5.2 and absf(player.global_position.z) < 88.0

func _is_near_campfire() -> bool:
	if not is_instance_valid(player):
		return false
	for point in campfire_positions:
		if player.global_position.distance_to(point) < 5.5:
			return true
	return false

func _is_inside_shelter() -> bool:
	if not is_instance_valid(player):
		return false
	for point in shelter_positions:
		if player.global_position.distance_to(point) < 4.2:
			return true
	return false

func _update_survival(delta: float) -> void:
	hunger = maxf(0.0, hunger - 0.07 * delta)
	thirst = maxf(0.0, thirst - 0.11 * delta)
	var attrition_multiplier: float = 0.55 if float(ability_buffs.get("fortify",0.0)) > 0.0 else 1.0
	if hunger <= 0.0:
		health = maxf(0.0, health - 0.22 * attrition_multiplier * delta)
	if thirst <= 0.0:
		health = maxf(0.0, health - 0.48 * attrition_multiplier * delta)
	if _is_near_campfire() and hunger > 15.0 and thirst > 15.0:
		health = minf(max_health, health + 0.10 * delta)
	mana = minf(max_mana, mana + (1.5 + float(character_attributes.get("intelligence",10)) * 0.08) * delta)
	if health <= 0.0:
		_recover_player_to_safe_spawn("YOU RECOVERED AT THE TRAIL SHELTER  •  keep an eye on your needs.")
		health = minf(max_health, 65.0)
		hunger = maxf(hunger, 35.0)
		thirst = maxf(thirst, 35.0)
		stamina = max_stamina
	survival_ui_timer += delta
	if survival_ui_timer >= 0.35 and is_instance_valid(survival_label):
		survival_ui_timer = 0.0
		survival_label.text = "HP %d/%d  MP %d/%d  FOOD %d  WATER %d  ENERGY %d" % [
			int(round(health)), int(round(max_health)), int(round(mana)), int(round(max_mana)), int(round(hunger)), int(round(thirst)), int(round(stamina))
		]

func _build_shelter() -> void:
	if int(inventory.get("wood", 0)) < 12 or int(inventory.get("fiber", 0)) < 8:
		_set_message("Field shelter needs 12 wood and 8 fiber.", 2.5)
		return
	_consume_item("wood", 12)
	_consume_item("fiber", 8)
	var forward: Vector3 = -player.global_basis.z
	var place: Vector3 = player.global_position + forward * 4.4
	place.y = _height_at(place.x, place.z)
	shelter_positions.append(place)
	shelter_facings.append(player.rotation.y)
	_create_shelter(place, player.rotation.y)
	_trigger_camera_feedback(0.065)
	_set_message("FIELD SHELTER BUILT  •  rest here to recover energy.", 3.0)
	_update_inventory_text()
	_save_game()

func _build_workbench() -> void:
	if int(inventory.get("wood", 0)) < 8 or int(inventory.get("stone", 0)) < 5:
		_set_message("Workbench needs 8 wood and 5 stone.", 2.4)
		return
	_consume_item("wood", 8)
	_consume_item("stone", 5)
	var forward: Vector3 = -player.global_basis.z
	var place: Vector3 = player.global_position + forward * 3.6
	place.y = _height_at(place.x, place.z)
	var facing: float = player.rotation.y
	workbench_positions.append(place)
	workbench_facings.append(facing)
	_create_workbench(place, facing)
	_trigger_camera_feedback(0.05)
	_set_message("WORKBENCH BUILT  •  advanced tools can now be crafted nearby.", 3.0)
	_update_inventory_text()
	_save_game()

func _is_near_workbench() -> bool:
	if not is_instance_valid(player):
		return false
	for point in workbench_positions:
		if player.global_position.distance_to(point) < 4.8:
			return true
	return false

func _create_workbench(position_in_world: Vector3, facing: float) -> void:
	var bench: Node3D = Node3D.new()
	bench.name = "FieldWorkbench"
	bench.add_to_group("placed_workbench")
	bench.position = position_in_world
	bench.rotation.y = facing
	var top: BoxMesh = BoxMesh.new()
	top.size = Vector3(2.5, 0.22, 1.55)
	_add_workbench_piece(bench, "WorkbenchTop", top, Vector3(0.0, 1.02, 0.0), trunk_material)
	var leg: BoxMesh = BoxMesh.new()
	leg.size = Vector3(0.18, 0.95, 0.18)
	for x in [-1.05, 1.05]:
		for z in [-0.60, 0.60]:
			_add_workbench_piece(bench, "WorkbenchLeg", leg, Vector3(x, 0.48, z), trunk_material)
	var lower_shelf: BoxMesh = BoxMesh.new()
	lower_shelf.size = Vector3(2.0, 0.12, 1.15)
	_add_workbench_piece(bench, "LowerShelf", lower_shelf, Vector3(0.0, 0.35, 0.0), leaf_material)
	var backboard: BoxMesh = BoxMesh.new()
	backboard.size = Vector3(2.2, 0.85, 0.12)
	_add_workbench_piece(bench, "ToolBackboard", backboard, Vector3(0.0, 1.48, -0.67), trunk_material)
	for i in range(3):
		var tool: MeshInstance3D = MeshInstance3D.new()
		var handle: CylinderMesh = CylinderMesh.new()
		handle.top_radius = 0.035
		handle.bottom_radius = 0.035
		handle.height = 0.58
		tool.mesh = handle
		tool.material_override = deer_dark_material
		tool.position = Vector3(-0.62 + float(i) * 0.62, 1.42, -0.56)
		tool.rotation_degrees.z = 22.0
		bench.add_child(tool)
	world_root.add_child(bench)

func _add_workbench_piece(parent: Node3D, piece_name: String, mesh: Mesh, piece_position: Vector3, material: Material) -> void:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = piece_name
	piece.mesh = mesh
	piece.position = piece_position
	piece.material_override = material
	parent.add_child(piece)

func _create_shelter(position_in_world: Vector3, facing: float) -> void:
	var shelter: Node3D = Node3D.new()
	shelter.name = "FieldShelter"
	shelter.add_to_group("placed_shelter")
	shelter.position = position_in_world
	shelter.rotation.y = facing
	var floor_mesh: BoxMesh = BoxMesh.new()
	floor_mesh.size = Vector3(4.2, 0.20, 4.2)
	_add_shelter_piece(shelter, "RaisedFloor", floor_mesh, Vector3(0.0, 0.12, 0.0), trunk_material)
	var wall_mesh: BoxMesh = BoxMesh.new()
	wall_mesh.size = Vector3(3.9, 2.15, 0.16)
	_add_shelter_piece(shelter, "BackWall", wall_mesh, Vector3(0.0, 1.22, -1.95), trunk_material)
	var side_mesh: BoxMesh = BoxMesh.new()
	side_mesh.size = Vector3(0.16, 2.15, 3.9)
	_add_shelter_piece(shelter, "LeftWall", side_mesh, Vector3(-1.95, 1.22, 0.0), trunk_material)
	_add_shelter_piece(shelter, "RightWall", side_mesh, Vector3(1.95, 1.22, 0.0), trunk_material)
	var post_mesh: CylinderMesh = CylinderMesh.new()
	post_mesh.top_radius = 0.12
	post_mesh.bottom_radius = 0.16
	post_mesh.height = 2.8
	for x in [-1.95, 1.95]:
		for z in [-1.95, 1.95]:
			_add_shelter_piece(shelter, "SupportPost", post_mesh, Vector3(x, 1.42, z), trunk_material)
	var roof_mesh: BoxMesh = BoxMesh.new()
	roof_mesh.size = Vector3(4.65, 0.24, 4.65)
	_add_shelter_piece(shelter, "Roof", roof_mesh, Vector3(0.0, 2.72, 0.0), leaf_material)
	world_root.add_child(shelter)

func _add_shelter_piece(parent: Node3D, piece_name: String, mesh: Mesh, piece_position: Vector3, material: Material) -> void:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = piece_name
	piece.mesh = mesh
	piece.position = piece_position
	piece.material_override = material
	parent.add_child(piece)

func _build_campfire() -> void:
	if int(inventory.get("wood", 0)) < 4 or int(inventory.get("stone", 0)) < 2:
		_set_message("Campfire needs 4 wood and 2 stone.", 2.4)
		return
	_consume_item("wood", 4)
	_consume_item("stone", 2)
	var forward: Vector3 = -player.global_basis.z
	var place: Vector3 = player.global_position + forward * 2.6
	place.y = _height_at(place.x, place.z)
	campfire_positions.append(place)
	_create_campfire(place)
	_trigger_camera_feedback(0.075)
	_set_message("CAMPFIRE BUILT  •  a little warmth in the wild.", 3.0)
	_update_inventory_text()
	_save_game()

func _create_campfire(position_in_world: Vector3) -> void:
	var fire: Node3D = Node3D.new()
	fire.name = "Campfire"
	fire.add_to_group("placed_campfire")
	fire.position = position_in_world
	var base: MeshInstance3D = MeshInstance3D.new()
	var base_mesh: CylinderMesh = CylinderMesh.new()
	base_mesh.top_radius = 0.72
	base_mesh.bottom_radius = 0.82
	base_mesh.height = 0.20
	base.mesh = base_mesh
	base.material_override = stone_ring_material
	base.position.y = 0.10
	fire.add_child(base)
	for i in range(5):
		var stone: MeshInstance3D = MeshInstance3D.new()
		var stone_mesh: SphereMesh = SphereMesh.new()
		stone_mesh.radius = 0.23
		stone_mesh.height = 0.30
		stone.mesh = stone_mesh
		stone.material_override = rock_material
		var angle: float = TAU * float(i) / 5.0
		stone.position = Vector3(cos(angle) * 0.58, 0.18, sin(angle) * 0.58)
		stone.scale = Vector3(1.0, 0.75, 1.0)
		fire.add_child(stone)
	var flame: MeshInstance3D = MeshInstance3D.new()
	var flame_mesh: SphereMesh = SphereMesh.new()
	flame_mesh.radius = 0.36
	flame_mesh.height = 0.9
	flame.mesh = flame_mesh
	flame.material_override = flame_material
	flame.position.y = 0.62
	flame.scale = Vector3(0.72, 1.2, 0.72)
	fire.add_child(flame)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(1.0, 0.43, 0.16)
	light.light_energy = 1.2
	light.omni_range = 7.0
	light.position.y = 1.2
	fire.add_child(light)
	campfire_lights.append(light)
	campfire_flames.append(flame)
	world_root.add_child(fire)

func _clear_active_touches() -> void:
	active_joystick_touch = -1
	active_look_touch = -1
	joystick_vector = Vector2.ZERO
	if is_instance_valid(joystick_base):
		joystick_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		joystick_base.position = Vector2(34.0, -188.0)
	_update_joystick_visual()

func _toggle_inventory() -> void:
	is_inventory_open = not is_inventory_open
	if is_inventory_open:
		is_tools_open = false
		tools_panel.visible = false
	inventory_panel.visible = false
	if is_inventory_open:
		character_screen.visible = true
		character_screen.call("animate_open")
	else:
		character_screen.call("animate_close")
	is_paused = is_inventory_open or is_tools_open
	if is_paused:
		_clear_active_touches()
	_update_inventory_text()
	if is_inventory_open:
		character_screen.call("refresh", _character_snapshot())

func _toggle_tools() -> void:
	is_tools_open = not is_tools_open
	if is_tools_open:
		is_inventory_open = false
		inventory_panel.visible = false
	tools_panel.visible = is_tools_open
	character_screen.call("animate_close")
	is_paused = is_inventory_open or is_tools_open
	if is_paused:
		_clear_active_touches()
	if is_tools_open:
		var buttons: Array[Node] = tools_panel.find_children("*", "Button", true, false)
		if not buttons.is_empty():
			(buttons[0] as Button).grab_focus()

func _run_tool_action(action: Callable) -> void:
	if action.is_valid():
		action.call()
	if is_tools_open:
		_toggle_tools()

func _add_item(item_id: String, amount: int) -> void:
	inventory[item_id] = int(inventory.get(item_id, 0)) + amount
	if is_instance_valid(character_screen) and is_inventory_open:
		character_screen.call("refresh", _character_snapshot())

func _consume_item(item_id: String, amount: int) -> bool:
	var current: int = int(inventory.get(item_id, 0))
	if current < amount:
		return false
	inventory[item_id] = current - amount
	return true

func _update_inventory_text() -> void:
	_update_field_quest()
	if is_instance_valid(character_screen) and is_inventory_open:
		character_screen.call("refresh", _character_snapshot())
	if not is_instance_valid(inventory_label):
		return
	inventory_label.text = "WOOD          %03d\nSTONE         %03d\nFIBER         %03d\nBERRIES       %03d\nSTONE AXE     %s\nSTONE PICKAXE %s\nFIELD TORCH   %s" % [
		int(inventory.get("wood", 0)),
		int(inventory.get("stone", 0)),
		int(inventory.get("fiber", 0)),
		int(inventory.get("berries", 0)),
		"OWNED" if int(inventory.get("axe", 0)) > 0 else "NOT CRAFTED",
		"OWNED" if int(inventory.get("pickaxe", 0)) > 0 else "NOT CRAFTED",
		"OWNED" if int(inventory.get("torch", 0)) > 0 else "NOT CRAFTED"
	]
	status_label.text = "WOOD %d   STONE %d   FIBER %d" % [
		int(inventory.get("wood", 0)),
		int(inventory.get("stone", 0)),
		int(inventory.get("fiber", 0))
	]

func _update_target_hint() -> void:
	if not is_instance_valid(interaction_ray) or is_inventory_open or is_tools_open:
		return
	var action_text: String = "ACTION"
	if interaction_ray.is_colliding():
		var target: Object = interaction_ray.get_collider()
		if target is Node and target.has_meta("tower_select_previous"):
			action_text = "PREV"
			target_label.text = "PREVIOUS FLOOR  •  REPLAY A CLEARED WORLD"
		elif target is Node and target.has_meta("tower_select_next"):
			action_text = "NEXT"
			target_label.text = "NEXT FLOOR  •  CHOOSE AN UNLOCKED WORLD"
		elif target is Node and target.has_meta("tower_gate"):
			action_text = "ENTER"
			var selected_floor_value: int = int(tower_system.call("get_selected_floor")) if is_instance_valid(tower_system) else 1
			target_label.text = "TOWER OF 100 WORLDS  •  FLOOR %03d SELECTED  •  TAP ENTER" % selected_floor_value
		elif target is Node and target.has_meta("tower_next_floor"):
			var floor_claimed: bool = bool(tower_system.get("floor_claimed")) if is_instance_valid(tower_system) else false
			var next_floor_number: int = int(tower_system.get("active_floor")) + 1 if is_instance_valid(tower_system) else 2
			action_text = "NEXT" if floor_claimed else "SEALED"
			target_label.text = "ENTER FLOOR %03d  •  NEXT MINIATURE WORLD" % next_floor_number if floor_claimed else "EXIT SEALED  •  CLAIM THE FLOOR SIGIL FIRST"
		elif target is Node and target.has_meta("tower_return"):
			action_text = "RETURN"
			target_label.text = "RETURN TO MOSSLIGHT VALLEY  •  TOWER PROGRESS IS SAVED"
		elif target is Node and target.has_meta("tower_objective"):
			var guardian_down: bool = bool(tower_system.get("guardian_defeated")) if is_instance_valid(tower_system) else false
			action_text = "CLAIM" if guardian_down else "SEALED"
			target_label.text = "FLOOR SIGIL READY  •  CLAIM YOUR REWARD" if guardian_down else "FLOOR SIGIL SEALED  •  DEFEAT THE GUARDIAN"
		elif target is Node and target.has_meta("enemy_id"):
			action_text = "STRIKE"
			target_label.text = "%s  •  HOSTILE  •  TAP STRIKE" % str(target.get_meta("enemy_id")).replace("_", " ").to_upper()
		elif target is Node and target.has_meta("resource_type"):
			action_text = "GATHER"
			target_label.text = "IN REACH  •  %s  •  TAP GATHER" % str(target.get_meta("resource_type")).to_upper()
		elif _is_near_water():
			action_text = "DRINK"
			target_label.text = "RIVER WATER IN REACH  •  TAP DRINK"
		else:
			target_label.text = "LEFT THUMB: MOVE     RIGHT SIDE: LOOK"
	elif _is_near_water():
		action_text = "DRINK"
		target_label.text = "FRESH RIVER WATER NEARBY  •  TAP ACTION"
	else:
		target_label.text = "LEFT THUMB: MOVE     RIGHT SIDE: LOOK"
	if is_instance_valid(action_button):
		action_button.text = action_text

func _regrowth_duration(resource_type: String) -> float:
	match resource_type:
		"wood":
			return 420.0
		"stone":
			return 600.0
		"berries":
			return 150.0
		"fiber":
			return 210.0
	return 240.0

func _update_resource_regrowth(delta: float) -> void:
	if regrowth_timers.is_empty():
		return
	var ids: Array = regrowth_timers.keys()
	for id_value in ids:
		var world_id: String = str(id_value)
		var remaining: float = float(regrowth_timers.get(world_id, 0.0)) - delta
		if remaining <= 0.0:
			_regrow_resource(world_id)
		else:
			regrowth_timers[world_id] = remaining
			var data: Dictionary = regrowth_data.get(world_id, {})
			data["remaining"] = remaining
			regrowth_data[world_id] = data

func _regrow_resource(world_id: String) -> void:
	var data: Dictionary = regrowth_data.get(world_id, {})
	var coords: Variant = data.get("position", [])
	if not coords is Array or coords.size() != 3:
		regrowth_timers.erase(world_id)
		regrowth_data.erase(world_id)
		harvested_ids.erase(world_id)
		return
	var x: float = float(coords[0])
	var z: float = float(coords[2])
	var resource_type: String = str(data.get("type", ""))
	match resource_type:
		"wood":
			_create_tree(x, z, world_id)
		"stone":
			_create_rock(x, z, world_id)
		"fiber", "berries":
			_create_plant(x, z, world_id, resource_type)
		_:
			regrowth_timers.erase(world_id)
			regrowth_data.erase(world_id)
			harvested_ids.erase(world_id)
			return
	regrowth_timers.erase(world_id)
	regrowth_data.erase(world_id)
	harvested_ids.erase(world_id)
	if is_instance_valid(player) and player.global_position.distance_to(Vector3(x, _height_at(x, z), z)) < 18.0:
		_set_message("THE VALLEY IS HEALING  •  a resource has grown back nearby.", 2.4)

func _update_day_cycle() -> void:
	var angle: float = world_time * TAU
	sun.rotation_degrees = Vector3(-90.0 + world_time * 360.0, -28.0, 0.0)
	var daylight: float = clampf(sin(angle - PI * 0.5) * 0.5 + 0.58, 0.10, 1.18)
	sun.light_energy = daylight
	var day_blend: float = clampf((daylight - 0.10) / 1.08, 0.0, 1.0)
	var sunset_amount: float = clampf(1.0 - absf(world_time - 0.55) / 0.13, 0.0, 1.0)
	var dawn_amount: float = clampf(1.0 - absf(world_time - 0.035) / 0.085, 0.0, 1.0)
	if is_instance_valid(sky_material):
		var top_tone: Color = Color(0.035, 0.055, 0.17).lerp(Color(0.13, 0.43, 0.78), day_blend)
		var horizon_tone: Color = Color(0.12, 0.10, 0.25).lerp(Color(0.76, 0.89, 0.98), day_blend)
		var warm_horizon: Color = Color(1.0, 0.43, 0.34)
		horizon_tone = horizon_tone.lerp(warm_horizon, maxf(sunset_amount, dawn_amount) * 0.78)
		top_tone = top_tone.lerp(Color(0.34, 0.18, 0.38), maxf(sunset_amount, dawn_amount) * 0.20)
		sky_material.set_shader_parameter("top_color", top_tone)
		sky_material.set_shader_parameter("horizon_color", horizon_tone)
		sky_material.set_shader_parameter("cloud_color", Color(0.96, 0.98, 1.0).lerp(Color(1.0, 0.63, 0.48), maxf(sunset_amount, dawn_amount) * 0.72))
		sky_material.set_shader_parameter("cloud_strength", 0.72 + day_blend * 0.12)
		sky_material.set_shader_parameter("stars_strength", 1.0 - day_blend)
		sky_material.set_shader_parameter("sun_strength", clampf(day_blend + maxf(sunset_amount, dawn_amount) * 0.55, 0.0, 1.0))
		sky_material.set_shader_parameter("sun_direction", Vector3(cos(angle), maxf(sin(angle), 0.04), sin(angle * 0.63)).normalized())
	if is_instance_valid(world_environment_resource):
		world_environment_resource.ambient_light_energy = 0.34 + day_blend * 0.62
		world_environment_resource.fog_light_color = Color(0.20, 0.18, 0.38).lerp(Color(0.62, 0.79, 0.91), day_blend).lerp(Color(0.96, 0.48, 0.36), maxf(sunset_amount, dawn_amount) * 0.48)
	sun.light_color = Color(0.48, 0.53, 0.82).lerp(Color(1.0, 0.93, 0.79), day_blend).lerp(Color(1.0, 0.48, 0.29), maxf(sunset_amount, dawn_amount) * 0.55)
	if is_instance_valid(day_label):
		var phase: String = "DAWN"
		if world_time > 0.25 and world_time < 0.48:
			phase = "DAY"
		elif world_time >= 0.48 and world_time < 0.62:
			phase = "DUSK"
		elif world_time >= 0.62:
			phase = "NIGHT"
		var phase_text: String = "DAY %02d  •  %s" % [world_day, phase]
		if day_label.text != phase_text:
			day_label.text = phase_text
			if phase != last_day_phase:
				last_day_phase = phase
				day_label.modulate = Color(1.0, 0.83, 0.56, 0.72)
				var phase_tween: Tween = create_tween().set_ignore_time_scale(true)
				phase_tween.tween_property(day_label, "modulate", Color.WHITE, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _set_message(text_value: String, seconds: float = 2.5) -> void:
	if is_instance_valid(message_label):
		message_label.text = text_value
		message_seconds = seconds
		message_label.modulate.a = 0.0
		message_label.position.y = 156.0
		if is_instance_valid(message_tween) and message_tween.is_running():
			message_tween.kill()
		message_tween = create_tween().set_parallel(true).set_ignore_time_scale(true)
		message_tween.tween_property(message_label, "modulate:a", 1.0, 0.18)
		message_tween.tween_property(message_label, "position:y", 148.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _save_game() -> void:
	if not is_instance_valid(player):
		return
	var campfires: Array = []
	for point in campfire_positions:
		campfires.append([point.x, point.y, point.z])
	var shelters: Array = []
	for i in range(shelter_positions.size()):
		var point: Vector3 = shelter_positions[i]
		var facing: float = shelter_facings[i] if i < shelter_facings.size() else 0.0
		shelters.append([point.x, point.y, point.z, facing])
	var workbenches: Array = []
	for i in range(workbench_positions.size()):
		var point: Vector3 = workbench_positions[i]
		var facing: float = workbench_facings[i] if i < workbench_facings.size() else 0.0
		workbenches.append([point.x, point.y, point.z, facing])
	var save_position: Vector3 = player.global_position
	if is_instance_valid(tower_system) and bool(tower_system.call("is_inside_tower")):
		save_position = tower_system.call("get_valley_return_position")
	var payload: Dictionary = {
		"version": 10,
		"world_generation_version": WORLD_GENERATION_VERSION,
		"seed": WORLD_SEED,
		"player_position": [save_position.x, save_position.y, save_position.z],
		"inventory": inventory.duplicate(true),
		"equipment": equipment.duplicate(true),
		"mana": mana,
		"survival": {"hunger": hunger, "thirst": thirst, "health": health, "stamina": stamina},
		"world_time": world_time,
		"world_day": world_day,
		"harvested": harvested_ids.duplicate(),
		"campfires": campfires,
		"shelters": shelters,
		"workbenches": workbenches,
		"regrowth_data": regrowth_data.duplicate(true),
		"regrowth_timers": regrowth_timers.duplicate(true),
		"field_quest": {"enemies_defeated": enemies_defeated_total, "resources_gathered": resources_gathered_total, "completed": field_quest_completed},
		"character_attributes": character_attributes.duplicate(true),
		"tower": tower_system.call("serialize_state") if is_instance_valid(tower_system) else {}
	}
	var result: Error = SaveSystem.save_atomic(SAVE_PATH, payload)
	if result == OK:
		_set_message("WORLD SAVED  •  your frontier is safe.", 2.5)
	else:
		_set_message("SAVE FAILED  •  error code %d." % result, 3.0)

func _load_game() -> void:
	var data: Dictionary = SaveSystem.load_with_backup(SAVE_PATH)
	if data.is_empty():
		return
	var version: int = int(data.get("version", 0))
	if version < 1 or version > 10:
		_set_message("A save from another game version was not loaded.", 3.0)
		return
	var saved_inventory: Variant = data.get("inventory", {})
	if saved_inventory is Dictionary:
		for key in saved_inventory:
			inventory[str(key)] = int(saved_inventory[key])
	var saved_equipment: Variant = data.get("equipment", {})
	if saved_equipment is Dictionary:
		for slot_value in equipment.keys():
			var slot_id: String = str(slot_value)
			var item_id: String = str(saved_equipment.get(slot_id, ""))
			if GEAR_DATA.has(item_id) and str(GEAR_DATA[item_id].get("slot", "")) == slot_id:
				equipment[slot_id] = item_id
	mana = clampf(float(data.get("mana", mana)), 0.0, 250.0)
	world_time = fposmod(float(data.get("world_time", world_time)), 1.0)
	world_day = maxi(1, int(data.get("world_day", 1)))
	var saved_quest: Variant = data.get("field_quest", {})
	if saved_quest is Dictionary:
		enemies_defeated_total = maxi(0, int(saved_quest.get("enemies_defeated", 0)))
		resources_gathered_total = maxi(0, int(saved_quest.get("resources_gathered", 0)))
		field_quest_completed = bool(saved_quest.get("completed", false))
	var saved_attributes: Variant = data.get("character_attributes", {})
	if saved_attributes is Dictionary:
		for attribute_id in character_attributes.keys():
			character_attributes[attribute_id] = clampi(int(saved_attributes.get(attribute_id, character_attributes[attribute_id])), 1, 100)
	var survival: Variant = data.get("survival", {})
	if survival is Dictionary:
		hunger = clampf(float(survival.get("hunger", hunger)), 0.0, 100.0)
		thirst = clampf(float(survival.get("thirst", thirst)), 0.0, 100.0)
		health = clampf(float(survival.get("health", health)), 0.0, 100.0)
		stamina = clampf(float(survival.get("stamina", stamina)), 0.0, 100.0)
	var saved_world_version: int = int(data.get("world_generation_version", 1))
	var world_layout_migrated: bool = saved_world_version != WORLD_GENERATION_VERSION
	var pos: Variant = data.get("player_position", [])
	if pos is Array and pos.size() == 3:
		var restored_position: Vector3 = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
		var saved_horizontal: Vector2 = Vector2(restored_position.x, restored_position.z)
		if saved_horizontal.length() > WORLD_RADIUS - 4.0:
			saved_horizontal = saved_horizontal.normalized() * (WORLD_RADIUS - 4.0)
			restored_position.x = saved_horizontal.x
			restored_position.z = saved_horizontal.y
		var terrain_height: float = _height_at(restored_position.x, restored_position.z)
		# Old saves can contain a position recorded after a fall-through. Never
		# restore the player below the current collision surface.
		if world_layout_migrated or restored_position.y < terrain_height + 0.18:
			restored_position.y = terrain_height + 0.20
		player.global_position = restored_position
		player.velocity = Vector3.ZERO
		_constrain_player_to_world()
	# Resource IDs and regrowth coordinates belong to a particular generated layout.
	# Preserve inventory, survival, buildings and player progress, but regenerate nodes
	# when loading a save made against the previous terrain layout.
	if not world_layout_migrated:
		var saved_regrowth_data: Variant = data.get("regrowth_data", {})
		if saved_regrowth_data is Dictionary:
			regrowth_data = saved_regrowth_data.duplicate(true)
		var saved_regrowth_timers: Variant = data.get("regrowth_timers", {})
		if saved_regrowth_timers is Dictionary:
			regrowth_timers = saved_regrowth_timers.duplicate(true)
		var harvested: Variant = data.get("harvested", [])
		if harvested is Array:
			for value in harvested:
				var world_id: String = str(value)
				harvested_ids.append(world_id)
				if resource_nodes.has(world_id):
					var node: Node = resource_nodes[world_id] as Node
					if is_instance_valid(node):
						node.queue_free()
					resource_nodes.erase(world_id)
				if regrowth_data.has(world_id) and not regrowth_timers.has(world_id):
					var regrowth_entry: Dictionary = regrowth_data[world_id]
					regrowth_timers[world_id] = float(regrowth_entry.get("remaining", _regrowth_duration(str(regrowth_entry.get("type", "")))))
	var saved_fires: Variant = data.get("campfires", [])
	if saved_fires is Array:
		for coords in saved_fires:
			if coords is Array and coords.size() == 3:
				var point: Vector3 = Vector3(float(coords[0]), float(coords[1]), float(coords[2]))
				if world_layout_migrated:
					point.y = _height_at(point.x, point.z)
				campfire_positions.append(point)
				_create_campfire(point)
	var saved_shelters: Variant = data.get("shelters", [])
	if saved_shelters is Array:
		for coords in saved_shelters:
			if coords is Array and coords.size() >= 3:
				var point: Vector3 = Vector3(float(coords[0]), float(coords[1]), float(coords[2]))
				if world_layout_migrated:
					point.y = _height_at(point.x, point.z)
				var facing: float = float(coords[3]) if coords.size() >= 4 else 0.0
				shelter_positions.append(point)
				shelter_facings.append(facing)
				_create_shelter(point, facing)
	var saved_workbenches: Variant = data.get("workbenches", [])
	if saved_workbenches is Array:
		for coords in saved_workbenches:
			if coords is Array and coords.size() >= 3:
				var point: Vector3 = Vector3(float(coords[0]), float(coords[1]), float(coords[2]))
				if world_layout_migrated:
					point.y = _height_at(point.x, point.z)
				var facing: float = float(coords[3]) if coords.size() >= 4 else 0.0
				workbench_positions.append(point)
				workbench_facings.append(facing)
				_create_workbench(point, facing)
	if is_instance_valid(tower_system):
		var saved_tower: Variant = data.get("tower", {})
		if saved_tower is Dictionary:
			tower_system.call("load_state", saved_tower)
	if world_layout_migrated:
		_set_message("VALLEY RENEWED  •  your camp and progress are preserved.", 4.0)
	else:
		_set_message("WELCOME BACK  •  your valley remembers.", 3.0)

func _character_snapshot() -> Dictionary:
	return {
		"inventory": inventory.duplicate(true),
		"equipment": equipment.duplicate(true),
		"attributes": character_attributes.duplicate(true),
		"bars": {"health":health,"health_max":max_health,"stamina":stamina,"stamina_max":max_stamina,"mana":mana,"mana_max":max_mana,"hunger":hunger,"hunger_max":100.0,"thirst":thirst,"thirst_max":100.0},
		"cooldowns": ability_cooldowns.duplicate(true)
	}

func _equip_item(item_id: String) -> void:
	var recipe: Dictionary = GEAR_DATA.get(item_id, {})
	if recipe.is_empty() or int(inventory.get(item_id, 0)) < 1:
		return
	var slot_id: String = str(recipe.get("slot", ""))
	var previous: String = str(equipment.get(slot_id, ""))
	_consume_item(item_id, 1)
	if previous != "":
		_add_item(previous, 1)
	equipment[slot_id] = item_id
	_recalculate_character_stats()
	_update_inventory_text()
	_set_message("EQUIPPED  •  %s" % item_id.replace("_", " ").to_upper(), 2.0)
	_save_game()

func _unequip_slot(slot_id: String) -> void:
	var previous: String = str(equipment.get(slot_id, ""))
	if previous == "":
		return
	equipment[slot_id] = ""
	_add_item(previous, 1)
	_recalculate_character_stats()
	_update_inventory_text()
	_set_message("UNEQUIPPED  •  returned to your pack.", 2.0)
	_save_game()

func _use_inventory_item(item_id: String) -> void:
	if item_id == "berries":
		_eat_berries()
	elif item_id == "torch":
		_set_torch_enabled(not is_instance_valid(torch_light) or not torch_light.visible)
	_update_inventory_text()

func _activate_ability(ability_id: String) -> void:
	if float(ability_cooldowns.get(ability_id, 0.0)) > 0.0:
		return
	var costs: Dictionary = {"mend":30.0,"dash":20.0,"fortify":25.0,"forager":20.0,"emberlight":15.0,"watersense":15.0}
	var cost: float = float(costs.get(ability_id, 999.0))
	if mana < cost:
		_set_message("Not enough mana. Recover before using this ability.", 2.0)
		return
	var cooldown: float = 12.0
	match ability_id:
		"mend":
			if health >= max_health:
				_set_message("Your health is already full.", 1.8)
				return
			health = minf(max_health, health + 35.0 + float(character_attributes.get("intelligence",10)))
			cooldown = 18.0
			_set_message("MEND  •  wounds knit beneath a green glow.", 2.0)
		"dash":
			ability_buffs["dash"] = 2.4
			cooldown = 10.0
			_set_message("DASH  •  a burst of frontier speed.", 1.8)
		"fortify":
			ability_buffs["fortify"] = 18.0
			cooldown = 28.0
			_set_message("FORTIFY  •  survival attrition reduced for 18 seconds.", 2.0)
		"forager":
			ability_buffs["forager"] = 25.0
			cooldown = 30.0
			_set_message("FORAGER'S FOCUS  •  gather one extra resource while active.", 2.0)
		"emberlight":
			if not is_instance_valid(ability_light):
				ability_light = OmniLight3D.new()
				ability_light.name = "EmberlightAbility"
				ability_light.light_color = Color(1.0,0.55,0.20)
				ability_light.light_energy = 1.8
				ability_light.omni_range = 10.0
				player.add_child(ability_light)
				ability_light.position = Vector3(0.0,2.2,0.0)
				ability_light.visible = true
			ability_buffs["emberlight"] = 20.0
			cooldown = 24.0
			_set_message("EMBERLIGHT  •  a guiding flame surrounds you.", 2.0)
		"watersense":
			if _is_near_water():
				thirst = minf(100.0, thirst + 28.0)
				_set_message("WATER SENSE  •  fresh river water gathered.", 2.0)
			else:
				_set_message("WATER SENSE  •  follow the river's blue shimmer.", 2.0)
			cooldown = 20.0
		_:
			return
	mana = maxf(0.0, mana - cost)
	ability_cooldowns[ability_id] = cooldown
	_update_inventory_text()
	_save_game()

func _craft_gear(item_id: String) -> void:
	var recipe: Dictionary = GEAR_DATA.get(item_id, {})
	if recipe.is_empty():
		return
	var slot_id: String = str(recipe.get("slot", ""))
	if int(inventory.get(item_id, 0)) > 0 or str(equipment.get(slot_id, "")) == item_id:
		_set_message("You already own this piece of gear.", 2.0)
		return
	if not _is_near_workbench():
		_set_message("Gear crafting requires a nearby workbench.", 2.2)
		return
	var costs: Dictionary = recipe.get("cost", {})
	for resource_id in costs:
		if int(inventory.get(str(resource_id), 0)) < int(costs[resource_id]):
			_set_message("Missing materials for this gear.", 2.0)
			return
	for resource_id in costs:
		_consume_item(str(resource_id), int(costs[resource_id]))
	_add_item(item_id, 1)
	_set_message("CRAFTED  •  %s is ready to equip." % item_id.replace("_", " ").to_upper(), 2.5)
	_update_inventory_text()
	_save_game()

func _recalculate_character_stats() -> void:
	character_attributes = {"strength":10,"dexterity":10,"intelligence":10,"vitality":10}
	for slot_value in equipment.keys():
		var gear: Dictionary = GEAR_DATA.get(str(equipment[slot_value]), {})
		var modifiers: Dictionary = gear.get("stats", {})
		for stat_id in modifiers:
			character_attributes[stat_id] = int(character_attributes.get(stat_id,10)) + int(modifiers[stat_id])
	max_health = 100.0 + float(character_attributes.get("vitality",10)-10) * 3.0
	max_stamina = 100.0 + float(character_attributes.get("dexterity",10)-10) * 2.0
	max_mana = 60.0 + float(character_attributes.get("intelligence",10)) * 5.0
	move_speed = 5.2 + float(character_attributes.get("dexterity",10)-10) * 0.025
	health = clampf(health,0.0,max_health)
	stamina = clampf(stamina,0.0,max_stamina)
	mana = clampf(mana,0.0,max_mana)

func _update_ability_timers(delta: float) -> void:
	for id in ability_cooldowns:
		ability_cooldowns[id] = maxf(0.0,float(ability_cooldowns[id])-delta)
	for id in ability_buffs:
		ability_buffs[id] = maxf(0.0,float(ability_buffs[id])-delta)
	if float(ability_buffs.get("emberlight",0.0)) <= 0.0 and is_instance_valid(ability_light):
		ability_light.visible = false
	if is_instance_valid(character_screen) and is_inventory_open:
		character_screen.call("refresh", _character_snapshot())

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if is_instance_valid(player):
			_save_game()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if is_inventory_open:
			_toggle_inventory()
		elif is_instance_valid(player):
			_save_game()