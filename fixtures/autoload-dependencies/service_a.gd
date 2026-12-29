extends "res://base.gd"

func _enter_tree() -> void:
	print("service a enter ", ServiceB.answer())

func value() -> int:
	return ServiceB.answer() + base_value
