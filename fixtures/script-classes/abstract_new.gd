extends Node

@abstract
class Base extends Node:
	@abstract func value() -> int

func run():
	var b = Base.new()
	print(b)
