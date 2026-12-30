extends SceneTree

# Generates Godot's canonical `.godot/global_script_class_cache.cfg` using Godot's ConfigFile
# serializer. When `res://cache_spec.json` exists its entries are used verbatim; otherwise
# top-level `class_name` scripts in the project are scanned like the editor class cache.

func _init() -> void:
	var entries: Array = []
	var spec_path := "res://cache_spec.json"
	if FileAccess.file_exists(spec_path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(spec_path))
		if parsed is Array:
			for item in parsed:
				if item is Dictionary:
					entries.append(_entry_from_spec(item))
	else:
		var files: Array = []
		_collect_gd("res://", files)
		files.sort()
		for path in files:
			var entry := _scan_script(str(path))
			if not entry.is_empty():
				entries.append(entry)
	var config := ConfigFile.new()
	config.set_value("", "list", entries)
	var output_path := "res://.godot/global_script_class_cache.cfg"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.godot"))
	var saved := config.save(output_path)
	print("BLOODOT_GLOBAL_CLASS_CACHE_SAVED=", saved)
	quit(0 if saved == OK else 1)

func _collect_gd(dir_path: String, out: Array) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for file_name in dir.get_files():
		if file_name.ends_with(".gd"):
			out.append(dir_path.path_join(file_name))
	for sub in dir.get_directories():
		if not sub.begins_with("."):
			_collect_gd(dir_path.path_join(sub), out)

func _scan_script(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var declared_name := ""
	var base := "RefCounted"
	var is_abstract := false
	var is_tool := false
	var pending_abstract := false
	var pending_tool := false
	for raw_line in text.split("\n"):
		var line := raw_line.strip_edges()
		if line == "@abstract" or line.begins_with("@abstract "):
			pending_abstract = true
			continue
		if line == "@tool" or line.begins_with("@tool "):
			pending_tool = true
			continue
		if line.begins_with("class_name "):
			declared_name = line.substr(11).strip_edges().split(" ", false)[0]
			is_abstract = is_abstract or pending_abstract
			is_tool = is_tool or pending_tool
			pending_abstract = false
			pending_tool = false
			continue
		if line.begins_with("extends "):
			is_abstract = is_abstract or pending_abstract
			is_tool = is_tool or pending_tool
			pending_abstract = false
			pending_tool = false
			var base_text := line.substr(8).strip_edges()
			if not base_text.begins_with("\""):
				var parts := base_text.split(" ", false)
				if parts.size() > 0:
					base = parts[0]
			continue
		if line.length() > 0 and not line.begins_with("#"):
			pending_abstract = false
			pending_tool = false
	if declared_name == "":
		return {}
	return {
		"base": StringName(base),
		"class": StringName(declared_name),
		"icon": "",
		"is_abstract": is_abstract,
		"is_tool": is_tool,
		"language": StringName("GDScript"),
		"path": path,
	}

func _entry_from_spec(item: Dictionary) -> Dictionary:
	return {
		"base": StringName(str(item.get("base", "RefCounted"))),
		"class": StringName(str(item.get("class", ""))),
		"icon": str(item.get("icon", "")),
		"is_abstract": bool(item.get("is_abstract", false)),
		"is_tool": bool(item.get("is_tool", false)),
		"language": StringName(str(item.get("language", "GDScript"))),
		"path": str(item.get("path", "")),
	}
