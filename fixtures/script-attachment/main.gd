extends Node

signal ping(a, b)

@export var a: int = 1
var c: int = 3:
	set(v):
		c = v * 10
	get:
		return c
var label: String = "init"

func on_ping(a, b):
	print("ping ", a, " ", b, " ", c, " ", label, " ", get_meta("note"))

func _ready():
	print("ready ", a, " ", c, " ", label, " ", get_meta("note"))
	var selected = []
	for entry in get_property_list():
		var prop_name = str(entry["name"])
		if prop_name == "script" or prop_name == "a" or prop_name == "c" or prop_name == "label" or prop_name.begins_with("metadata/"):
			selected.append(prop_name)
	print("props ", selected)
	ping.emit(2, 3)
