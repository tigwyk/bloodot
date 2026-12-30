extends Node3D

var sky_mode_seen := 0
var sky_uniform_count := 0
var bands_seen := 0.0

func _ready() -> void:
	var env = get_node("../WorldEnvironment").get_environment()
	var sky = env.get_sky()
	var mat = sky.get_material()
	var sh = mat.get_shader()
	sky_mode_seen = sh.get_mode()
	sky_uniform_count = sh.get_shader_uniform_list().size()
	mat.set_shader_parameter("bands", 8.0)
	bands_seen = mat.get_shader_parameter("bands")
