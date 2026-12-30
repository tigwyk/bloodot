extends Node3D

var glb_class = ""
var glb_inst_root = ""
var glb_child_count = 0
var glb_instance = null

func _ready():
    var packed = load("res://model.glb")
    glb_class = packed.get_class()
    glb_instance = packed.instantiate()
    glb_inst_root = glb_instance.name
    glb_child_count = glb_instance.get_child_count()
