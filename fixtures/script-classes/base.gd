extends Node

var base_value: int = 5

static var shared: int = 7

func base_label() -> String:
	return "base"

func doubled() -> int:
	return base_value * 2

static func add_shared(n: int) -> int:
	shared += n
	return shared

func greet() -> String:
	return "base-greet"

func _init():
	print("base init")
