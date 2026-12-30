extends Node

const TAG = 3
signal ping(a)

var x = 7

func hello():
	return TAG

func _ready():
	print("const ", Node.PROCESS_MODE_ALWAYS, " ", TAG, " audio ", AudioServer.get_bus_count())
	var a = Node.new()
	print("new ", a.get_class(), " name='", a.name, "' parent_null=", a.get_parent() == null)
	a.name = "A"
	add_child(a)
	print("added ", a.get_path(), " ", a.get_parent() == self)
	var b = Node2D.new()
	b.name = "B"
	b.position = Vector2(10, 20)
	add_child(b)
	print("b ", b.position, " ", b.get_index())
	var c = Node.new()
	c.name = "C"
	b.add_sibling(c)
	print("sibling ", b.get_index(), " ", c.get_index(), " ", c.get_parent() == self)
	move_child(c, 0)
	print("moved ", c.get_index(), " ", c.get_parent() == self, " ", get_child(0) == c, " ", get_child(1) == a)
	var g = Gradient.new()
	print("grad ", g.get_class(), " ", g.offsets.size())
	var ps = load("res://sub.tscn")
	print("ps ", ps.get_class(), " ", ps.can_instantiate())
	var sub = ps.instantiate()
	print("sub ", sub.name, " parent_null=", sub.get_parent() == null, " child=", sub.get_child(0).name, " owner=", sub.get_child(0).get_owner() == sub)
	add_child(sub)
	print("sub added ", sub.get_path(), " childpath=", sub.get_child(0).get_path())
	print("tree root=", get_tree().root.get_class())
	get_tree().set_current_scene(self)
	print("main current=", get_tree().current_scene == self, " get=", get_tree().get_current_scene() == self)
	get_tree().set_current_scene(sub)
	print("sub ignored=", get_tree().current_scene == self, " get=", get_tree().get_current_scene() == self)
	a.add_to_group("g")
	print("group ", get_tree().has_group("g"), " ", get_tree().get_nodes_in_group("g").size(), " ", get_tree().get_first_node_in_group("g") == a)
	a.set_meta("k", 4)
	print("meta ", a.get_meta("k"), " ", a.has_meta("k"))
	x = 9
	var props = []
	for entry in get_property_list():
		var n = str(entry["name"])
		if n == "name" or n == "script" or n == "x" or n == "metadata/k":
			props.append(n)
	print("props ", props)
	var sigs = []
	for entry in get_signal_list():
		var n = str(entry["name"])
		if n == "ping" or n == "ready" or n == "tree_entered":
			sigs.append(n)
	print("signals ", sigs)
	var methods = []
	for entry in get_method_list():
		var n = str(entry["name"])
		if n == "add_child" or n == "remove_child" or n == "get" or n == "hello":
			methods.append(n)
	print("methods ", methods)
	var script = load("res://main.gd")
	var cm = script.get_script_constant_map()
	print("cm ", cm["TAG"])
	var temp = Node.new()
	temp.name = "Temp"
	add_child(temp)
	temp.queue_free()
	print("queued ", temp.is_queued_for_deletion(), " inside=", temp.is_inside_tree(), " child=", has_node("Temp"))
