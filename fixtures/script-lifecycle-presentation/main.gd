extends Node

@onready var art = $Art
@onready var player = $Player

var tick = 0

func _ready():
	print("presentation ready ", art.position, " ", player.volume_db)
	art.position = Vector2(16, 16)
	player.volume_db = -6.0
	player.play()

func _process(delta):
	tick += 1
	if tick == 1:
		art.position = Vector2(32, 32)
		art.modulate = Color(1, 0.5, 0.5, 1)
		player.volume_db = -12.0
	elif tick == 2:
		art.visible = false
		print("presentation done")
