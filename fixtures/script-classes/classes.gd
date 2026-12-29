extends "res://base.gd"

@abstract
class Shape extends Node:
	var label: String = "shape"
	@export var size: int = 1:
		get:
			return size * 2
		set(value):
			size = value + 1
	func _init():
		base_calls += 1
	@abstract func area() -> int
	func kind() -> String:
		return "Shape:" + label
	static var base_calls: int = 0

class Circle extends Shape:
	static var count: int = 0
	var radius: int = 2
	func _init():
		super()
		count += 1
		label = "circle"
	func area() -> int:
		return 3 * radius * radius
	func kind() -> String:
		return super.kind() + "/Circle"
	static func bump(n: int) -> int:
		count += n
		return count
	class Deeper extends Node:
		var tag: String = "deep"
		func show() -> String:
			return tag

class Other extends Circle:
	func kind() -> String:
		return "Other:" + super.kind()

func _init():
	super()
	print("derived init")

func greet() -> String:
	return super.greet() + "/derived"

func run():
	print("greet ", greet())
	var c = Circle.new()
	print("c ", c.kind(), " ", c.area(), " ", c.label, " ", c.size)
	c.size = 4
	print("size ", c.size)
	print("static ", Circle.count, " ", Circle.bump(2), " ", c.count, " ", Circle.bump(1))
	var d = Circle.Deeper.new()
	print("inner ", d.show())
	var o = Other.new()
	print("other ", o.kind(), " ", o.area(), " ", o.size, " ", Shape.base_calls)
	print("base ", base_value, " ", base_label(), " ", doubled(), " ", shared, " ", add_shared(1))
