extends Control

func _notification(what):
	if what == 41 or what == 42 or what == 43 or what == 44 or what == 60 or what == 61:
		print(name, " notif ", what)

func _gui_input(event):
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		print(name, " gui ", event.get_class(), " pos=", event.position, " global=", event.global_position, " pressed=", event.is_pressed())
	else:
		print(name, " gui ", event.get_class(), " key=", event.keycode, " pressed=", event.is_pressed(), " unicode=", event.unicode)

func _pressed():
	print(name, " pressed")

func _toggled(value):
	print(name, " toggled ", value)
