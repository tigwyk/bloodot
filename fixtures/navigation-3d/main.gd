extends Node

func _ready():
	var server = NavigationServer3D
	var region = $Region
	var nav_mesh = region.get_navigation_mesh()
	var test_mesh = NavigationMesh.new()
	test_mesh.set_vertices(nav_mesh.get_vertices())
	test_mesh.add_polygon(nav_mesh.get_polygon(0))
	var params = NavigationPathQueryParameters3D.new()
	params.map = region.get_navigation_map()
	params.start_position = Vector3(10, 0, 10)
	params.target_position = Vector3(90, 0, 10)
	var result = NavigationPathQueryResult3D.new()
	server.query_path(params, result)
	var rid = server.map_create()
	server.free_rid(rid)
	var agent = $Walker/Agent
	agent.path_changed.connect(_on_path_changed)
	agent.target_reached.connect(_on_target)
	agent.waypoint_reached.connect(_on_waypoint)
	agent.link_reached.connect(_on_link)
	agent.navigation_finished.connect(_on_finished)
	agent.velocity_computed.connect(_on_velocity)
	region.navigation_mesh_changed.connect(_on_mesh_changed)
	print("nav3d ready ", region.is_enabled(), " ", test_mesh.get_polygon_count(), " ", nav_mesh.get_vertices().size())

func _on_path_changed():
	pass

func _on_target():
	pass

func _on_waypoint(_details):
	pass

func _on_link(_details):
	pass

func _on_finished():
	pass

func _on_velocity(_safe_velocity):
	pass

func _on_mesh_changed():
	pass
