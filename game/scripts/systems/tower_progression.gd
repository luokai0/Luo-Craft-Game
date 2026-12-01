extends RefCounted
class_name TowerProgression

const MAX_FLOORS: int = 100
const THEMES: Array[Dictionary] = [
	{"id": "verdant_awakening", "name": "Verdant Awakening", "first_floor": 1, "last_floor": 10, "palette": [Color(0.22, 0.66, 0.39), Color(0.66, 0.88, 0.48), Color(0.13, 0.38, 0.31)], "accent": Color(0.38, 1.0, 0.66), "sky": Color(0.52, 0.82, 0.94), "boss": "Thornheart Guardian"},
	{"id": "frostbound_crown", "name": "Frostbound Crown", "first_floor": 11, "last_floor": 20, "palette": [Color(0.48, 0.75, 0.91), Color(0.82, 0.94, 1.0), Color(0.24, 0.42, 0.66)], "accent": Color(0.48, 0.91, 1.0), "sky": Color(0.46, 0.66, 0.88), "boss": "Glacier Wyrm"},
	{"id": "emberfall", "name": "Emberfall", "first_floor": 21, "last_floor": 30, "palette": [Color(0.76, 0.27, 0.15), Color(1.0, 0.57, 0.19), Color(0.34, 0.12, 0.16)], "accent": Color(1.0, 0.36, 0.12), "sky": Color(0.72, 0.31, 0.24), "boss": "Ashen Colossus"},
	{"id": "drowned_kingdom", "name": "Drowned Kingdom", "first_floor": 31, "last_floor": 40, "palette": [Color(0.12, 0.43, 0.55), Color(0.24, 0.76, 0.77), Color(0.13, 0.25, 0.43)], "accent": Color(0.25, 0.94, 0.92), "sky": Color(0.35, 0.67, 0.77), "boss": "Abyssal Regent"},
	{"id": "stormglass_peaks", "name": "Stormglass Peaks", "first_floor": 41, "last_floor": 50, "palette": [Color(0.34, 0.39, 0.66), Color(0.61, 0.72, 0.94), Color(0.20, 0.24, 0.43)], "accent": Color(0.61, 0.78, 1.0), "sky": Color(0.42, 0.53, 0.77), "boss": "Tempest Roc"},
	{"id": "hollowwood", "name": "Hollowwood", "first_floor": 51, "last_floor": 60, "palette": [Color(0.23, 0.35, 0.25), Color(0.49, 0.58, 0.31), Color(0.18, 0.19, 0.27)], "accent": Color(0.73, 0.91, 0.32), "sky": Color(0.35, 0.43, 0.38), "boss": "The Rootbound King"},
	{"id": "astral_desert", "name": "Astral Desert", "first_floor": 61, "last_floor": 70, "palette": [Color(0.68, 0.48, 0.31), Color(0.95, 0.76, 0.42), Color(0.34, 0.24, 0.45)], "accent": Color(1.0, 0.78, 0.39), "sky": Color(0.55, 0.42, 0.72), "boss": "Suncrowned Sphinx"},
	{"id": "shattered_citadel", "name": "Shattered Citadel", "first_floor": 71, "last_floor": 80, "palette": [Color(0.39, 0.39, 0.51), Color(0.72, 0.66, 0.58), Color(0.20, 0.22, 0.31)], "accent": Color(0.95, 0.73, 0.42), "sky": Color(0.49, 0.48, 0.62), "boss": "The Iron Sovereign"},
	{"id": "eclipse_realm", "name": "Eclipse Realm", "first_floor": 81, "last_floor": 90, "palette": [Color(0.19, 0.15, 0.38), Color(0.47, 0.25, 0.66), Color(0.09, 0.08, 0.20)], "accent": Color(0.81, 0.42, 1.0), "sky": Color(0.19, 0.14, 0.36), "boss": "Eclipse Seraph"},
	{"id": "celestial_throne", "name": "Celestial Throne", "first_floor": 91, "last_floor": 100, "palette": [Color(0.48, 0.39, 0.73), Color(0.91, 0.82, 0.64), Color(0.18, 0.17, 0.39)], "accent": Color(1.0, 0.87, 0.58), "sky": Color(0.38, 0.37, 0.68), "boss": "The Astral Monarch"}
]

func get_max_floors() -> int:
	return MAX_FLOORS

func validate_floor(floor: int) -> bool:
	return floor >= 1 and floor <= MAX_FLOORS

func can_enter_floor(floor: int, highest_unlocked: int) -> bool:
	return validate_floor(floor) and highest_unlocked >= 1 and floor <= clampi(highest_unlocked, 1, MAX_FLOORS)

func floor_theme(floor: int) -> Dictionary:
	if not validate_floor(floor):
		return {}
	var theme_index: int = mini((floor - 1) / 10, THEMES.size() - 1)
	var result: Dictionary = THEMES[theme_index].duplicate(true)
	result["floor"] = floor
	result["milestone"] = floor % 10 == 0
	result["boss_floor"] = floor % 10 == 0
	result["chapter"] = theme_index + 1
	return result

func floor_seed(world_seed: int, floor: int) -> int:
	if not validate_floor(floor):
		return 0
	var generator: RandomNumberGenerator = RandomNumberGenerator.new()
	generator.seed = absi(world_seed) ^ (floor * 73856093) ^ 0x5F3759DF
	var result: int = int(generator.randi())
	return result if result != 0 else 1

func complete_floor(floor: int, highest_unlocked: int, cleared: Array) -> Dictionary:
	var safe_highest: int = clampi(highest_unlocked, 1, MAX_FLOORS)
	var normalized_cleared: Array[int] = []
	for value in cleared:
		var cleared_floor: int = int(value)
		if validate_floor(cleared_floor) and not normalized_cleared.has(cleared_floor):
			normalized_cleared.append(cleared_floor)
	if not can_enter_floor(floor, safe_highest):
		return {"highest_unlocked": safe_highest, "cleared": normalized_cleared, "newly_cleared": false, "valid": false}
	var newly_cleared: bool = not normalized_cleared.has(floor)
	if newly_cleared:
		normalized_cleared.append(floor)
		normalized_cleared.sort()
	var next_floor: int = mini(floor + 1, MAX_FLOORS)
	var updated_highest: int = maxi(safe_highest, next_floor)
	return {"highest_unlocked": updated_highest, "cleared": normalized_cleared, "newly_cleared": newly_cleared, "valid": true}


func floor_reward(floor: int) -> Dictionary:
	if not validate_floor(floor):
		return {}
	if floor == MAX_FLOORS:
		return {"tower_essence": 20, "astral_crown": 1}
	return {"tower_essence": 1 + int(floor / 10)}


func boss_scale_for_floor(floor: int) -> float:
	if not validate_floor(floor) or floor % 10 != 0:
		return 1.0
	if floor == MAX_FLOORS:
		return 1.65
	return 1.38
