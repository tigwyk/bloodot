extends Node

func _input(event):
	print(name, " NEW input")

func _shortcut_input(event):
	print(name, " NEW shortcut")

func _unhandled_key_input(event):
	print(name, " NEW unhandled_key")

func _unhandled_input(event):
	print(name, " NEW unhandled")
