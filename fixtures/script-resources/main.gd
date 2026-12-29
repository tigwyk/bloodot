extends Node
signal declared(amount: int, label)
enum Palette { RED = 1, BLUE = 4 }
const GREETING = "hello"
const COUNT: int = 3
@export var amount: int = 7
var untyped

@rpc("any_peer", "call_local", "reliable")
func rpc_fn(a: int, b: String = "x") -> int:
	return a

@rpc
func bare_rpc() -> void:
	pass

@rpc("authority", "call_remote", "unreliable")
func other_rpc() -> void:
	pass

func hello() -> String:
	return "hi"

func run_reflection() -> void:
	var s = get_script()
	print("class ", s.get_class(), " source ", s.has_source_code(), " len ", s.get_source_code().length())
	print("ibase ", s.get_instance_base_type(), " gname ", s.get_global_name(), " base_null ", s.get_base_script() == null)
	print("flags ", s.is_abstract(), " ", s.is_tool(), " ", s.can_instantiate())
	print("instance ", s.instance_has(self), " ", s.instance_has(null))
	print("has ", s.has_script_method("hello"), " ", s.has_script_method("nope"), " ", s.has_script_signal("declared"), " ", s.has_script_signal("nope"))
	var methods = s.get_script_method_list()
	var names = []
	for m in methods:
		names.append(str(m["name"]))
	print("methods ", names)
	var props = s.get_script_property_list()
	for p in props:
		print("prop ", p["name"], " ", p["type"], " ", p["usage"])
	var sigs = s.get_script_signal_list()
	print("signal ", sigs[0]["name"], " ", sigs[0]["args"][0]["name"], " ", sigs[0]["args"][0]["type"], " ", sigs[0]["args"][1]["type"])
	var cm = s.get_script_constant_map()
	var color_map = cm["Palette"]
	print("consts ", cm["GREETING"], " ", cm["COUNT"], " ", color_map["RED"], " ", color_map["BLUE"])
	var rc = s.get_rpc_config()
	print("rpc ", rc["rpc_fn"]["rpc_mode"], " ", rc["rpc_fn"]["call_local"], " ", rc["rpc_fn"]["transfer_mode"])
	print("bare ", rc["bare_rpc"].has("call_local"), " ", rc["bare_rpc"]["rpc_mode"])
	print("other ", rc["other_rpc"]["rpc_mode"], " ", rc["other_rpc"]["call_local"], " ", rc["other_rpc"]["transfer_mode"])
