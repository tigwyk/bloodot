extends Node

func _notification(what):
	if what == 10 or what == 27 or what == 13 or what == 11 or what == 19 or what == 1 or what == 17 or what == 16:
		print(name, " b notify ", what)

func _enter_tree():
	print(name, " b enter")

func _ready():
	print(name, " b ready")

func _process(delta):
	print(name, " b process")
	if name == "Late":
		queue_free()
		print("Late queued in process")

func _exit_tree():
	print(name, " b exit")
