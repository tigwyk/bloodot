extends Node

class Thing:
	func _to_string() -> String:
		return "thing"

func run():
	print(Vector2(1, 2), " ", Vector2.from_angle(0.0), " ", Vector2.ZERO)
	var v: Vector2 = Vector2(1, 2)
	v.x = 5
	v.y += 3
	print(v)
	print(Vector2i(1, 2), " ", Vector3(1, 2, 3), " ", Vector4(1, 2, 3, 4), " ", Color(1, 0, 0, 1))
	print(Rect2(1, 2, 3, 4), " ", Rect2(1, 2, 3, 4).end)
	print(Transform2D(0.5, Vector2(2, 3), 0.25, Vector2(4, 5)))
	print(Color(0.25, 0.5, 0.75, 1).to_html(), " ", Color.html("#ff0080"), " ", Color.from_hsv(0.5, 1, 1))
	print(PI, " ", Error.OK, " ", Vector2.ONE.x, " ", Transform2D.IDENTITY)
	var a: Array[int] = [1, 2]
	a.append(3)
	a.append_array([4, 5])
	a.reverse()
	print(a.size(), " ", a, " ", a.get_typed_builtin(), " ", a.has(3), " ", a.find(4))
	var b: Array[int] = a.duplicate()
	b.erase(5)
	print(b, " ", a == b)
	var d: Dictionary[String, int] = {"a": 1}
	d["b"] = 2
	print(d.size(), " ", d.get_typed_key_builtin(), " ", d.get_typed_value_builtin(), " ", d.get("b"), " ", d.has("a"))
	var p: PackedByteArray = PackedByteArray([1, 2, 255])
	print(p, " ", p.size(), " ", p.has(2), " ", p.hex_encode())
	var s: String = " Hello,World "
	print(s.strip_edges(), " ", s.strip_edges().split(","), " ", "abc".substr(1, 2), " ", "abc".to_upper())
	print("value=%d/%.2f" % [7, 1.5], " ", "a,b".join(["1", "2"]))
	print(range(3), " ", str(1, "x", true), " ", absf(-2.5), " ", mini(3, 1), " ", maxf(1.0, 2.0))
	print(clampf(2.0, 0.0, 1.0), " ", floori(2.9), " ", ceili(2.1), " ", roundi(2.5), " ", sqrt(9.0), " ", pow(2.0, 3.0))
	print(deg_to_rad(180.0), " ", rad_to_deg(PI), " ", sign(-2), " ", snappedf(1.26, 0.5), " ", is_equal_approx(1.0, 1.00001))
	print(char(65), " ", ord("A"), " ", Color8(255, 0, 0).r, " ", typeof(5), " ", type_string(2))
	print(type_exists("Vector2"), " ", is_same(1, 1), " ", is_instance_valid(null))
	var t = Thing.new()
	print(t, " ", str(t), " ", "%s" % t)
