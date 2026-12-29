extends Node

class Base extends Node:
	static var base_value: int = 1
	static func _static_init():
		print("base static ", base_value)
		base_value = 5

class Derived extends Base:
	static var derived_value: int = base_value + 1
	static func _static_init():
		print("derived static ", derived_value)

func run():
	print("run ", Base.base_value, " ", Derived.derived_value)
