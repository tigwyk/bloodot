extends Node2D

var val = 5

func _init():
	print("sub init ", val)

func _ready():
	print("sub ready ", name, " ", position)
