extends Node

func run() -> void:
	var missing = load("res://missing.gd")
	print("missing ", missing == null)
