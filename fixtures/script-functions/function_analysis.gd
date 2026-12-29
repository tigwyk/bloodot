extends Node

func pick(flag: bool) -> int:
	if flag:
		return 1

func run():
	var raw = "text"
	print(raw.missing_declared)
