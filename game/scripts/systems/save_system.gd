extends RefCounted

static func save_atomic(path: String, data: Dictionary) -> Error:
	var temporary_path: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	if not file.store_string(JSON.stringify(data)):
		file.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_path))
		return ERR_FILE_CANT_WRITE
	file.close()

	var absolute_path: String = ProjectSettings.globalize_path(path)
	var backup_path: String = ProjectSettings.globalize_path(path + ".bak")
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			var remove_error: Error = DirAccess.remove_absolute(backup_path)
			if remove_error != OK:
				return remove_error
		var backup_error: Error = DirAccess.rename_absolute(absolute_path, backup_path)
		if backup_error != OK:
			return backup_error

	var rename_error: Error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary_path), absolute_path)
	if rename_error != OK:
		if FileAccess.file_exists(path + ".bak") and not FileAccess.file_exists(path):
			DirAccess.rename_absolute(backup_path, absolute_path)
		return rename_error
	return OK

static func load_with_backup(path: String) -> Dictionary:
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var parser: JSON = JSON.new()
		var parse_error: Error = parser.parse(FileAccess.get_file_as_string(candidate))
		if parse_error != OK:
			continue
		var parsed: Variant = parser.data
		if not parsed is Dictionary or not parsed.has("version"):
			continue
		var raw_version: Variant = parsed.get("version")
		if not raw_version is int and not raw_version is float:
			continue
		var numeric_version: float = float(raw_version)
		if not is_finite(numeric_version) or numeric_version < 1.0 or numeric_version != floorf(numeric_version):
			continue
		parsed["version"] = int(numeric_version)
		return parsed
	return {}
