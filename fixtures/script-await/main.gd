extends Node

func _ready():
	print("scene ready")
	var deferred_cb = func(): print("deferred frame")
	deferred_cb.call_deferred()
	await get_tree().process_frame
	print("scene process")
	await get_tree().physics_frame
	print("scene physics")
	await get_tree().process_frame
	print("scene done")
