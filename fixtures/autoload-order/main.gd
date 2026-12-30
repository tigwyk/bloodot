extends Node

func _enter_tree() -> void:
	print("main enter ", PreB.tag(), " ", First.tag(), " ", Scene.tag())

func _ready() -> void:
	print("main ready")

func _process(_delta: float) -> void:
	print("main process")

func _exit_tree() -> void:
	print("main exit")
