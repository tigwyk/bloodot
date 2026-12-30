extends Node

func _ready():
	var server = NavigationServer2D
	var region = $Region
	var poly = region.get_navigation_polygon()
	var test_poly = NavigationPolygon.new()
	test_poly.set_vertices(poly.get_vertices())
	test_poly.add_polygon(poly.get_polygon(0))
	var params = NavigationPathQueryParameters2D.new()
	params.map = region.get_navigation_map()
	params.start_position = Vector2(10, 10)
	params.target_position = Vector2(90, 10)
	var result = NavigationPathQueryResult2D.new()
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
	region.navigation_polygon_changed.connect(_on_poly_changed)
	print("nav ready ", region.is_enabled(), " ", test_poly.get_polygon_count(), " ", poly.get_vertices().size())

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

func _on_poly_changed():
	pass
