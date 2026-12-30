extends Node

func _ready():
	print("gdextension-script")
	print("loaded-before=", GDExtensionManager.is_extension_loaded("res://ext/example.gdextension"))
	print("loaded-list=", GDExtensionManager.get_loaded_extensions())
	print("extension-null=", GDExtensionManager.get_extension("res://ext/example.gdextension") == null)
	print("load=", GDExtensionManager.load_extension("res://ext/example.gdextension"))
	print("from-function=", GDExtensionManager.load_extension_from_function("res://ext/example.gdextension", 0))
	print("reload=", GDExtensionManager.reload_extension("res://ext/example.gdextension"))
	print("unload=", GDExtensionManager.unload_extension("res://ext/example.gdextension"))
	print("constants=", GDExtensionManager.LOAD_STATUS_OK, ",", GDExtensionManager.LOAD_STATUS_FAILED, ",", GDExtensionManager.LOAD_STATUS_NOT_LOADED)
	var extension = GDExtension.new()
	print("extension=", extension.is_library_open(), ",", extension.get_minimum_library_initialization_level(), ",", extension is Resource)
