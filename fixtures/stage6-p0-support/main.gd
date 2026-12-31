extends Node


func _ready() -> void:
	var marker = $Marker
	print("marker=", marker.gizmo_extents, ",", marker.get_gizmo_extents())
	marker.set_gizmo_extents(9.0)
	print("marker2=", marker.gizmo_extents)

	var notifier = $Notifier
	print("notifier=", notifier.rect, ",", notifier.show_rect, ",", notifier.is_showing_rect(), ",", notifier.is_on_screen())
	notifier.set_rect(Rect2(2, 3, 4, 5))
	notifier.set_show_rect(false)
	print("notifier2=", notifier.get_rect(), ",", notifier.show_rect, ",", notifier.is_showing_rect())

	var grid = $Grid
	print("grid=", grid.mesh_library, ",", grid.cell_size, ",", grid.cell_octant_size, ",", grid.cell_scale, ",", grid.cell_center_x, ",", grid.cell_center_y, ",", grid.cell_center_z)
	print("grid2=", grid.collision_layer, ",", grid.collision_mask, ",", grid.collision_priority, ",", grid.collision_visibility_mode, ",", grid.bake_navigation, ",", grid.debug_show_octants, ",", grid.debug_octant_color)
	print("grid3=", grid.get_mesh_library(), ",", grid.get_cell_size(), ",", grid.get_cell_item(Vector3i(0, 0, 0)), ",", grid.get_cell_item_orientation(Vector3i(0, 0, 0)), ",", grid.get_used_cells())

	var bar = $Bar
	print("bar=", bar.min_value, ",", bar.max_value, ",", bar.step, ",", bar.page, ",", bar.value, ",", bar.ratio, ",", bar.exp_edit, ",", bar.rounded, ",", bar.allow_greater, ",", bar.allow_lesser)
	print("bar2=", bar.get_value(), ",", bar.get_min(), ",", bar.get_max(), ",", bar.get_step(), ",", bar.get_page(), ",", bar.get_as_ratio(), ",", bar.is_using_rounded_values(), ",", bar.is_ratio_exp(), ",", bar.is_greater_allowed(), ",", bar.is_lesser_allowed())
	bar.set_min(1.0)
	bar.set_max(11.0)
	bar.set_step(0.5)
	bar.set_page(2.0)
	bar.set_value(6.0)
	bar.set_value_no_signal(7.0)
	bar.set_fill_mode(2)
	bar.show_percentage = true
	bar.indeterminate = true
	print("bar3=", bar.value, ",", bar.get_fill_mode(), ",", bar.get_fill_mode(), ",", bar.is_percentage_shown(), ",", bar.is_indeterminate(), ",", bar.fill_mode, ",", bar.show_percentage, ",", bar.indeterminate)

	var rich = $Rich
	print("rich=", rich.bbcode_enabled, ",", rich.text, ",", rich.fit_content, ",", rich.scroll_active, ",", rich.horizontal_alignment, ",", rich.vertical_alignment, ",", rich.autowrap_mode)
	rich.set_text("abc")
	rich.add_text("def")
	print("rich2=", rich.text, ",", rich.get_parsed_text())
	rich.clear()
	print("rich3=", rich.text)

	var action = InputEventAction.new()
	action.action = &"ui_accept"
	action.pressed = true
	action.strength = 0.5
	action.event_index = 2
	print("action=", action.action, ",", action.pressed, ",", action.strength, ",", action.event_index)
	var shortcut = Shortcut.new()
	shortcut.events = [action]
	print("shortcut=", shortcut.events.size())
	var library = MeshLibrary.new()
	print("library=", library.get_class())
