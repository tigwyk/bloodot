extends Node

func need_int(a: int) -> int:
	print("in ", a)
	return a

func bad_return() -> int:
	var v = "x"
	return v

func inner(x):
	return x.size()

func outer():
	print("outer before")
	var r = inner(5)
	print("outer after ", r)
	return r

func run():
	print("conv ", need_int(2.9), " ", need_int(true))
	print("ret ", bad_return(), " after")
	outer()
	var raw = "nope"
	print("arg before")
	need_int(raw)
	print("arg after")
