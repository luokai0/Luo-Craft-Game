extends RefCounted

const TowerProgressionScript = preload("res://scripts/systems/tower_progression.gd")
const GRID_WIDTH: int = 11
const GRID_DEPTH: int = 11
const SIDE_ROOM_CHANCE: float = 0.34

var progression: RefCounted = TowerProgressionScript.new()

func generate_stage(floor: int, seed_value: int) -> Dictionary:
	if not bool(progression.call("validate_floor", floor)):
		return {}
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value if seed_value != 0 else 1
	var center_x: int = GRID_WIDTH / 2
	var current_x: int = center_x
	var path: Array[Vector2i] = []
	for row in range(GRID_DEPTH - 1, -1, -1):
		var start_cell: Vector2i = Vector2i(current_x, row)
		if path.is_empty() or path[path.size() - 1] != start_cell:
			path.append(start_cell)
		var target_x: int = center_x if row == 0 else clampi(current_x + rng.randi_range(-2, 2), 1, GRID_WIDTH - 2)
		while current_x != target_x:
			current_x += 1 if target_x > current_x else -1
			path.append(Vector2i(current_x, row))
	var walkable: Array[Vector2i] = path.duplicate()
	var path_lookup: Dictionary = {}
	for cell in path:
		path_lookup[cell] = true
	for cell in path:
		if rng.randf() > SIDE_ROOM_CHANCE:
			continue
		var direction: Vector2i = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN][rng.randi_range(0, 3)]
		var branch: Vector2i = cell + direction
		if branch.x <= 0 or branch.x >= GRID_WIDTH - 1 or branch.y <= 0 or branch.y >= GRID_DEPTH - 1:
			continue
		if not path_lookup.has(branch) and not walkable.has(branch):
			walkable.append(branch)
	var obstacles: Array[Vector2i] = []
	for z in range(GRID_DEPTH):
		for x in range(GRID_WIDTH):
			var cell: Vector2i = Vector2i(x, z)
			if not walkable.has(cell):
				obstacles.append(cell)
	var theme: Dictionary = progression.call("floor_theme", floor)
	var objective_index: int = clampi(int(float(path.size()) * 0.72), 1, path.size() - 2)
	return {
		"floor": floor,
		"seed": seed_value,
		"width": GRID_WIDTH,
		"depth": GRID_DEPTH,
		"start": path[0],
		"objective": path[objective_index],
		"exit": path[path.size() - 1],
		"path": path,
		"walkable": walkable,
		"obstacles": obstacles,
		"theme_id": str(theme.get("id", "")),
		"theme_name": str(theme.get("name", "")),
		"palette": theme.get("palette", []),
		"accent": theme.get("accent", Color.WHITE),
		"sky": theme.get("sky", Color.BLACK),
		"milestone": bool(theme.get("milestone", false)),
		"boss_name": str(theme.get("boss", "")) if bool(theme.get("boss_floor", false)) else ""
	}

func is_layout_connected(layout: Dictionary) -> bool:
	if layout.is_empty():
		return false
	var walkable_values: Variant = layout.get("walkable", [])
	if not walkable_values is Array:
		return false
	var walkable_lookup: Dictionary = {}
	for cell_value in walkable_values:
		if not cell_value is Vector2i:
			return false
		walkable_lookup[cell_value] = true
	var start: Variant = layout.get("start")
	var exit: Variant = layout.get("exit")
	if not start is Vector2i or not exit is Vector2i:
		return false
	if not walkable_lookup.has(start) or not walkable_lookup.has(exit):
		return false
	var queue: Array[Vector2i] = [start]
	var visited: Dictionary = {start: true}
	var queue_index: int = 0
	while queue_index < queue.size():
		var current: Vector2i = queue[queue_index]
		queue_index += 1
		for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next_cell: Vector2i = current + direction
			if walkable_lookup.has(next_cell) and not visited.has(next_cell):
				visited[next_cell] = true
				queue.append(next_cell)
	return visited.size() == walkable_lookup.size() and visited.has(exit)
