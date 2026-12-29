extends Node

signal ping(a)

class Thing extends Node:
	signal ping(x)

func run_invalid():
	invalid()

func invalid():
	print("before invalid")
	await Signal()
	print("after invalid")

func inner():
	await ping
	var missing = null
	print(missing.name)
	return 5

func run_outer():
	outer()

func outer():
	print("outer begin")
	var fire = func(): ping.emit(2)
	fire.call_deferred()
	var value = await inner()
	print("outer after ", value)

func run_freed_signal():
	freed_signal()

func freed_signal():
	print("before freed await")
	var other = Thing.new()
	var sig = other.ping
	other.free()
	var got = await sig
	print("after freed await ", got)

func run_resumed_error():
	resumed_error()

func resumed_error():
	print("before resumed")
	var fire = func(): ping.emit(1)
	fire.call_deferred()
	await ping
	print("after await")
	var missing = null
	print(missing.name)
	print("after error")
