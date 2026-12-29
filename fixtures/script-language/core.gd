extends Node

const LIMIT = 3
const BASE = LIMIT * 2
enum State { IDLE, RUN = 5, DONE }
enum { FLAG_A, FLAG_B }

func sum_to(n):
	var acc = 0
	for i in range(n + 1):
		acc += i
	return acc

func run():
	print("lit ", 1_000, " ", 0x10, " ", 0b101, " ", 0.5, " ", 1e2)
	print("str ", "a\nb", " ", 'it\'s', " ", """m
l""", " ", r"raw\n")
	print("sn ", typeof(&"abc"), " ", typeof(^"a/b"))
	print("consts ", LIMIT, " ", BASE, " ", State.IDLE, " ", State.RUN, " ", State.DONE, " ", FLAG_A, " ", FLAG_B)
	print("ops ", 3 + 4 * 2, " ", -2 ** 2, " ", 2 ** 3 ** 2, " ", 1 + 2 << 1, " ", 1 | 2 & 4, " ", 5 ^ 1 & 3)
	print("div ", 7 / 2, " ", 7 % 2, " ", -7 / 2, " ", -7 % 2, " ", 7.0 / 2)
	print("bool ", not 1 == 2, " ", 0 or 5, " ", 2 and 3, " ", null == false)
	print("types ", 3 is int, " ", 3.0 is float, " ", "a" is String, " ", 3 in [1, 3], " ", "a" in {"a": 1})
	print("tern ", 1 if false else 2)
	print("fmt ", "%s-%d" % ["a", 2], " ", "%d" % 5.9)
	var arr = [1, 2, 3]
	arr[1] = 20
	arr.append(4)
	print("arr ", arr, " ", arr[-1], " ", arr.size(), " ", arr.slice(1, 3))
	var d = {"a": 1, 2: "b"}
	d["c"] = 3
	print("dict ", d["a"], " ", d[2], " ", d.has("c"), " ", d.keys())
	var s = "hello"
	print("str2 ", s[1], " ", s[-1], " ", s.length(), " ", s.substr(1, 3))
	var total = 0
	for i in 3:
		total += i
	for v in arr:
		if v == 2:
			continue
		if v > 20:
			break
		total += v
	print("loop ", total, " ", sum_to(4))
	var w = 0
	while w < 3:
		w += 1
	print("while ", w)
	match 5:
		1, 2:
			print("small")
		[1, 2]:
			print("pair")
		var n when n > 10:
			print("big ", n)
		var n:
			print("mid ", n)
	match {"a": 1}:
		{"a": 1}:
			print("dictmatch")
		_:
			print("other")
	match 9:
		_:
			print("wild")
	print("cont ", 1 + \
		2)
