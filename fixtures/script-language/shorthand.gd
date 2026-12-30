extends Node

func _ready():
	print("shorthand ", $Child.name, " ", $Child.position, " ", %Marker.name)
