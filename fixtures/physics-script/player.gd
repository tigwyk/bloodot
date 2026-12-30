extends CharacterBody2D

var ticks := 0
var hit_name := ""
var hit_count := 0

func _physics_process(_delta: float) -> void:
	ticks += 1
	if ticks == 2:
		var space = get_world_2d().direct_space_state
		var query := PhysicsRayQueryParameters2D.new()
		query.from = Vector2(-20, 0)
		query.to = Vector2(20, 0)
		query.collision_mask = 1
		var hit = space.intersect_ray(query)
		if not hit.is_empty():
			hit_name = str(hit["collider"].name)
			hit_count = 1
		velocity = Vector2(1200, 0)
		move_and_slide()
