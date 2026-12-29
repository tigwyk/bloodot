extends Node

signal ping(a, b)
signal pong
signal tick

func worker():
	await pong
	print("worker resumed")
	return 5

func detached():
	await pong
	print("detached resumed")

func fast() -> int:
	if false:
		await tick
	return 7

func run():
	start()

func start():
	print("begin")
	print("fast ", await fast())
	var fire_tick = func(): tick.emit()
	fire_tick.call_deferred()
	var empty = await tick
	print("tick ", empty)
	var fire_ping = func(): ping.emit(4, 2)
	fire_ping.call_deferred()
	var pair = await ping
	print("ping ", pair[0], " ", pair[1])
	var fire_pong = func(): pong.emit("one")
	fire_pong.call_deferred()
	var single = await pong
	print("pong ", single)
	var fire_worker = func(): pong.emit("worker")
	fire_worker.call_deferred()
	var returned = await worker()
	print("worker ", returned)
	detached()
	print("detached started")
	var fire_detached = func(): pong.emit("det")
	fire_detached.call_deferred()
