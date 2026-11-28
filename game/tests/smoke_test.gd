extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		push_error("MAIN_SCENE_MISSING")
		quit(1)
		return
	var game: Node = packed.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	await process_frame
	var failures: Array[String] = []
	if game.get_node_or_null("World/ValleyTerrain") == null:
		failures.append("terrain was not created")
	if game.get_node_or_null("World/Player") == null:
		failures.append("player was not created")
	if game.get_tree().get_nodes_in_group("harvestable").size() < 60:
		failures.append("resource population is unexpectedly small")
	if game.get_tree().get_nodes_in_group("wildlife").size() < 4:
		failures.append("valley wildlife population is missing")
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
		player.global_position = Vector3(20.0, 2.0, 0.0)
		game.set("thirst", 25.0)
		game.call("_drink_water")
		if float(game.get("thirst")) <= 25.0:
			failures.append("river drinking did not restore thirst")
		game.call("_add_item", "wood", 12)
		game.call("_add_item", "fiber", 8)
		game.call("_build_shelter")
		if game.get("shelter_positions").size() != 1:
			failures.append("field shelter construction failed")
	else:
		failures.append("inventory API missing")
	game.call("_save_game")
	if not FileAccess.file_exists("user://luo_craft_save.json"):
		failures.append("save file was not written")
	var save_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://luo_craft_save.json"))
	if not save_data is Dictionary or int(save_data.get("version", 0)) != 2:
		failures.append("version 2 save data was not written")
	if failures.is_empty():
		print("LUO_CRAFT_SMOKE_OK")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
