extends Node

func _ready():
	var node = Node.new()
	var methods = []
	for entry in node.get_method_list():
		methods.append(str(entry["name"]))
	print("node methods ", methods)
	var signals = []
	for entry in node.get_signal_list():
		signals.append(str(entry["name"]))
	print("node signals ", signals)
	var node2d = Node2D.new()
	var methods2 = []
	for entry in node2d.get_method_list():
		methods2.append(str(entry["name"]))
	print("node2d methods ", methods2)
	var props = []
	for entry in node.get_property_list():
		var prop_name = str(entry["name"])
		if prop_name == "name" or prop_name == "unique_name_in_owner" or prop_name == "scene_file_path" or prop_name == "owner" or prop_name == "process_mode" or prop_name == "process_priority" or prop_name == "process_physics_priority":
			if not props.has(prop_name):
				props.append(prop_name)
	print("node props ", props)
