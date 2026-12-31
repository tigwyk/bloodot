extends Node

func _ready():
	print("main_ready path=", get_path(), " current=", get_tree().current_scene == self)
	print("errors=", get_tree().change_scene_to_file("res://missing.tscn"), ",", get_tree().change_scene_to_file("res://../escape.tscn"), ",", get_tree().change_scene_to_file("/tmp/outside.tscn"), ",", get_tree().change_scene_to_packed(null), ",", get_tree().change_scene_to_packed(PackedScene.new()))

func _exit_tree():
	print("main_exit")

func _process(_delta):
	print("main_process")
	print("change_file=", get_tree().change_scene_to_file("res://other.tscn"))
	print("after in_tree=", is_inside_tree(), " tree_null=", get_tree() == null)
	set_process(false)
