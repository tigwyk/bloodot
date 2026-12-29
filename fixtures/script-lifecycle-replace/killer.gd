extends Node

func _notification(what):
	if what == 1 or what == 11 or what == 19:
		print(name, " killer notify ", what)

func _enter_tree():
	print(name, " killer enter")
	if name == "Killer":
		queue_free()
		print("Killer queued in enter")

func _ready():
	print(name, " killer ready")

func _process(delta):
	print(name, " killer process")

func _exit_tree():
	print(name, " killer exit")
