extends ServiceBase

func _ready() -> void:
	print("service b ready ", base_tag())

func answer() -> int:
	return 40 + base_value
