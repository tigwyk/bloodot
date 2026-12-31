extends Node

func _ready():
	print("packed_ready path=", get_path(), " scene=", scene_file_path)
	get_tree().call_deferred("quit", 0)
	print("packed_deferred_quit")
