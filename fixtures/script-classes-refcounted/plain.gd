class Foo:
	var label: String = "foo"
	static var count: int = 0
	func _init():
		count += 1
	func kind() -> String:
		return "Foo:" + label
	class Deep:
		var tag: String = "deep"
		func show() -> String:
			return tag

class Bar extends Foo:
	var n: int = 3
	func kind() -> String:
		return "Bar:" + super.kind()
	class Inner:
		var v: int = 7
		func show() -> String:
			return "inner"

class Explicit extends RefCounted:
	pass

class NodeThing extends Node:
	var flag: bool = true
	func kind() -> String:
		return "NodeThing"

func run():
	var f = Foo.new()
	var b = Bar.new()
	var e = Explicit.new()
	var n = NodeThing.new()
	var deep = Foo.Deep.new()
	var inner = Bar.Inner.new()
	var typed: Foo = b
	var node_typed: Node = n
	print("reflect ", f.get_class(), " ", f.is_class("RefCounted"), " ", f.is_class("Object"), " ", f.is_class("Node"), " ", self.get_class())
	print("is ", f is Foo, " ", b is Foo, " ", b is Bar, " ", f is Bar, " ", e is Foo, " ", e is RefCounted, " ", deep is Foo.Deep, " ", deep is Foo, " ", inner is Bar.Inner)
	print("native ", b is RefCounted, " ", b is Object, " ", b is Node, " ", n is NodeThing, " ", n is Node, " ", n is RefCounted, " ", self is RefCounted)
	print("as ", (b as Foo) == b, " ", (f as Bar) == null, " ", (b as Bar) == b, " ", (b as Foo).kind(), " ", (b as Bar).n, " ", (inner as Bar.Inner).show(), " ", (n as NodeThing).kind())
	var nil = null
	print("null ", nil is Foo, " ", (nil as Foo) == null)
	var num = 5
	print("nonobj ", num is Foo, " ", num is RefCounted, " ", num is Node)
	print("typed ", typed is Foo, " ", typed is Bar, " ", typed.kind(), " ", node_typed is NodeThing, " ", node_typed is Node)
	print("static ", Foo.count, " ", f.label, " ", b.label, " ", b.n, " ", deep.show(), " ", inner.show())

func bad_cast():
	var num = 5
	print("before")
	print(num as Foo)
	print("after")

func bad_native_cast():
	var num = 5
	print("native before")
	print(num as RefCounted)
	print("native after")
