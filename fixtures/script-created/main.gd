extends Node

func _on_ping(value):
	print("ping ", value)

func _ready():
	print("main ready")
	var created = Node.new()
	created.name = "Created"
	created.set_script(load("res://created.gd"))
	created.ping.connect(_on_ping)
	add_child(created)
	print("added ", created.get_path(), " ", created.get_parent().name)
	await created.done
	print("resumed ", created.result, " valid=", is_instance_valid(created))
	created.queue_free()
