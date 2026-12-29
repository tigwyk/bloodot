extends RefCounted

func value() -> int:
	return ServiceA.value() + ServiceB.answer()
