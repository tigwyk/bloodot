extends CharacterBody3D

var ticks := 0
var hit_name := ""
var hit_count := 0

func _physics_process(_delta: float) -> void:
	ticks += 1
	if ticks == 2:
		var space = get_world_3d().direct_space_state
		var query := PhysicsRayQueryParameters3D.new()
		query.from = Vector3(-20, 0, 0)
		query.to = Vector3(20, 0, 0)
		query.collision_mask = 1
		var hit = space.intersect_ray(query)
		if not hit.is_empty():
			hit_name = str(hit["collider"].name)
			hit_count = 1
		velocity = Vector3(1200, 0, 0)
		move_and_slide()
