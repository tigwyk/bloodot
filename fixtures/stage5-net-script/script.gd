extends Node

var total := 0
var summary := ""
var big_endian_after := true

func _ready() -> void:
	var buffer := StreamPeerBuffer.new()
	buffer.set_big_endian(false)
	buffer.set_big_endian(true)
	buffer.set_big_endian(false)
	buffer.put_u8(7)
	buffer.put_u16(258)
	buffer.put_half(1.5)
	buffer.put_string("ok")
	buffer.seek(0)
	var a := buffer.get_u8()
	var b := buffer.get_u16()
	var c := buffer.get_half()
	var text := buffer.get_string()
	var untouched := buffer.get_data_array()
	var copy := buffer.duplicate()
	var size_before := buffer.get_size()
	buffer.clear()
	big_endian_after = buffer.is_big_endian_enabled()
	total = a + b + int(c) + text.length()
	summary = text + ":" + str(untouched.size()) + ":" + str(copy.get_size()) + ":" + str(size_before) + ":" + str(buffer.get_size())
