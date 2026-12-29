class_name NamedRoot
extends RefCounted

func run():
	print("named ", self is NamedRoot, " ", self is RefCounted, " ", self is Object, " ", get_class())
