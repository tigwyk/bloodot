extends Node
signal ping(a)
func worker():
	await ping
func run():
	var value = worker()
	print(value)
