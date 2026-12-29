class_name Foo
extends RefCounted

const CONST = 42
enum Kind { ALPHA = 1, BETA = 2 }
static var count: int = 7

static func static_fn(x: int) -> int:
	return x + 3

func hi() -> String:
	return "hi-foo"
