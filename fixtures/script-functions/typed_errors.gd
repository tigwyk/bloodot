extends Node

var count: int = 1

func local_fail():
	print("local before")
	var raw = "s"
	var n: int = raw
	print("local after")

func field_fail():
	print("field before")
	var raw = "s"
	count = raw
	print("field after")

func run():
	local_fail()
	print("between")
	field_fail()
	print("after both ", count)
