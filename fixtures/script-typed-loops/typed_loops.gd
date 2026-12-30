extends Node

class Box:
	var value: int = 0

func run():
	var keymaps = {&"alpha": 1, "beta": 2}
	var names = []
	for k: StringName in keymaps.keys():
		names.append(k)
	print("sn ", names.size(), " ", names.has(&"alpha"), " ", names.has(&"beta"), " ", names[0] is StringName)
	var ints = []
	for n: int in [1.9, true, 2]:
		ints.append(n)
	print("ints ", ints)
	var total = 0
	for d: Dictionary in [{"v": 1}, {"v": 2}]:
		total += d.v
	print("dicts ", total)
	var typed: Array[int] = [3, 4]
	var inferred = 0
	for value in typed:
		inferred += value
	print("inferred ", inferred, " ", typeof(typed[0]))
	var seen = []
	for i: int in range(5):
		if i == 1:
			continue
		if i == 4:
			break
		seen.append(i)
	print("range ", seen)
	var nested = 0
	for i: float in [1, 2]:
		for j: int in [10, 20]:
			nested += int(i) + j
	print("nested ", nested)
	var boxes = []
	for b: Box in [Box.new()]:
		b.value = 7
		boxes.append(b.value)
	print("class ", boxes)
