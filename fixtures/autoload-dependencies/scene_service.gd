extends ServiceBase

func _ready() -> void:
	print("scene service ready ", label())

func label() -> String:
	return "scene-" + base_tag()
