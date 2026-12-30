extends Node

func run() -> void:
	var f: Foo = Foo.new()
	print("foo ", f.hi(), " ", Foo.static_fn(4), " ", Foo.CONST, " ", Foo.Kind.BETA)
	print("static ", Foo.count)
	Foo.count = 9
	print("static2 ", Foo.count)
	var b = Bar.new()
	print("bar ", b.hi(), " ", b is Foo, " ", b is RefCounted)
	var casted = b as Foo
	print("cast ", casted != null, " ", casted.hi())
	var c = Concrete.new()
	print("concrete ", c.value(), " ", c is AbstractBase, " ", c is RefCounted)
	var t = ToolThing.new()
	print("tool ", t != null)
	var foo_ref = f.get_script()
	var bar_ref = b.get_script()
	var abstract_ref = load("res://abstract_base.gd")
	var tool_ref = load("res://tool_thing.gd")
	var concrete_ref = c.get_script()
	print("reflect ", foo_ref.get_global_name(), " ", bar_ref.get_global_name(), " ", abstract_ref.is_abstract(), " ", tool_ref.is_tool(), " ", concrete_ref.get_instance_base_type())
	print("identity ", foo_ref == Foo, " ", bar_ref == Bar)
