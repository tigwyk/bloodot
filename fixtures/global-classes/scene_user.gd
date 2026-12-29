extends Node

func _ready() -> void:
	describe()

func describe() -> void:
	var f: Foo = Foo.new()
	var b = Bar.new()
	var child: SceneThing = get_node("Child") as SceneThing
	print("scene ", f.hi(), " ", b.hi(), " ", b is Foo, " ", child.scene_label())
