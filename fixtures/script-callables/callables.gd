extends Node

class Thing extends Node:
	var value: int = 5
	func _init(start: int = 5):
		value = start
	func add(x: int) -> int:
		return value + x
	func describe() -> String:
		return "thing:" + str(value)

class DerivedThing extends Thing:
	func doubled() -> int:
		return value * 2

func make_adder(base: int) -> Callable:
	var snapshot = base
	return func(x: int) -> int:
		return snapshot + x

func target_fn(a: int, b: int) -> Array:
	return [a, b]

func double_val(x: int) -> int:
	return x * 2

func run():
	var add5 = func(x: int) -> int:
		return x + 5
	print("lambda ", add5.call(3), " ", add5.call(4))
	var base = 10
	var adder = make_adder(base)
	base = 99
	print("capture ", adder.call(5), " ", adder.call(6))
	var nested_factory = func(a: int) -> Callable:
		var inner = func(b: int) -> int:
			return a * 10 + b
		return inner
	var nested = nested_factory.call(4)
	print("nested ", nested.call(2), " ", nested_factory.call(7).call(1))
	var f = func(a, b): return a * 100 + b
	print("order ", f.bind(10).call(3), " ", f.bindv([10]).call(3), " ", f.unbind(1).get_unbound_arguments_count())
	print("equality ", add5 == add5, " ", add5 == add5.bind(10), " ", add5.bind(10) == add5.bind(99), " ", add5 == func(x: int) -> int: return x + 5)
	var empty = Callable()
	print("empty ", empty.is_valid(), " ", empty.is_null())
	var doubled = double_val
	print("method ", Callable(self, "double_val").call(4), " ", doubled.get_method(), " ", doubled.call(5), " ", Callable(self, "double_val").get_object() == self)
	var bad = Callable(self, "nope")
	print("missing-method ", bad.is_valid(), " ", bad.is_null())
	var ctor = Thing.new
	var t = ctor.call(7)
	print("ctor ", ctor.get_method(), " ", t.value, " ", ctor.call().value, " ", t is Thing)
	var dctor = DerivedThing.new
	var dt = dctor.call(3)
	print("derived ", dt is Thing, " ", dt.doubled(), " ", dt.describe())
	var add_ref = t.add
	print("methodref ", add_ref.call(4), " ", add_ref.get_method(), " ", add_ref.bind(10).call(), " ", add_ref.get_object() == t)
	print("callv ", target_fn.callv([1, 2]))
	var deferred = func(x): print("deferred-lambda ", x)
	deferred.call_deferred(5)
	print("deferred-scheduled")
	var n = Thing.new(2)
	var native_cb = Callable(n, "get_class")
	print("native ", native_cb.is_valid(), " ", native_cb.call(), " ", n.get_class())
