extends Node

func run():
	print("res_exists=", FileAccess.file_exists("res://data.txt"), ",", FileAccess.file_exists("res://missing.txt"))
	var src = FileAccess.open("res://data.txt", FileAccess.READ)
	print("res_lines=", src.get_line(), ",", src.get_line())
	src.close()
	var missing = FileAccess.open("user://stage6-host-io-missing.dat", FileAccess.READ)
	print("missing=", missing == null, ",", FileAccess.get_open_error())

	var writer = FileAccess.open("user://stage6-host-io-user.txt", FileAccess.WRITE)
	writer.store_string("hello")
	writer.store_line("world")
	var keys = {"left": InputEventKey.new()}
	keys.left.device = 3
	keys.left.keycode = 65
	keys.left.physical_keycode = 66
	keys.left.pressed = true
	keys.left.alt_pressed = true
	print("store_var=", writer.store_var(keys, true))
	writer.close()

	var reader = FileAccess.open("user://stage6-host-io-user.txt", FileAccess.READ)
	print("line=", reader.get_line())
	print("var_key=", reader.get_var(true).left.keycode, ",", FileAccess.get_open_error())
	reader.close()

	var json = JSON.new()
	var status = json.parse("{\"b\":1,\"a\":[true,false,null,\"x\"]}")
	print("json_parse=", status, ",", JSON.stringify(json.get_data()))
	print("json_string=", JSON.stringify(json.get_data(), "  ", true))
	print("json_parse_string=", JSON.stringify(JSON.parse_string("[1,2,]")))
	print("json_default=", json.get_data()["b"])
	var bad = JSON.new()
	print("json_bad=", bad.parse("{bad"), ",", bad.get_error_message(), ",", bad.get_error_line())

	var cfg = ConfigFile.new()
	cfg.set_value("s", "vec", Vector2(1, 2))
	cfg.set_value("s", "arr", [1, "x"])
	print("cfg_save=", cfg.save("user://stage6-host-io.cfg"))
	var loaded = ConfigFile.new()
	print("cfg_load=", loaded.load("user://stage6-host-io.cfg"), ",", loaded.get_value("s", "vec", null), ",", loaded.get_value("s", "missing", 7))
	var raw = FileAccess.open("user://stage6-host-io.cfg", FileAccess.READ)
	var cfg_text = raw.get_line()
	raw.close()
	print("cfg_line=", cfg_text)
	var missing_cfg = ConfigFile.new()
	print("cfg_missing=", missing_cfg.load("user://stage6-host-io-missing.cfg"))
