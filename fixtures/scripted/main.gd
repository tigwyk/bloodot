extends Node

var counter = 3

func _ready():
	print("ready ", name, " counter ", counter)
	var child = get_node("Child")
	print("child ", child.name, " ", child.position)
	child.position = Vector2(40, 50)
	print("moved ", child.position)
	var marker = get_node_or_null("%Marker")
	print("marker ", marker.name)
