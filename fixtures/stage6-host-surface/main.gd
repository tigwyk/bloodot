extends Node


func blocked_actions() -> void:
	OS.alert("blocked")
	OS.kill(1)
	OS.shell_show_in_file_manager("res://")
	OS.shell_open("https://example.com")


func run() -> void:
	print("os_name=", OS.get_name(), ",", OS.has_feature("pc"), ",", OS.has_feature("web"))
	print("cmdline=", OS.get_cmdline_args().size(), ",", OS.is_debug_build(), ",", OS.get_executable_path())
	print("dirs=", OS.get_user_data_dir(), ",", OS.is_userfs_persistent(), ",", OS.get_data_dir(), ",", OS.get_config_dir(), ",", OS.get_cache_dir())
	print("ids=", OS.get_process_id(), ",", OS.get_main_thread_id(), ",", OS.get_thread_caller_id(), ",", OS.get_processor_count())
	print("memory=", OS.get_memory_info().size(), ",", OS.get_static_memory_usage(), ",", OS.get_static_memory_peak_usage())
	print("env=", OS.get_environment("PATH") == "", ",", OS.get_environment("NO_SUCH_ENV") == "")
	print("hardware=", OS.get_model_name(), ",", OS.get_processor_name(), ",", OS.get_unique_id())
	print("locale=", OS.get_locale(), ",", OS.get_locale_language(), ",", OS.get_granted_permissions().size())
	print("version=", OS.get_version(), ",", OS.get_distribution_name())
	print("fonts=", OS.get_system_fonts().size(), ",", OS.get_system_font_path("sans-serif"), ",", OS.get_system_font_path_for_text("sans-serif", "Hello").size())
	print("security=", OS.is_sandboxed(), ",", OS.get_entropy(8).size(), ",", OS.get_system_ca_certificates() == "")
	print("system_dirs=", OS.get_system_dir(0), ",", OS.get_system_dir(7))
	print("driver=", OS.get_video_adapter_driver_info().size())
	OS.open_midi_inputs()
	print("midi=", OS.get_connected_midi_inputs().size())
	OS.close_midi_inputs()

	print("display=", DisplayServer.get_name(), ",", DisplayServer.get_screen_count(), ",", DisplayServer.has_feature(0))
	print("screen=", DisplayServer.screen_get_dpi(), ",", DisplayServer.screen_get_scale(), ",", DisplayServer.screen_get_max_scale(), ",", DisplayServer.screen_get_refresh_rate())
	print("screen_area=", DisplayServer.get_display_safe_area(), ",", DisplayServer.screen_get_orientation())
	print("input=", DisplayServer.is_touchscreen_available(), ",", DisplayServer.virtual_keyboard_get_height(), ",", DisplayServer.is_dark_mode_supported(), ",", DisplayServer.is_dark_mode())
	print("accessibility=", DisplayServer.accessibility_screen_reader_active(), ",", DisplayServer.get_accent_color().to_html())
	var image = Image.create(4, 4, false, Image.FORMAT_RGBA8)
	DisplayServer.set_icon(image)
	DisplayServer.window_set_title("Host Surface")
	DisplayServer.window_request_attention()
	DisplayServer.window_move_to_foreground()
	DisplayServer.clipboard_set("clipboard text")
	print("clipboard=", DisplayServer.clipboard_get())
	DisplayServer.global_menu_add_submenu_item("_main", "Hello", "_main/Hello")
	DisplayServer.global_menu_add_item("_main/Hello", "World", null, null)
	DisplayServer.global_menu_add_separator("_main/Hello")
	print("menu=", DisplayServer.global_menu_get_item_count("_main/Hello"))
	DisplayServer.global_menu_remove_item("_main/Hello", 0)
	print("menu_after=", DisplayServer.global_menu_get_item_count("_main/Hello"))

	print("audio=", AudioServer.get_mix_rate(), ",", AudioServer.get_output_latency(), ",", AudioServer.get_driver_name(), ",", AudioServer.get_output_device(), ",", AudioServer.get_output_device_mix_rate())
	print("devices=", AudioServer.get_output_device_list().size(), ",", AudioServer.get_input_device_list().size())

	print("time=", Time.get_datetime_string_from_system(false, true), ",", Time.get_date_string_from_system(true), ",", Time.get_time_string_from_system(false))
	print("timezone=", Time.get_time_zone_from_system().size(), ",", Time.get_unix_time_from_system())
	print("time_ticks=", Time.get_ticks_msec(), ",", Time.get_ticks_usec(), ",", Time.get_datetime_dict_from_system().size(), ",", Time.get_date_dict_from_system().size(), ",", Time.get_time_dict_from_system().size())

	print("engine=", Engine.get_version_info()["string"], ",", Engine.get_architecture_name(), ",", Engine.is_editor_hint(), ",", Engine.is_in_physics_frame())
	print("render=", RenderingServer.get_current_rendering_method(), ",", RenderingServer.get_current_rendering_driver_name(), ",", RenderingServer.get_video_adapter_name(), ",", RenderingServer.get_video_adapter_vendor())
	print("render_info=", RenderingServer.get_video_adapter_type(), ",", RenderingServer.get_video_adapter_api_version())
	Input.vibrate_handheld(200)
