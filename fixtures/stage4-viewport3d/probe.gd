extends Node

var view_size_seen := Vector2i(0, 0)
var view_mode_seen := 0
var view_transparent_seen := false
var sub_camera_fov_seen := 0.0
var root_camera_fov_seen := 0.0
var texture_width_seen := 0

func _ready() -> void:
	var view = get_node("../SubView")
	view.size = Vector2i(40, 28)
	view.render_target_update_mode = 4
	view_size_seen = view.size
	view_mode_seen = view.render_target_update_mode
	view_transparent_seen = view.has_transparent_background()
	var sub_camera = get_node("../SubView/SubCamera")
	sub_camera.position = Vector3(0.4, 0.25, 2.9)
	sub_camera.fov = 55.0
	sub_camera_fov_seen = sub_camera.fov
	var root_camera = get_node("../RootCamera")
	root_camera.fov = 55.0
	root_camera_fov_seen = root_camera.fov
	var display = get_node("../SubDisplay")
	var texture = view.get_texture()
	display.texture = texture
	texture_width_seen = texture.get_width()
