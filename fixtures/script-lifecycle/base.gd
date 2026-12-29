extends Node

@onready var base_child: Node = $Child

func _notification(what):
	if what == 10 or what == 27 or what == 13:
		print(name, " base notify ", what)

func _enter_tree():
	print(name, " base enter")

func _ready():
	print(name, " base ready")
