extends Node

class Thing extends Node:
	signal ping(x)

func run():
	start()

func start():
	print("cancel begin")
	var other = Thing.new()
	var killer = func(): other.free()
	killer.call_deferred()
	var got = await other.ping
	print("cancel resumed ", got)
