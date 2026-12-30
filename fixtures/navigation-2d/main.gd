extends Node

func _ready():
	var server = NavigationServer2D
	print("nav maps ", server.get_maps().size())
	var region = $Region
	var source = region.get_navigation_polygon()
	var poly = NavigationPolygon.new()
	poly.set_vertices(source.get_vertices())
	poly.add_polygon(source.get_polygon(0))
	print("nav poly ", poly.get_polygon_count(), " ", poly.get_polygon(0))
	var params = NavigationPathQueryParameters2D.new()
	params.map = 1
	params.start_position = Vector2(10, 10)
	params.target_position = Vector2(90, 10)
	var result = NavigationPathQueryResult2D.new()
	server.query_path(params, result)
	print("nav path ", result.path.size(), " ", result.path_length)
	var agent = $Walker/Agent
	agent.path_changed.connect(_on_path_changed)
	agent.target_reached.connect(_on_target)
	agent.waypoint_reached.connect(_on_waypoint)
	agent.link_reached.connect(_on_link)
	agent.navigation_finished.connect(_on_finished)
	agent.velocity_computed.connect(_on_velocity)
	region.navigation_polygon_changed.connect(_on_poly_changed)
	var rid = server.map_create()
	server.map_set_active(rid, true)
	server.free_rid(rid)

func _on_path_changed():
	print("nav signal path_changed")

func _on_target():
	print("nav signal target_reached")

func _on_waypoint(details):
	print("nav signal waypoint_reached")

func _on_link(details):
	print("nav signal link_reached")

func _on_finished():
	print("nav signal navigation_finished")

func _on_velocity(safe_velocity):
	print("nav signal velocity_computed ", safe_velocity.x, " ", safe_velocity.y)

func _on_poly_changed():
	print("nav signal polygon_changed")
