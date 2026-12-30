extends Node3D

var sun_color_seen := Color(0, 0, 0, 1)
var sun_shadow_seen := false
var sun_energy_seen := 0.0
var metal_seen := 0.0
var emission_seen := Color(0, 0, 0, 1)
var env_background_seen := 0
var sky_top_seen := Color(0, 0, 0, 1)
var spot_angle_seen := 0.0

func _ready() -> void:
	var sun = get_node("../Sun")
	sun.set_shadow(true)
	sun.set_color(Color(0.9, 0.85, 0.8, 1))
	sun.set_param(0, 1.25)
	sun_color_seen = sun.get_color()
	sun_shadow_seen = sun.has_shadow()
	sun_energy_seen = sun.get_param(0)
	var spot = get_node("../Spot")
	spot.set_param(7, 42.0)
	spot_angle_seen = spot.get_param(7)
	var metal_node = get_node("../Metal")
	var metal_mat = metal_node.material_override
	metal_mat.set_metallic(0.75)
	metal_mat.set_roughness(0.35)
	metal_seen = metal_mat.get_metallic()
	emission_seen = metal_mat.get_emission()
	var env_node = get_node("../WorldEnvironment")
	var env = env_node.get_environment()
	env_background_seen = env.get_background()
	env.set_bg_energy_multiplier(0.9)
	var sky = env.get_sky()
	var sky_mat = sky.get_material()
	sky_top_seen = sky_mat.get_sky_top_color()
	sky_mat.set_sky_horizon_color(Color(0.8, 0.7, 0.6, 1))
