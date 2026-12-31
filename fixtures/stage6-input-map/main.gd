extends Node

func run() -> void:
	var names = ""
	for action in InputMap.get_actions():
		var action_name = str(action)
		if not action_name.begins_with("ui_"):
			names += action_name + "|"
	print("actions=", names)
	print("has=", InputMap.has_action("move_right"), ",", InputMap.has_action("missing"))
	var right_events = InputMap.action_get_events("move_right")
	print("right=", right_events.size(), ",", right_events[0].get_class(), ",", right_events[0].get("device"), ",", right_events[0].get("physical_keycode"), ",", right_events[0].as_text())
	var jump_events = InputMap.action_get_events("jump")
	print("jump=", jump_events.size(), ",", jump_events[0].as_text())
	var dash = InputMap.action_get_events("dash")[0]
	print("dash=", dash.get("keycode"), ",", dash.get("unicode"), ",", dash.as_text())
	var fire = InputMap.action_get_events("fire")[0]
	print("fire=", fire.get_class(), ",", fire.get("button_index"), ",", fire.get("factor"), ",", fire.get("double_click"), ",", fire.as_text())
	var pad_button = InputMap.action_get_events("pad_button")[0]
	print("pad_button=", pad_button.get_class(), ",", pad_button.get("button_index"), ",", pad_button.get("pressure"), ",", pad_button.get("pressed"), ",", pad_button.as_text())
	var pad_motion = InputMap.action_get_events("pad_motion")[0]
	print("pad_motion=", pad_motion.get_class(), ",", pad_motion.get("axis"), ",", pad_motion.get("axis_value"), ",", pad_motion.as_text())
	var default_key = InputEventKey.new()
	print("default_key=", default_key.device, ",", default_key.as_text())
	var key_a = InputEventKey.new()
	key_a.keycode = KEY_A
	print("key_a=", key_a.as_text())
	var mouse_button = InputEventMouseButton.new()
	mouse_button.button_index = 2
	mouse_button.double_click = true
	print("mouse_button=", mouse_button.as_text())
	var mouse_motion = InputEventMouseMotion.new()
	mouse_motion.position = Vector2(10, 20)
	mouse_motion.velocity = Vector2(-1.5, 2)
	print("mouse_motion=", mouse_motion.as_text())
	var joy_button = InputEventJoypadButton.new()
	joy_button.button_index = 13
	joy_button.pressure = 0.5
	print("joy_button=", joy_button.as_text())
	var joy_motion = InputEventJoypadMotion.new()
	joy_motion.axis_value = 0.5
	print("joy_motion=", joy_motion.as_text())
	var jb_methods = InputEventJoypadButton.new()
	jb_methods.set_button_index(6)
	jb_methods.set_pressure(0.25)
	jb_methods.set_pressed(true)
	print("jb_methods=", jb_methods.get_button_index(), ",", jb_methods.get_pressure(), ",", jb_methods.is_pressed(), ",", jb_methods.is_action_type(), ",", jb_methods.as_text())
	var jm_methods = InputEventJoypadMotion.new()
	jm_methods.set_axis(1)
	jm_methods.set_axis_value(-0.25)
	print("jm_methods=", jm_methods.get_axis(), ",", jm_methods.get_axis_value(), ",", jm_methods.as_text())
	var jb_query = InputEventJoypadButton.new()
	jb_query.button_index = 0
	jb_query.pressed = true
	print("jb_query=", jb_query.is_action("pad_button"), ",", jb_query.is_action_pressed("pad_button"), ",", jb_query.is_action_released("pad_button"), ",", jb_query.get_action_strength("pad_button") > 0.5)
	var jm_query = InputEventJoypadMotion.new()
	jm_query.axis = 0
	jm_query.axis_value = 0.75
	print("jm_query=", jm_query.is_action("pad_motion"), ",", jm_query.is_action_pressed("pad_motion"), ",", jm_query.is_action_released("pad_motion"), ",", jm_query.is_pressed(), ",", jm_query.get_action_strength("pad_motion") > 0.5)
	var jm_low = InputEventJoypadMotion.new()
	jm_low.axis = 0
	jm_low.axis_value = 0.1
	print("jm_low=", jm_low.is_action("pad_motion"), ",", jm_low.is_action_pressed("pad_motion"), ",", jm_low.is_action_released("pad_motion"), ",", jm_low.is_pressed())
	var jm_opposite = InputEventJoypadMotion.new()
	jm_opposite.axis = 0
	jm_opposite.axis_value = -0.75
	print("jm_opposite=", jm_opposite.is_action("pad_motion"), ",", jm_opposite.is_action_pressed("pad_motion"), ",", jm_opposite.is_action_released("pad_motion"), ",", jm_opposite.get_action_strength("pad_motion") > 0.5)
	InputMap.action_erase_events("jump")
	print("erased=", InputMap.action_get_events("jump").size(), ",", InputMap.has_action("jump"))
	var added = InputEventKey.new()
	added.keycode = KEY_F1
	InputMap.action_add_event("move_right", added)
	var after_add = InputMap.action_get_events("move_right")
	print("add=", after_add.size(), ",", after_add[after_add.size() - 1] == added, ",", after_add[after_add.size() - 1].as_text())
	InputMap.action_add_event("move_right", added)
	print("dup_same=", InputMap.action_get_events("move_right").size())
	var added_dup = InputEventKey.new()
	added_dup.keycode = KEY_F1
	InputMap.action_add_event("move_right", added_dup)
	print("dup_distinct=", InputMap.action_get_events("move_right").size())
	InputMap.action_add_event("jump", added)
	print("readd=", InputMap.action_get_events("jump").size(), ",", InputMap.action_get_events("jump")[0] == added)
	var saved = {}
	for action in InputMap.get_actions():
		var action_name = str(action)
		if action_name == "move_right":
			saved[action] = InputMap.action_get_events("move_right")[0]
		elif action_name == "pad_button":
			saved[action] = InputMap.action_get_events("pad_button")[0]
		elif action_name == "pad_motion":
			saved[action] = InputMap.action_get_events("pad_motion")[0]
	var writer = FileAccess.open("user://keymaps.dat", FileAccess.WRITE)
	writer.store_var(saved, true)
	writer.close()
	var reader = FileAccess.open("user://keymaps.dat", FileAccess.READ)
	var loaded = reader.get_var(true)
	reader.close()
	print("persist=", loaded.has(&"move_right"), ",", loaded[&"move_right"].get_class(), ",", loaded[&"move_right"].as_text(), ",", loaded[&"pad_button"].get_class(), ",", loaded[&"pad_button"].as_text(), ",", loaded[&"pad_motion"].get_class(), ",", loaded[&"pad_motion"].as_text())
