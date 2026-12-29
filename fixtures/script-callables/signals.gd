extends Node

signal ping(a, b)

class BaseThing extends Node:
	signal base_ping(x)

class ChildThing extends BaseThing:
	func ping_target() -> int:
		return 7

func cb1(a, b):
	print("cb1 ", a, b)

func cb2(a, b):
	print("cb2 ", a, b)

func run():
	print("declared ", has_signal("ping"), " ", has_signal("nope"))
	var got: Array = []
	var cb = func(a, b): got.append([a, b])
	ping.connect(cb)
	ping.emit(1, 2)
	print("emit ", got, " ", ping.has_connections(), " ", ping.is_connected(cb), " ", ping.get_connections().size())
	print("dup ", ping.connect(cb))
	ping.disconnect(cb)
	ping.disconnect(cb)
	print("disconnected ", ping.has_connections(), " ", ping.is_connected(cb))
	var oneshot = func(a, b): got.append(a + b)
	print("oneshot ", ping.connect(oneshot, CONNECT_ONE_SHOT))
	ping.emit(3, 4)
	ping.emit(5, 6)
	print("oneshot-done ", got, " ", ping.is_connected(oneshot), " ", ping.get_connections().size())
	var cb3 = func(a, b, c): got.append([a, b, c])
	var bound = cb3.bind(10)
	ping.connect(bound)
	ping.emit(7, 8)
	var conns = ping.get_connections()
	print("bound ", got, " ", conns[0]["flags"], " ", conns[0]["signal"] == ping, " ", conns[0]["callable"] == bound)
	ping.disconnect(bound)
	var sigval = self.ping
	var sigctor = Signal(self, "ping")
	print("sig ", ping.get_name(), " ", sigval.get_name(), " ", sigval.get_object() == self, " ", ping.get_object_id() > 0, " ", ping.is_null(), " ", Signal().is_null())
	sigctor.connect(cb1)
	sigval.emit(9, 10)
	sigctor.disconnect(cb1)
	connect("ping", cb2)
	print("obj-connect ", is_connected("ping", cb2), " ", has_connections("ping"), " ", get_signal_connection_list("ping").size())
	emit_signal("ping", 11, 12)
	disconnect("ping", cb2)
	print("obj-disconnect ", is_connected("ping", cb2))
	var defcb = func(a, b): print("deferred-signal ", a, b)
	print("deferred-connect ", connect("ping", defcb, CONNECT_ONE_SHOT | CONNECT_DEFERRED))
	emit_signal("ping", 13, 14)
	emit_signal("ping", 15, 16)
	print("deferred-connected ", is_connected("ping", defcb), " ", has_connections("ping"))
	var re = func(a, b):
		print("re ", a)
		ping.disconnect(cb2)
		if a < 2:
			ping.emit(a + 1, 0)
	ping.connect(re)
	ping.connect(cb2)
	ping.emit(1, 0)
	print("reentrant ", ping.is_connected(cb2))
	ping.disconnect(re)
	var child = ChildThing.new()
	print("inherited ", child.has_signal("base_ping"))
	child.base_ping.connect(func(x): print("base-cb ", x))
	child.base_ping.emit(42)
	var n = ChildThing.new()
	var n_cb = Callable(n, "get_class")
	var n_ref = n.ping_target
	ping.connect(n_ref)
	print("before-free ", n_cb.is_valid(), " ", n_ref.is_valid())
	n.free()
	print("freed ", n_cb.is_valid(), " ", n_ref.is_valid(), " ", n_ref.is_null(), " ", ping.is_connected(n_ref), " ", ping.has_connections())
