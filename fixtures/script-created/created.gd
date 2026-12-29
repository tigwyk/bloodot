extends Node

signal ping(value)
signal done

var result = 5

func _ready():
	print("created ready ", name, " ", get_parent().name)
	ping.emit(3)
	result += 6
	await get_tree().process_frame
	done.emit()

func _exit_tree():
	print("created exit ", name)
