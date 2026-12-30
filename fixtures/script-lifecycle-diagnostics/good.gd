extends Node

@onready var unique: Node = %Child

func _ready():
	print("good ready ", unique.name)
