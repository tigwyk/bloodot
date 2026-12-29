extends Node

func _notification(what):
	if what == 18 or what == 10 or what == 27 or what == 13 or what == 11 or what == 19 or what == 1 or what == 17 or what == 16:
		print(name, " a notify ", what)

func _enter_tree():
	print(name, " a enter")
	if name == "Victim":
		set_script(load("res://b.gd"))
		print("Victim replaced in enter")

func _ready():
	var node_name = name
	print(node_name, " a ready")
	if node_name == "Clear":
		set_script(null)
		print("Clear cleared in ready")
	if node_name == "Late":
		set_script(load("res://b.gd"))
		print("Late replaced in ready")

func _process(delta):
	print(name, " a process")

func _exit_tree():
	print(name, " a exit")
