extends Node

func run() -> void:
	var f = RefCounted.new()
	print(f is Foo)
