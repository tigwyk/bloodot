extends Node

func _enter_tree():
	print("main enter")
	await ready
	print("main await ready resumed")

func _ready():
	print("main ready")
	$Child.queue_free()
	await $Child.tree_exited
	print("main saw child exit")
