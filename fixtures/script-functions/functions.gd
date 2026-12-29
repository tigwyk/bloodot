extends Node

var total: int = 0

func add(a, b = 2):
	return a + b

func gather(first, ...rest):
	var acc = first
	for item in rest:
		acc += item
	return acc

func fact(n: int) -> int:
	if n <= 1:
		return 1
	return n * fact(n - 1)

func typed(a: int) -> float:
	return a

func sub(a, b = a):
	return a - b

func bump(amount: int):
	total += amount
	return total

func _ready():
	print("ready total ", total)

func run():
	print("add ", add(1), " ", add(1, 5), " ", sub(5))
	print("gather ", gather(7), " ", gather(1, 2, 3, 4))
	print("fact ", fact(5))
	print("typed ", typed(2.9), " ", typed(true))
	var inferred := 2.5
	print("infer ", inferred, " ", inferred is float)
	print("bump ", bump(2), " ", bump(5), " ", total)
	var arr: Array[int] = [1, 2]
	var copy := arr
	arr.append(3)
	print("shared ", copy)
	var x = 10
	print("scope ", bump(x), " ", x)
