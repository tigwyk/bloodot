extends CharacterBody3D

var ticks := 0

func _physics_process(_delta: float) -> void:
	ticks += 1
	if ticks != 2:
		return
	var world = get_world_3d()
	var space = world.direct_space_state
	var space_direct = world.get_direct_space_state()
	var ray = PhysicsRayQueryParameters3D.new()
	ray.from = Vector3(-10, 0, 0)
	ray.to = Vector3(30, 0, 0)
	ray.collision_mask = 1
	ray.exclude = []
	ray.collide_with_bodies = true
	ray.collide_with_areas = false
	ray.hit_from_inside = false
	ray.hit_back_faces = true
	var ray_from = ray.get_from()
	var ray_to = ray.get_to()
	var ray_mask = ray.get_collision_mask()
	var ray_exclude = ray.get_exclude()
	var ray_bodies = ray.is_collide_with_bodies_enabled()
	var ray_areas = ray.is_collide_with_areas_enabled()
	var ray_inside = ray.is_hit_from_inside_enabled()
	var ray_back = ray.is_hit_back_faces_enabled()
	ray.set_from(Vector3(-10, 0, 0))
	ray.set_to(Vector3(30, 0, 0))
	ray.set_collision_mask(1)
	ray.set_exclude([])
	ray.set_collide_with_bodies(true)
	ray.set_collide_with_areas(false)
	ray.set_hit_from_inside(false)
	ray.set_hit_back_faces(true)
	var ray_hit = space.intersect_ray(ray)
	var shape = BoxShape3D.new()
	shape.size = Vector3(4, 4, 4)
	var sq = PhysicsShapeQueryParameters3D.new()
	sq.shape = shape
	sq.transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 15, 0, 0)
	sq.motion = Vector3(0, 0, 0)
	sq.margin = 0.0
	sq.collision_mask = 1
	sq.exclude = []
	sq.collide_with_bodies = true
	sq.collide_with_areas = false
	var sq_shape = sq.get_shape()
	var sq_transform = sq.get_transform()
	var sq_motion = sq.get_motion()
	var sq_margin = sq.get_margin()
	var sq_mask = sq.get_collision_mask()
	var sq_exclude = sq.get_exclude()
	var sq_bodies = sq.is_collide_with_bodies_enabled()
	var sq_areas = sq.is_collide_with_areas_enabled()
	sq.set_shape(shape)
	sq.set_transform(Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 15, 0, 0))
	sq.set_motion(Vector3(0, 0, 0))
	sq.set_margin(0.0)
	sq.set_collision_mask(1)
	sq.set_exclude([])
	sq.set_collide_with_bodies(true)
	sq.set_collide_with_areas(false)
	var shape_hits = space.intersect_shape(sq)
	var collide_points = space.collide_shape(sq)
	var rest_info = space.get_rest_info(sq)
	var point = PhysicsPointQueryParameters3D.new()
	point.position = Vector3(15, 0, 0)
	point.collision_mask = 1
	point.exclude = []
	point.collide_with_bodies = true
	point.collide_with_areas = false
	var point_position = point.get_position()
	var point_mask = point.get_collision_mask()
	var point_exclude = point.get_exclude()
	var point_bodies = point.is_collide_with_bodies_enabled()
	var point_areas = point.is_collide_with_areas_enabled()
	point.set_position(Vector3(15, 0, 0))
	point.set_collision_mask(1)
	point.set_exclude([])
	point.set_collide_with_bodies(true)
	point.set_collide_with_areas(false)
	var point_hits = space.intersect_point(point)
	var collision = move_and_collide(Vector3(40, 0, 0), true)
	var collider_name := ""
	if collision != null:
		var collider = collision.get_collider()
		if collider != null:
			collider_name = str(collider.name)
		print("3d-collision ", collision.get_collision_count(), " ", collision.get_position(), " ", collision.get_normal(), " ", collision.get_travel(), " ", collision.get_remainder(), " ", collision.get_angle(), " ", collision.get_depth(), " ", collision.get_local_shape() != null, " ", collision.get_collider_id(), " ", collision.get_collider_shape(), " ", collision.get_collider_shape_index(), " ", collision.get_collider_velocity())
	print("3d ", space_direct != null, " ", not ray_hit.is_empty(), " ", ray_from.x, " ", ray_to.x, " ", ray_mask, " ", ray_exclude.size(), " ", ray_bodies, " ", ray_areas, " ", ray_inside, " ", ray_back, " ", sq_shape != null, " ", sq_transform.origin.x, " ", sq_motion.x, " ", sq_margin, " ", sq_mask, " ", sq_exclude.size(), " ", sq_bodies, " ", sq_areas, " ", shape_hits.size(), " ", collide_points.size(), " ", rest_info.size(), " ", point_position.x, " ", point_mask, " ", point_exclude.size(), " ", point_bodies, " ", point_areas, " ", point_hits.size(), " ", collider_name)
