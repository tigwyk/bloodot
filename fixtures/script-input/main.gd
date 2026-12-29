extends Node

var frame = 0
var probed_key = false
var probed_button = false
var probed_motion = false

func _ready():
	print("Main ready flags ", is_processing_input(), " ", is_processing_shortcut_input(), " ", is_processing_unhandled_key_input(), " ", is_processing_unhandled_input())
	print("Main ready input ", Input.is_action_pressed("jump"), " ", Input.get_action_strength("jump"), " ", InputMap.has_action("jump"))

func _input(event):
	print("Main input ", event.get_class(), " pressed=", event.is_pressed(), " just=", Input.is_action_just_pressed("jump"), " action=", Input.is_action_pressed("jump"))
	if event is InputEventKey and not probed_key:
		probed_key = true
		print("key probe ", event.get_device(), " ", event.get_window_id(), " ", event.is_action_type(), " ", event.is_canceled(), " ", event.is_released(), " ", event.is_command_or_control_autoremap(), " ", event.is_command_or_control_pressed(), " ", event.get_keycode(), " ", event.get_physical_keycode(), " ", event.get_key_label(), " ", event.get_location(), " ", event.get_unicode(), " ", event.device, " ", event.window_id, " ", event.unicode)
		event.set_device(event.device)
		event.set_window_id(event.window_id)
		event.set_keycode(event.keycode)
		event.set_physical_keycode(event.physical_keycode)
		event.set_key_label(event.key_label)
		event.set_location(event.location)
		event.set_unicode(event.unicode)
		event.set_echo(event.echo)
		event.set_pressed(event.pressed)
		event.device = event.device
		event.window_id = event.window_id
		event.alt_pressed = event.alt_pressed
		event.shift_pressed = event.shift_pressed
		event.ctrl_pressed = event.ctrl_pressed
		event.meta_pressed = event.meta_pressed
		event.command_or_control_autoremap = event.command_or_control_autoremap
		event.keycode = event.keycode
		event.physical_keycode = event.physical_keycode
		event.key_label = event.key_label
		event.location = event.location
		event.unicode = event.unicode
		event.pressed = event.pressed
		event.echo = event.echo
		print("key probe set ", event.get_keycode(), " ", event.keycode, " ", event.is_pressed(), " ", event.echo)
	if event is InputEventMouseButton and not probed_button:
		probed_button = true
		print("button probe ", event.get_device(), " ", event.get_window_id(), " ", event.is_action_type(), " ", event.is_echo(), " ", event.is_released(), " ", event.is_canceled(), " ", event.get_position(), " ", event.get_global_position(), " ", event.get_button_mask(), " ", event.get_button_index(), " ", event.get_factor(), " ", event.is_double_click(), " ", event.position, " ", event.global_position, " ", event.button_mask, " ", event.button_index, " ", event.factor, " ", event.double_click, " ", event.canceled, " ", event.device, " ", event.window_id)
		event.set_device(event.device)
		event.set_window_id(event.window_id)
		event.set_position(event.position)
		event.set_global_position(event.global_position)
		event.set_button_mask(event.button_mask)
		event.set_button_index(event.button_index)
		event.set_canceled(event.canceled)
		event.set_double_click(event.double_click)
		event.set_factor(event.factor)
		event.set_pressed(event.pressed)
		event.device = event.device
		event.window_id = event.window_id
		event.alt_pressed = event.alt_pressed
		event.shift_pressed = event.shift_pressed
		event.ctrl_pressed = event.ctrl_pressed
		event.meta_pressed = event.meta_pressed
		event.position = event.position
		event.global_position = event.global_position
		event.button_mask = event.button_mask
		event.button_index = event.button_index
		event.canceled = event.canceled
		event.double_click = event.double_click
		event.factor = event.factor
		event.pressed = event.pressed
		print("button probe set ", event.get_button_index(), " ", event.button_index, " ", event.is_pressed(), " ", event.factor)
	if event is InputEventMouseMotion and not probed_motion:
		probed_motion = true
		print("motion probe ", event.get_device(), " ", event.get_window_id(), " ", event.is_action_type(), " ", event.is_pressed(), " ", event.is_released(), " ", event.get_position(), " ", event.get_global_position(), " ", event.get_button_mask(), " ", event.get_relative(), " ", event.get_screen_relative(), " ", event.get_velocity(), " ", event.get_screen_velocity(), " ", event.position, " ", event.global_position, " ", event.button_mask, " ", event.relative, " ", event.screen_relative, " ", event.velocity, " ", event.screen_velocity, " ", event.pressure, " ", event.tilt, " ", event.pen_inverted, " ", event.device, " ", event.window_id)
		event.set_device(event.device)
		event.set_window_id(event.window_id)
		event.set_position(event.position)
		event.set_global_position(event.global_position)
		event.set_button_mask(event.button_mask)
		event.set_relative(event.relative)
		event.set_screen_relative(event.screen_relative)
		event.set_velocity(event.velocity)
		event.set_screen_velocity(event.screen_velocity)
		event.device = event.device
		event.window_id = event.window_id
		event.alt_pressed = event.alt_pressed
		event.shift_pressed = event.shift_pressed
		event.ctrl_pressed = event.ctrl_pressed
		event.meta_pressed = event.meta_pressed
		event.position = event.position
		event.global_position = event.global_position
		event.button_mask = event.button_mask
		event.relative = event.relative
		event.screen_relative = event.screen_relative
		event.velocity = event.velocity
		event.screen_velocity = event.screen_velocity
		event.pressure = event.pressure
		event.tilt = event.tilt
		event.pen_inverted = event.pen_inverted
		print("motion probe set ", event.get_position(), " ", event.position, " ", event.relative, " ", event.pressure)
	if event is InputEventKey and event.keycode == 65:
		get_viewport().set_input_as_handled()
		print("Main handled state=", get_viewport().is_input_handled())

func _process(_delta):
	print("Main process frame ", frame, " just=", Input.is_action_just_pressed("jump"), " pressed=", Input.is_action_pressed("jump"), " just_released=", Input.is_action_just_released("jump"))
	frame += 1
