extends Node

func run() -> void:
	var asset_path := "res://asset.tres"
	var asset = load(asset_path)
	var asset_again = load(asset_path)
	print("asset ", asset.get_class(), " ", asset == asset_again)
	var dep_path := "res://dep.gd"
	var dep = load(dep_path)
	print("dep ", dep.get_class(), " ", dep.get_instance_base_type())
	var by_uid = load("uid://bdep")
	print("uid ", by_uid == dep, " ", by_uid.get_instance_base_type())
	var scene_path := "res://scene_child.tscn"
	var scene = load(scene_path)
	print("scene ", scene.get_class())
