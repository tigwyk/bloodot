extends Node

const NAMES = ["a", "b"]
const SCALE = 2
enum Kind { LOW = 1, HIGH = 10 }
enum Seq { ONE = 1, TWO = ONE + 1 }
var total: int = 0

func bump(amount):
	total += amount
	return total

func run():
	var values = [1, 2, 3]
	values[0] += 10
	values[-1] *= 2
	print("values ", values)
	var d = {"x": 1}
	d["x"] += 4
	print("dict ", d["x"], " ", d)
	print("const ", NAMES, " ", NAMES.size(), " ", SCALE)
	print("enum ", Kind.LOW, " ", Kind.HIGH, " ", Kind.HIGH - Kind.LOW)
	var typed: int = 7
	var inferred := 2.5
	print("typed ", typed, " ", inferred)
	var acc = 0
	for i in range(1, 6):
		if i == 2:
			continue
		if i == 5:
			break
		acc += i
	print("acc ", acc)
	var x = 3
	var z = 0
	print("short ", x > 0 and true, " ", z != 0 and 10 / z > 0, " ", false or x == 3)
	print("tern ", "yes" if x == 3 else "no")
	print("bump ", bump(2), " ", bump(5))
	match x:
		Kind.LOW:
			print("low")
		Kind.HIGH:
			print("high")
		_:
			print("default")
	match [1, 2]:
		[1, 2]:
			print("seq")
		_:
			print("other")
	var i = 0
	while true:
		i += 1
		if i >= 3:
			break
	print("while ", i)
	print("seqenum ", Seq.ONE, " ", Seq.TWO)
	print("alias ", true && false, " ", true || false, " ", !false, " ", 3 not in [1, 2])
	var anyv = 3
	print("isnot ", anyv is not String)
	var f = 1.9
	var nf = -1.9
	var ni = 2
	var ns = "5"
	var nb = true
	print("casts ", f as int, " ", nf as int, " ", ni as float, " ", ns as int, " ", nb as int, " ", ni as bool)
	print("fmt1 ", "%s|%d|%x|%X|%o|%f|%.2f|%05d|%-5d|%+d|%%" % ["a", -5, 255, 255, 8, 1.5, 1.5, 42, 42, 42])
	print("fmt2 ", "%s %s %s %s %c" % [null, [1, 2], {"a": 1}, true, 65])
	var ea = []
	if ea:
		print("empty true")
	else:
		print("empty false")
	print("eq ", 1 == 1.0, " ", null == null, " ", [1, 2] == [1, 2])
