extends Control

func _ready():
	print("Main ready")

func _input(event):
	print("Main input ", event.get_class(), " handled=", get_viewport().is_input_handled())
