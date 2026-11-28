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
	if game.get_node_or_null("MobileHUD") != null:
		failures.append("HUD should be under the CanvasLayer")
	if game.get_node_or_null("World/Player/CameraPivot/ThirdPersonCamera") == null:
		failures.append("third-person camera is missing")
	if game.has_method("_add_item"):
		game.call("_add_item", "wood", 3)
		if int(game.get("inventory").get("wood", 0)) < 3:
			failures.append("inventory add failed")
	else:
		failures.append("inventory API missing")
	if failures.is_empty():
		print("LUO_CRAFT_SMOKE_OK")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
