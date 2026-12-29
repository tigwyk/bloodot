extends Resource

@export var count: int = 1
@export var label: String = "init"
@export var scaled: int = 2:
	set(v):
		scaled = v * 3

func _init():
	print("resource init ", count, " ", label, " ", scaled)

func describe() -> String:
	return str(count) + ":" + label + ":" + str(scaled)
