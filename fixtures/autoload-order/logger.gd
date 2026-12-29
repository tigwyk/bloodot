extends Node

func _init() -> void:
	print(name, " init")

func _notification(what: int) -> void:
	if what == 18:
		print(name, " parented")
	elif what == 20:
		print(name, " instantiated")

func _enter_tree() -> void:
	print(name, " enter ", PreB.tag(), " ", First.tag(), " ", Scene.tag())

func _ready() -> void:
	print(name, " ready")

func _process(_delta: float) -> void:
	print(name, " process")

func _exit_tree() -> void:
	print(name, " exit")

func tag() -> String:
	return name
