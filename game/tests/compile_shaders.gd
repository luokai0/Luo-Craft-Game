extends SceneTree


func _initialize() -> void:
	var shader_paths: PackedStringArray = _find_shader_paths("res://")
	var failures: Array[String] = []
	for shader_path in shader_paths:
		var shader: Shader = load(shader_path) as Shader
		if shader == null:
			failures.append("Could not load shader: %s" % shader_path)
			continue
		# Shader compilation is lazy. Requesting the uniform list forces the
		# Godot shader compiler to validate the source in the headless renderer.
		print("SHADER_COMPILE_START ", shader_path)
		var uniforms: Array = shader.get_shader_uniform_list()
		print("SHADER_COMPILE_REQUESTED ", shader_path, " uniforms=", uniforms.size())
	if shader_paths.is_empty():
		failures.append("No .gdshader files were found")
	if failures.is_empty():
		print("LUO_CRAFT_SHADERS_OK count=%d" % shader_paths.size())
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _find_shader_paths(directory_path: String) -> PackedStringArray:
	var found: PackedStringArray = []
	var directory: DirAccess = DirAccess.open(directory_path)
	if directory == null:
		return found
	for file_name in directory.get_files():
		if file_name.get_extension() == "gdshader":
			found.append(directory_path.path_join(file_name))
	for child_name in directory.get_directories():
		if child_name.begins_with("."):
			continue
		found.append_array(_find_shader_paths(directory_path.path_join(child_name)))
	return found
