extends Node

func _input(event):
	print(name, " input")

func _shortcut_input(event):
	print(name, " shortcut")

func _unhandled_key_input(event):
	print(name, " unhandled_key")

func _unhandled_input(event):
	print(name, " unhandled")
