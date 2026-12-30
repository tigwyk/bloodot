extends Node3D

var cube_mode_seen := 0
var cube_uniform_count := 0
var cube_gain_seen := 0.0
var alpha_gain_seen := 0.0
var shared_material_same := false

func _ready() -> void:
	var cube = get_node("../Cube")
	var shared = get_node("../CubeShared")
	var cube_mat = cube.material_override
	var shared_mat = shared.material_override
	shared_material_same = cube_mat == shared_mat
	var cube_shader = cube_mat.get_shader()
	cube_mode_seen = cube_shader.get_mode()
	cube_uniform_count = cube_shader.get_shader_uniform_list().size()
	cube_mat.set_shader_parameter("gain", 1.375)
	cube_gain_seen = cube_mat.get_shader_parameter("gain")
	var alpha_mat = get_node("../Alpha").material_override
	var alpha_shader = alpha_mat.get_shader()
	alpha_mat.set_shader_parameter("alpha_gain", 0.8)
	alpha_gain_seen = alpha_mat.get_shader_parameter("alpha_gain")
