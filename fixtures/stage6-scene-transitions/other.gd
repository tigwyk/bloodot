extends Node

func _ready():
	var boot = get_node("/root/Boot")
	print("other_ready path=", get_path(), " reloads=", boot.reloads, " scene=", scene_file_path)
	if boot.reloads == 0:
		boot.reloads += 1
		print("reload=", get_tree().reload_current_scene())
	else:
		var packed = load("res://packed.tscn")
		print("packed=", packed.get_class(), " change_packed=", get_tree().change_scene_to_packed(packed))

func _exit_tree():
	print("other_exit")
