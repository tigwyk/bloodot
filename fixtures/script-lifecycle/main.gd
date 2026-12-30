extends "res://base.gd"

@onready var unique_child: Node = %UniqueChild

func _notification(what):
	if what == 18 or what == 24 or what == 20 or what == 10 or what == 27 or what == 13 or what == 17 or what == 16 or what == 11 or what == 1 or what == 19:
		print(name, " notify ", what)

func _enter_tree():
	print("main enter base_null ", base_child == null, " flags ", is_processing(), " ", is_physics_processing())

func _ready():
	print("main ready base ", base_child.name, " unique ", unique_child.name, " flags ", is_processing(), " ", is_physics_processing())

func _exit_tree():
	print("main exit")

func _process(delta):
	print("main process ", delta)

func _physics_process(delta):
	print("main physics ", delta)
