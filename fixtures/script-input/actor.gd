extends Node

func _input(event):
	print(name, " input ", event.get_class(), " pressed=", event.is_pressed(), " echo=", event.is_echo(), " held=", Input.is_action_pressed("jump"))
	if event is InputEventKey:
		print(name, " key kc=", event.keycode, " pk=", event.physical_keycode, " kl=", event.key_label, " loc=", event.location, " mods=", event.get_modifiers_mask(), " shift=", event.is_shift_pressed(), " ctrl=", event.is_ctrl_pressed(), " alt=", event.is_alt_pressed(), " meta=", event.is_meta_pressed())
		print(name, " acts jump=", event.is_action("jump"), " p=", event.is_action_pressed("jump"), " pe=", event.is_action_pressed("jump", true), " r=", event.is_action_released("jump"), " s=", event.get_action_strength("jump"))
		print(name, " sprint=", event.is_action_pressed("sprint"), " exact=", event.is_action_pressed("sprint", false, true), " strength=", event.get_action_strength("sprint"))
	elif event is InputEventMouseButton:
		print(name, " mb btn=", event.button_index, " pos=", event.position, " gp=", event.global_position, " mask=", event.button_mask, " dc=", event.double_click, " fire=", event.is_action_pressed("fire"), " fire_strength=", event.get_action_strength("fire"))
	elif event is InputEventMouseMotion:
		print(name, " mm pos=", event.position, " gp=", event.global_position, " rel=", event.relative, " srel=", event.screen_relative, " mask=", event.button_mask)

func _shortcut_input(event):
	print(name, " shortcut ", event.get_class())

func _unhandled_key_input(event):
	print(name, " unhandled_key ", event.get_class())

func _unhandled_input(event):
	print(name, " unhandled ", event.get_class())

func _notification(what):
	if what == 2016 or what == 2017:
		print(name, " focus ", what, " jump=", Input.is_action_pressed("jump"))
