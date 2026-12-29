extends Node

class Thing extends Node:
	func show() -> String:
		return "thing"

func missing():
	print("before missing")
	var c = Callable(self, "nope")
	print("valid ", c.is_valid())
	c.call()
	print("after missing")

func empty():
	print("before empty")
	var c = Callable()
	print("null ", c.is_null(), " valid ", c.is_valid())
	c.call()
	print("after empty")

func freed():
	print("before freed")
	var n = Thing.new()
	var c = Callable(n, "show")
	var m = n.show
	n.free()
	print("valid ", c.is_valid(), " ", m.is_valid(), " null ", m.is_null())
	m.call()
	print("after freed")
