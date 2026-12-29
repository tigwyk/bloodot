extends Node

func _ready() -> void:
	print("main dep ", ServiceA.value(), " ", ServiceB.answer(), " ", SceneSvc.label())

func _process(_delta: float) -> void:
	print("main dep process")
