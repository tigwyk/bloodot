extends Node

@onready var unique_ref: Node = %UniqueChild

func _notification(what):
	if what == 18 or what == 24 or what == 20 or what == 10 or what == 27 or what == 13 or what == 17 or what == 16 or what == 11 or what == 1 or what == 19:
		print(name, " notify ", what)

func _enter_tree():
	print(name, " enter")

func _ready():
	print(name, " ready unique ", unique_ref.name)

func _exit_tree():
	print(name, " exit")

func _process(delta):
	print(name, " process")

func _physics_process(delta):
	print(name, " physics")
