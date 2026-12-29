extends Node

signal ping(a)

func worker():
	await ping

func run():
	var i = 0
	while i < 17:
		worker()
		i += 1
	print("limit unreachable")
