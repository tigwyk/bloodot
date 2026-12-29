extends Node

func _input(event):
	print("Main input ", event.get_class(), " handled=", get_viewport().is_input_handled())
	if event is InputEventKey and event.keycode == 72:
		get_viewport().set_input_as_handled()
