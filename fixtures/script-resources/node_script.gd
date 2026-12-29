extends Node

func ping() -> String:
	return "pong"

func _ready() -> void:
	print("node_ready ", ping())
