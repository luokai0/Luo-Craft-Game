extends CharacterBody3D

signal defeated(enemy_id: String)

enum State { PATROL, ALERT, CHASE, WINDUP, RECOVER, DEAD }

const GRAVITY: float = 19.0
const PATROL_SPEED: float = 0.85
const CHASE_SPEED: float = 3.15
const AGGRO_DISTANCE: float = 15.0
const GIVE_UP_DISTANCE: float = 22.0
const ATTACK_DISTANCE: float = 2.25

var enemy_id: String = "duskfang"
var player: CharacterBody3D
var game_controller: Node
var terrain_height: Callable
var health: float = 72.0
var max_health: float = 72.0
var attack_damage: float = 9.0
var state: State = State.PATROL
var state_timer: float = 0.0
var attack_cooldown: float = 0.0
var perception_timer: float = 0.0
var lost_target_timer: float = 0.0
var wander_timer: float = 0.0
var wander_direction: Vector3 = Vector3.FORWARD
var animation_clock: float = 0.0
var hit_reaction_timer: float = 0.0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var body_visual: MeshInstance3D
var head_pivot: Node3D
var tail_pivot: Node3D
var eye_material: StandardMaterial3D
var leg_pivots: Array[Node3D] = []


func configure(target: CharacterBody3D, controller: Node, height_provider: Callable, id: String) -> void:
	player = target
	game_controller = controller
	terrain_height = height_provider
	enemy_id = id
	rng.seed = hash(id)
	set_meta("enemy_id", enemy_id)


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	floor_max_angle = deg_to_rad(48.0)
	floor_snap_length = 0.32
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.name = "DuskfangCollision"
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.43
	capsule.height = 1.72
	collision.shape = capsule
	collision.position.y = 0.86
	add_child(collision)
	_build_visual()
	wander_direction = Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized()
	wander_timer = rng.randf_range(2.0, 4.0)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	perception_timer -= delta
	if perception_timer <= 0.0:
		perception_timer = 0.20
		_update_perception()
	match state:
		State.PATROL:
			_update_patrol(delta)
		State.ALERT:
			_update_alert(delta)
		State.CHASE:
			_update_chase(delta)
		State.WINDUP:
			_update_windup(delta)
		State.RECOVER:
			_update_recover(delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.18
	move_and_slide()
	hit_reaction_timer = maxf(0.0, hit_reaction_timer - delta)
	_update_animation(delta)


func _update_perception() -> void:
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	var offset: Vector3 = player.global_position - global_position
	var distance_squared: float = Vector2(offset.x, offset.z).length_squared()
	if state == State.PATROL and distance_squared <= AGGRO_DISTANCE * AGGRO_DISTANCE:
		lost_target_timer = 0.0
		_change_state(State.ALERT, 0.38)
	elif state == State.ALERT or state == State.CHASE or state == State.WINDUP or state == State.RECOVER:
		if distance_squared > GIVE_UP_DISTANCE * GIVE_UP_DISTANCE:
			lost_target_timer += 0.20
			if lost_target_timer >= 2.6:
				_change_state(State.PATROL, 0.0)
		else:
			lost_target_timer = 0.0


func _update_patrol(delta: float) -> void:
	wander_timer -= delta
	if wander_timer <= 0.0:
		wander_direction = Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized()
		wander_timer = rng.randf_range(2.4, 4.8)
	_move_direction(wander_direction, PATROL_SPEED, delta)


func _update_alert(delta: float) -> void:
	_stop_horizontal(delta)
	_face_player(delta)
	state_timer -= delta
	if state_timer <= 0.0:
		_change_state(State.CHASE, 0.0)


func _update_chase(delta: float) -> void:
	if not is_instance_valid(player):
		_change_state(State.PATROL, 0.0)
		return
	var offset: Vector3 = player.global_position - global_position
	var distance: float = Vector2(offset.x, offset.z).length()
	if distance <= ATTACK_DISTANCE and attack_cooldown <= 0.0:
		_change_state(State.WINDUP, 0.62)
		_stop_horizontal(delta)
		return
	_move_direction(Vector3(offset.x, 0.0, offset.z).normalized(), CHASE_SPEED, delta)


func _update_windup(delta: float) -> void:
	_stop_horizontal(delta)
	_face_player(delta)
	state_timer -= delta
	if state_timer <= 0.0:
		if is_instance_valid(player):
			var offset: Vector3 = player.global_position - global_position
			if Vector2(offset.x, offset.z).length() <= 2.85 and game_controller.has_method("receive_enemy_damage"):
				game_controller.call("receive_enemy_damage", attack_damage, self)
		attack_cooldown = 2.25
		_change_state(State.RECOVER, 0.55)


func _update_recover(delta: float) -> void:
	_stop_horizontal(delta)
	state_timer -= delta
	if state_timer <= 0.0:
		_change_state(State.CHASE, 0.0)


func _move_direction(direction: Vector3, speed: float, delta: float) -> void:
	if direction.length_squared() < 0.0001:
		_stop_horizontal(delta)
		return
	var target_velocity: Vector3 = direction.normalized() * speed
	velocity.x = move_toward(velocity.x, target_velocity.x, 11.0 * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, 11.0 * delta)
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-8.0 * delta))


func _stop_horizontal(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)


func _face_player(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var offset: Vector3 = player.global_position - global_position
	rotation.y = lerp_angle(rotation.y, atan2(-offset.x, -offset.z), 1.0 - exp(-9.0 * delta))


func _change_state(next_state: State, duration: float) -> void:
	state = next_state
	state_timer = duration


func take_damage(amount: float, _source: Node3D) -> bool:
	if state == State.DEAD or amount <= 0.0:
		return false
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		_die()
	else:
		_change_state(State.CHASE, 0.0)
	return true


func apply_hit_reaction(attacker_position: Vector3, combo_step: int) -> void:
	if state == State.DEAD:
		return
	var away: Vector3 = global_position - attacker_position
	away.y = 0.0
	if away.length_squared() > 0.001:
		away = away.normalized()
		velocity.x = away.x * (2.2 + float(combo_step) * 0.65)
		velocity.z = away.z * (2.2 + float(combo_step) * 0.65)
	hit_reaction_timer = 0.16
	_change_state(State.RECOVER, 0.16)


func _die() -> void:
	_change_state(State.DEAD, 0.0)
	velocity = Vector3.ZERO
	for child in get_children():
		if child is CollisionShape3D:
			(child as CollisionShape3D).set_deferred("disabled", true)
	defeated.emit(enemy_id)
	var death_tween: Tween = create_tween()
	death_tween.tween_property(body_visual, "scale", Vector3(0.05, 0.05, 0.05), 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	death_tween.tween_callback(queue_free)


func _update_animation(delta: float) -> void:
	animation_clock += delta * (7.0 if Vector2(velocity.x, velocity.z).length() > 0.2 else 2.0)
	var moving: bool = Vector2(velocity.x, velocity.z).length() > 0.2
	if is_instance_valid(body_visual):
		body_visual.position.y = 0.82 + (absf(sin(animation_clock)) * 0.055 if moving else sin(animation_clock) * 0.018)
		body_visual.rotation.z = clampf(-velocity.x * 0.035, -0.12, 0.12)
		var body_material: StandardMaterial3D = body_visual.material_override as StandardMaterial3D
		if body_material != null:
			body_material.albedo_color = Color(0.42, 0.30, 0.58) if hit_reaction_timer > 0.0 else Color(0.12, 0.105, 0.22)
	if is_instance_valid(head_pivot):
		var telegraph: float = 1.0 if state == State.WINDUP else 0.0
		head_pivot.rotation.x = lerpf(head_pivot.rotation.x, -0.30 * telegraph + sin(animation_clock * 0.42) * 0.025, 1.0 - exp(-8.0 * delta))
	if is_instance_valid(tail_pivot):
		tail_pivot.rotation.x = sin(animation_clock * 0.7) * 0.10
		tail_pivot.rotation.z = sin(animation_clock * 1.2) * 0.16
	if eye_material != null:
		eye_material.emission_energy_multiplier = 1.45 if state == State.WINDUP else 0.42
	for i in range(leg_pivots.size()):
		leg_pivots[i].rotation.x = sin(animation_clock + (PI if i % 2 == 0 else 0.0)) * (0.34 if moving else 0.035)


func _build_visual() -> void:
	var fur: StandardMaterial3D = _make_material(Color(0.12, 0.105, 0.22), 0.88)
	var dark_fur: StandardMaterial3D = _make_material(Color(0.055, 0.045, 0.12), 0.78)
	var belly: StandardMaterial3D = _make_material(Color(0.43, 0.37, 0.53), 0.94)
	var horn: StandardMaterial3D = _make_material(Color(0.68, 0.72, 0.88), 0.32)
	eye_material = _make_material(Color(0.18, 0.88, 1.0), 0.20)
	eye_material.emission_enabled = true
	eye_material.emission = Color(0.06, 0.72, 1.0)
	eye_material.emission_energy_multiplier = 0.42
	body_visual = _add_mesh(self, "DuskfangBody", _sphere(0.58, 1.18), fur, Vector3(0.0, 0.82, 0.0), Vector3(1.05, 0.76, 1.38))
	_add_outline(body_visual)
	var chest: MeshInstance3D = _add_mesh(self, "MoonlitChest", _sphere(0.42, 0.76), belly, Vector3(0.0, 0.78, -0.34), Vector3(0.86, 0.72, 0.82))
	var head: Node3D = Node3D.new()
	head.name = "DuskfangHeadPivot"
	head.position = Vector3(0.0, 1.22, -0.63)
	add_child(head)
	head_pivot = head
	var skull: MeshInstance3D = _add_mesh(head, "DuskfangSkull", _sphere(0.39, 0.72), fur, Vector3(0.0, 0.06, -0.05), Vector3(1.05, 0.92, 1.0))
	_add_outline(skull)
	_add_mesh(head, "Muzzle", _sphere(0.22, 0.32), belly, Vector3(0.0, -0.09, -0.34), Vector3(1.1, 0.72, 1.0))
	for side in [-1.0, 1.0]:
		_add_mesh(head, "Eye_%s" % str(side), _sphere(0.075, 0.12), eye_material, Vector3(side * 0.18, 0.10, -0.36), Vector3(1.0, 1.05, 0.55))
		var horn_mesh: CylinderMesh = CylinderMesh.new()
		horn_mesh.top_radius = 0.006
		horn_mesh.bottom_radius = 0.10
		horn_mesh.height = 0.38
		horn_mesh.radial_segments = 6
		var horn_pivot: Node3D = Node3D.new()
		horn_pivot.name = "MoonHornPivot_%s" % str(side)
		horn_pivot.position = Vector3(side * 0.22, 0.38, 0.0)
		horn_pivot.rotation_degrees = Vector3(-18.0, 0.0, side * 24.0)
		head.add_child(horn_pivot)
		_add_mesh(horn_pivot, "MoonHorn_%s" % str(side), horn_mesh, horn, Vector3.ZERO, Vector3.ONE)
	tail_pivot = Node3D.new()
	tail_pivot.name = "TailPivot"
	tail_pivot.position = Vector3(0.0, 1.02, 0.60)
	add_child(tail_pivot)
	_add_mesh(tail_pivot, "DuskfangTail", _sphere(0.22, 1.15), dark_fur, Vector3(0.0, 0.0, 0.36), Vector3(0.75, 0.78, 2.2))
	for side in [-1.0, 1.0]:
		var ear: MeshInstance3D = _add_mesh(head, "Ear_%s" % str(side), _sphere(0.13, 0.44), dark_fur, Vector3(side * 0.28, 0.30, 0.02), Vector3(0.72, 1.0, 0.70))
		_add_outline(ear)
	for i in range(4):
		var leg_pivot: Node3D = Node3D.new()
		leg_pivot.name = "LegPivot_%d" % i
		leg_pivot.position = Vector3(-0.31 if i % 2 == 0 else 0.31, 0.57, -0.42 if i < 2 else 0.42)
		add_child(leg_pivot)
		var leg: MeshInstance3D = _add_mesh(leg_pivot, "Leg", _capsule(0.13, 0.62), dark_fur, Vector3(0.0, -0.29, 0.0), Vector3.ONE)
		_add_mesh(leg_pivot, "Paw", _sphere(0.14, 0.20), horn, Vector3(0.0, -0.57, -0.04), Vector3(1.0, 0.65, 1.15))
		leg_pivots.append(leg_pivot)


func _add_outline(source: MeshInstance3D) -> void:
	var outline_material: ShaderMaterial = ShaderMaterial.new()
	outline_material.shader = load("res://shaders/anime_outline.gdshader") as Shader
	var outline: MeshInstance3D = MeshInstance3D.new()
	outline.name = "AnimeInkOutline"
	outline.mesh = source.mesh
	outline.material_override = outline_material
	outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	source.add_child(outline)


func _add_mesh(parent: Node3D, mesh_name: String, mesh: Mesh, material: Material, mesh_position: Vector3, mesh_scale: Vector3) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = mesh_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = mesh_position
	instance.scale = mesh_scale
	parent.add_child(instance)
	return instance


func _sphere(radius: float, height: float) -> SphereMesh:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 6
	return mesh


func _capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh: CapsuleMesh = CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	return mesh


func _make_material(color: Color, roughness: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
