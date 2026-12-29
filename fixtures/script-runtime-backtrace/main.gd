extends Node

func leaf():
	var values = [1]
	return values[4]

func outer():
	return leaf()

func freed():
	var n = Node.new()
	n.free()
	print(n.name)

func _ready():
	print("before")
	var r = outer()
	print("after outer ", r)
	freed()
	print("after freed")
