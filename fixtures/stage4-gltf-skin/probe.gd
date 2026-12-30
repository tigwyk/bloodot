extends Node3D

var skeleton_class = ""
var bone_count = 0
var bone_name = ""
var bone_parent = 0
var bone_rest_y = 0.0
var bind_count = 0
var bind_bone = 0
var skin_class = ""
var skeleton_resolved = ""
var player_class = ""
var has_wave = false
var animation_count = 0

func _ready():
    var skel = get_node("Model/Rig/Armature")
    skeleton_class = skel.get_class()
    bone_count = skel.get_bone_count()
    bone_name = skel.get_bone_name(1)
    bone_parent = skel.get_bone_parent(1)
    bone_rest_y = skel.get_bone_rest(1).origin.y
    var script_skel_checks = skel.find_bone("Tip") + skel.get_bone_children(0).size() + skel.get_parentless_bones().size() + skel.get_bone_global_rest(1).origin.y
    var body = get_node("Model/Rig/Body")
    var skin = body.skin
    skin_class = skin.get_class()
    bind_count = skin.get_bind_count()
    bind_bone = skin.get_bind_bone(1)
    var script_skin_checks = skin.get_bind_pose(1).origin.y + skin.get_bind_name(1).length()
    var skel_by_path = body.get_node(body.get_skeleton_path())
    skeleton_resolved = skel_by_path.get_class()
    var player = get_node("Model/AnimationPlayer")
    player_class = player.get_class()
    has_wave = player.has_animation("Wave")
    animation_count = player.get_animation_list().size()
