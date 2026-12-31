extends Node


func run() -> void:
	var tree = get_node("Tree") as Tree
	var root: TreeItem = tree.create_item()
	root.set_text(0, "Root")
	var child: TreeItem = tree.create_item(root)
	child.set_text(0, "Child")
	root.add_button(0, null, -1, false, "tip")
	root.set_checked(0, true)
	root.set_selectable(0, false)
	root.set_metadata(0, "meta")
	root.set_custom_color(0, Color(1, 0.25, 0.5, 1))
	print("tree_color=", root.get_custom_color(0).r)
	print("tree_root=", tree.get_root() == root, ",", root.get_text(0), ",", root.get_child_count(), ",", root.get_children().size(), ",", root.get_button_count(0))
	print("tree_item=", root.is_checked(0), ",", root.is_selectable(0), ",", root.get_metadata(0), ",", child.get_parent() == root)
	tree.set_selected(child, 0)
	var selected = tree.get_selected()
	print("tree_selected=", selected == child, ",", tree.get_selected_column())
	tree.set_column_title(0, "Column")
	print("tree_column=", tree.get_column_title(0))
	tree.set_columns(2)
	print("tree_columns=", tree.get_columns())
	tree.set_select_mode(0)
	tree.set_column_titles_visible(true)
	print("tree_modes=", tree.get_select_mode())
	child.set_collapsed(0, true)
	child.set_disable_folding(0, false)
	child.set_custom_minimum_height(20)
	print("tree_item_modes=", child.is_collapsed(0), ",", child.get_custom_minimum_height())
	tree.set_hide_root(true)
	print("tree_hidden=", tree.is_root_hidden())
	tree.deselect_all()
	print("tree_deselected=", tree.get_selected() == null)
	tree.clear()
	print("tree_cleared=", tree.get_root() == null)

	var list = get_node("ItemList") as ItemList
	list.add_item("One")
	list.add_item("Two")
	list.set_item_text(1, "Second")
	list.set_item_disabled(0, true)
	list.set_item_selectable(0, false)
	list.set_select_mode(1)
	list.set_fixed_icon_size(Vector2i(16, 16))
	list.select(1)
	print("list=", list.get_item_count(), ",", list.get_item_text(1), ",", list.is_item_disabled(0), ",", list.is_item_selectable(0), ",", list.is_selected(1), ",", list.get_selected_items().size(), ",", list.get_select_mode(), ",", list.get_fixed_icon_size())
	print("list_item=", list.is_item_selectable(0))
	list.deselect(1)
	print("list_deselected=", list.is_selected(1))
	list.set_item_count(1)
	print("list_count=", list.get_item_count())
	list.clear()
	print("list_cleared=", list.get_item_count())

	var option = get_node("Option") as OptionButton
	option.add_item("First", 10)
	option.add_item("Second", 20)
	option.set_item_text(1, "Second!")
	option.set_item_id(0, 11)
	option.set_item_disabled(0, true)
	print("option=", option.get_item_count(), ",", option.get_item_text(0), ",", option.get_item_id(1), ",", option.is_item_disabled(0))
	option.select(1)
	print("option_selected=", option.get_selected(), ",", option.get_selected_id())
	option.clear()
	print("option_cleared=", option.get_item_count())

	var menu = get_node("Menu") as MenuButton
	menu.set_item_count(2)
	print("menu=", menu.get_item_count())
	menu.set_disable_shortcuts(true)
	menu.show_popup()

	var text_edit = get_node("Text") as TextEdit
	text_edit.set_text("alpha\nbeta")
	text_edit.set_editable(true)
	text_edit.set("placeholder_text", "hint")
	print("text=", text_edit.get_text(), ",", text_edit.get_line_count(), ",", text_edit.get_line(1), ",", text_edit.is_editable(), ",", text_edit.get("placeholder_text"))
	text_edit.set_line(1, "gamma")
	text_edit.insert_text_at_caret("!")
	print("text_after=", text_edit.get_line(1), ",", text_edit.get_text().ends_with("!"), ",", text_edit.has_selection())
	text_edit.select_all()
	text_edit.deselect()
	text_edit.clear()
	print("text_clear=", text_edit.get_text() == "")

	var code = get_node("Code") as CodeEdit
	code.set_text("func f():")
	print("code=", code.get_line_count(), ",", code.get_text())

	var fold = get_node("Fold") as FoldableContainer
	fold.set_title("Folded")
	fold.fold()
	print("fold=", fold.get_title(), ",", fold.is_folded())
	fold.expand()
	print("fold_expanded=", fold.is_folded())
	fold.set_folded(false)
	print("fold_set=", fold.is_folded())
	fold.set_title_position(1)
	print("fold_position=", fold.get_title_position())

	var tab = get_node("Tab") as TabContainer
	tab.set_tab_title(0, "First Tab")
	print("tab=", tab.get_tab_count(), ",", tab.get_tab_title(0))
	tab.set_current_tab(1)
	print("tab_current=", tab.get_current_tab())

	var split = get_node("Split") as SplitContainer
	split.set_split_offset(12)
	split.clamp_split_offset()
	print("split=", split.get_split_offset())
	split.set_split_offset(0)

	var link = get_node("Link") as LinkButton
	link.set_text("Link Text")
	link.set_underline_mode(1)
	link.set_uri("https://example.com")
	print("link=", link.get_text(), ",", link.get_underline_mode(), ",", link.get_uri())

	var check = get_node("Check") as CheckBox
	check.set_text("Checked Box")
	print("check=", check.get_text())
	var check_button = get_node("CheckBtn") as CheckButton
	check_button.set_text("Checked Button")
	print("check_button=", check_button.get_text(), ",", check_button.button_group == null)

	var color = get_node("Color") as ColorPickerButton
	color.set_pick_color(Color(0.5, 0.25, 0.125, 1))
	color.set_edit_alpha(false)
	print("color=", color.get_pick_color().r, ",", color.is_editing_alpha())

	var slider = get_node("HSlider") as HSlider
	slider.set_value(42)
	print("slider=", slider.get_value())

	var spin = get_node("Spin") as SpinBox
	spin.set_prefix("Pre")
	spin.set_suffix("Suf")
	spin.set_editable(true)
	print("spin=", spin.get_prefix(), ",", spin.get_suffix(), ",", spin.is_editable())

	var progress = get_node("TextureProgress") as TextureProgressBar
	progress.set_fill_mode(2)
	progress.set_nine_patch_stretch(true)
	print("progress=", progress.get_fill_mode(), ",", progress.get_nine_patch_stretch())

	var rich = get_node("Rich") as RichTextLabel
	rich.set_text("a")
	rich.append_text("b")
	print("rich=", rich.get_text())

	var graph = get_node("Graph") as GraphEdit
	graph.set_zoom(1.5)
	graph.set_scroll_offset(Vector2(4, 8))
	print("graph=", graph.get_zoom(), ",", graph.get_scroll_offset())
	var frame = graph.get_node("Frame") as GraphFrame
	frame.set_title("Frame Title")
	print("frame=", frame.get_title())
	var node = graph.get_node("Node") as GraphNode
	node.set_title("Node Title")
	node.set_position_offset(Vector2(8, 16))
	print("graph_node=", node.get_title(), ",", node.get_position_offset(), ",", node.is_selected())
	node.set_selected(true)
	print("graph_selected=", node.is_selected())

	var group = link.button_group
	print("group=", group.get_pressed_button() == null, ",", group.get_buttons().size(), ",", group.is_allow_unpress())
	group.set_allow_unpress(false)
	print("group_after=", group.is_allow_unpress())

	var fold_group = fold.foldable_group
	print("fold_group=", fold_group.get_expanded_container() == null, ",", fold_group.get_containers().size(), ",", fold_group.is_allow_folding_all())
	fold_group.set_allow_folding_all(false)
	print("fold_group_after=", fold_group.is_allow_folding_all())
	fold.set_foldable_group(fold_group)
	print("fold_group_set=", fold.get_foldable_group() == fold_group)

	var control = get_node("HSep") as Control
	control.set_scale(Vector2(1.5, 0.5))
	control.set_rotation_degrees(15)
	control.set_pivot_offset(Vector2(1, 2))
	control.set_deferred("visible", false)
	print("control=", control.get_scale(), ",", control.get_rotation_degrees(), ",", control.get_pivot_offset())
	control.set_script(null)

	var highlighter = code.syntax_highlighter as CodeHighlighter
	highlighter.set_keyword_colors({"func": Color(1, 0.5, 0.25, 1)})
	highlighter.set_member_keyword_colors({})
	print("highlighter=", highlighter.get_keyword_colors().size(), ",", highlighter.get_member_keyword_colors().size())
	highlighter.clear_keyword_colors()
	highlighter.clear_member_keyword_colors()
	print("highlighter_cleared=", highlighter.get_keyword_colors().size())
