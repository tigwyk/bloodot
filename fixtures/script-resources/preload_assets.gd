extends Node

func run() -> void:
	var tex = preload("res://icon.png")
	var snd = preload("res://tone.wav")
	print("image ", tex.get_class(), " audio ", snd.get_class())
