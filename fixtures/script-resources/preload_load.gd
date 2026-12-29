extends Node

func run() -> void:
	var dep_pre = preload("res://dep.gd")
	var dep = load("res://dep.gd")
	print("dep ", dep.get_class(), " ", dep_pre == dep, " ", dep.get_instance_base_type())
	var by_uid = load("uid://bdep")
	print("uid ", by_uid == dep_pre, " ", by_uid.get_instance_base_type())
	var inst = dep.new()
	print("new ", inst.value())
	var asset_pre = preload("res://asset.tres")
	var asset = load("res://asset.tres")
	print("asset ", asset_pre.get_class(), " ", asset_pre == asset)
	var scene = load("res://scene_child.tscn")
	print("scene ", scene.get_class())
