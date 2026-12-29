extends Node

func run() -> void:
	var dep_pre = preload("../dep.gd")
	var by_uid = load("uid://bdep")
	print("relative ", by_uid.get_instance_base_type(), " ", by_uid == dep_pre)
	var res = load("res://scripts/../res_script.gd")
	print("dotdot_res ", res.get_class(), " ", res.get_instance_base_type())
