extends SceneTree

# Generates metadata/godot_classdb_api.json from the pinned Godot binary's public ClassDB
# reflection API. Run with:
#   <godot> --headless --path <temp-project> --script res://dump_classdb.gd -- \
#       --out <absolute path> --commit <sha> --version <version>


func _initialize() -> void:
	var out_path := ""
	var commit := ""
	var version := ""
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		var arg := args[i]
		if arg == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
			i += 2
		elif arg == "--commit" and i + 1 < args.size():
			commit = args[i + 1]
			i += 2
		elif arg == "--version" and i + 1 < args.size():
			version = args[i + 1]
			i += 2
		else:
			i += 1
	if out_path == "" or commit == "" or version == "":
		push_error("dump_classdb.gd requires --out, --commit, and --version")
		quit(2)
		return
	var root := {
		"schema": 1,
		"generator": "conformance/oracle/dump_classdb.gd",
		"godot_commit": commit,
		"godot_version": version,
		"classes": _collect_classes(),
	}
	var file := FileAccess.open(out_path, FileAccess.WRITE)
	if file == null:
		push_error("could not open output path: " + out_path)
		quit(1)
		return
	file.store_string(JSON.stringify(root, "", false) + "\n")
	file.close()
	print("wrote ", out_path, " classes=", root["classes"].size())
	quit()


func _collect_classes() -> Array:
	var names: PackedStringArray = ClassDB.get_class_list()
	names.sort()
	var classes := []
	for cname in names:
		classes.append(_collect_class(cname))
	return classes


func _collect_class(cname: String) -> Dictionary:
	var parent := ""
	if cname != "Object":
		parent = str(ClassDB.get_parent_class(cname))
	var cls := {
		"name": cname,
		"inherits": parent,
		"instantiable": ClassDB.can_instantiate(cname),
	}
	var methods := _collect_methods(cname)
	if methods.size() > 0:
		cls["methods"] = methods
	var properties := _collect_properties(cname)
	if properties.size() > 0:
		cls["properties"] = properties
	var signals := _collect_signals(cname)
	if signals.size() > 0:
		cls["signals"] = signals
	var enums := _collect_enums(cname)
	if enums.size() > 0:
		cls["enums"] = enums
	var constants := _collect_constants(cname)
	if constants.size() > 0:
		cls["constants"] = constants
	return cls


func _collect_methods(cname: String) -> Array:
	var raw: Array = ClassDB.class_get_method_list(cname, true)
	var filtered := []
	for m in raw:
		var mname := str(m.get("name", ""))
		if mname.begins_with("_"):
			continue
		var ret: Dictionary = m.get("return", {})
		var entry := {
			"name": mname,
			"flags": int(m.get("flags", 0)),
			"return": _type_ref(ret.get("type", 0), ret.get("class_name", "")),
		}
		var args := []
		for a in m.get("args", []):
			args.append(_argument(a))
		if args.size() > 0:
			entry["args"] = args
		var defaults := []
		for d in m.get("default_args", []):
			defaults.append(var_to_str(d))
		if defaults.size() > 0:
			entry["default_args"] = defaults
		filtered.append(entry)
	filtered.sort_custom(func(a, b): return str(a["name"]) < str(b["name"]))
	return filtered


func _collect_properties(cname: String) -> Array:
	var raw: Array = ClassDB.class_get_property_list(cname, true)
	var filtered := []
	for p in raw:
		var pname := str(p.get("name", ""))
		var usage := int(p.get("usage", 0))
		if usage & 64 or usage & 128 or usage & 256:
			continue
		if pname.begins_with("_") or pname.contains("/"):
			continue
		var entry := _type_ref(p.get("type", 0), p.get("class_name", ""))
		entry["name"] = pname
		entry["getter"] = str(ClassDB.class_get_property_getter(cname, pname))
		entry["setter"] = str(ClassDB.class_get_property_setter(cname, pname))
		entry["default"] = var_to_str(ClassDB.class_get_property_default_value(cname, pname))
		filtered.append(entry)
	filtered.sort_custom(func(a, b): return str(a["name"]) < str(b["name"]))
	return filtered


func _collect_signals(cname: String) -> Array:
	var raw: Array = ClassDB.class_get_signal_list(cname, true)
	var filtered := []
	for s in raw:
		var sname := str(s.get("name", ""))
		if sname.begins_with("_"):
			continue
		var entry := {"name": sname}
		var args := []
		for a in s.get("args", []):
			args.append(_argument(a))
		if args.size() > 0:
			entry["args"] = args
		filtered.append(entry)
	filtered.sort_custom(func(a, b): return str(a["name"]) < str(b["name"]))
	return filtered


func _collect_enums(cname: String) -> Array:
	var names: PackedStringArray = ClassDB.class_get_enum_list(cname, true)
	names.sort()
	var enums := []
	for ename in names:
		var values := []
		var constants: PackedStringArray = ClassDB.class_get_enum_constants(cname, ename, true)
		constants.sort()
		for ec in constants:
			values.append({
				"name": str(ec),
				"value": int(ClassDB.class_get_integer_constant(cname, ec)),
			})
		enums.append({
			"name": str(ename),
			"is_bitfield": ClassDB.is_class_enum_bitfield(cname, ename, true),
			"values": values,
		})
	return enums


func _collect_constants(cname: String) -> Array:
	var names: PackedStringArray = ClassDB.class_get_integer_constant_list(cname, true)
	names.sort()
	var constants := []
	for constant_name in names:
		if str(ClassDB.class_get_integer_constant_enum(cname, constant_name, true)) != "":
			continue
		constants.append({
			"name": str(constant_name),
			"value": int(ClassDB.class_get_integer_constant(cname, constant_name)),
		})
	return constants


func _argument(a: Dictionary) -> Dictionary:
	var entry := _type_ref(a.get("type", 0), a.get("class_name", ""))
	entry["name"] = str(a.get("name", ""))
	return entry


func _type_ref(type_id, class_name_value) -> Dictionary:
	return {
		"type": int(type_id),
		"class_name": str(class_name_value),
	}
