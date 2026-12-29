extends Node

func _input(event):
	if event is InputEventKey and event.keycode == 75:
		print("Killer mutating")
		get_node("../Victim").free()
		get_node("../ClearMe").set_script(null)
		get_node("../ReplaceMe").set_script(load("res://replacement.gd"))
		get_node("../DisableInEvent").set_process_input(false)
