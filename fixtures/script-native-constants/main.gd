extends Node

const SCRIPT_VALUE = 7
const NATIVE_VALUE = Node.PROCESS_MODE_ALWAYS
const CONNECT_FLAG = CONNECT_DEFERRED
enum LocalMode { LOCAL_A = 1, LOCAL_B = 2 }
const ENUM_SCRIPT = LocalMode.LOCAL_B
const ENUM_NATIVE = Node.ProcessMode.PROCESS_MODE_ALWAYS
const ENUM_BARE = ProcessMode.PROCESS_MODE_INHERIT

var typed_mode: Node.ProcessMode = Node.PROCESS_MODE_ALWAYS
var typed_notification: int = NOTIFICATION_READY

func _init():
	print("qualified ", Node.NOTIFICATION_READY, " ", Node.PROCESS_MODE_ALWAYS, " ", Object.CONNECT_DEFERRED)
	print("bare ", NOTIFICATION_READY, " ", PROCESS_MODE_ALWAYS, " ", CONNECT_DEFERRED, " ", NOTIFICATION_PREDELETE)
	print("enums ", Node.ProcessMode.PROCESS_MODE_ALWAYS, " ", ProcessMode.PROCESS_MODE_INHERIT, " ", ConnectFlags.CONNECT_ONE_SHOT, " ", Object.ConnectFlags.CONNECT_PERSIST)
	print("inherit ", Node2D.CLIP_CHILDREN_DISABLED, " ", Sprite2D.NOTIFICATION_READY, " ", CanvasItem.NOTIFICATION_DRAW, " ", Sprite2D.OversamplingWithScale.OVERSAMPLING_WITH_SCALE_DISABLED)
	print("consts ", SCRIPT_VALUE, " ", NATIVE_VALUE, " ", CONNECT_FLAG, " ", ENUM_SCRIPT, " ", ENUM_NATIVE, " ", ENUM_BARE)
	print("typed ", typed_mode, " ", typed_notification)

func _notification(what):
	if what == NOTIFICATION_READY:
		print("notify ready ", what)
		var cm = load("res://main.gd").get_script_constant_map()
		print("cm ", cm["SCRIPT_VALUE"], " ", cm["NATIVE_VALUE"], " ", cm["CONNECT_FLAG"], " ", cm["ENUM_NATIVE"], " ", cm["LocalMode"]["LOCAL_B"], " ", cm.has("NOTIFICATION_READY"))

func _ready():
	print("ready typed ", typed_mode, " ", process_mode)
	process_mode = Node.PROCESS_MODE_DISABLED
	print("process ", process_mode == Node.PROCESS_MODE_DISABLED, " ", get_process_mode() == Node.PROCESS_MODE_DISABLED)
