extends Control

func _gui_input(event):
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		print(name, " accept gui ", event.get_class(), " pos=", event.position)
	else:
		print(name, " accept gui ", event.get_class())
	if event is InputEventMouseButton and event.pressed:
		print(name, " accepting")
		accept_event()

func _pressed():
	print(name, " accept pressed")
