extends Node

func _ready():
	print(name, " ready")

func _process(delta):
	print(name, " process")

func _physics_process(delta):
	print(name, " physics")
