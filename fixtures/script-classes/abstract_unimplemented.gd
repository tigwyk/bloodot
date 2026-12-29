extends Node

@abstract
class Base extends Node:
	@abstract func value() -> int

class Broken extends Base:
	pass
