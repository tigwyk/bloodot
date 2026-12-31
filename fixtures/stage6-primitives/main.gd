extends Control

var timer
var ticks = 0

func _ready():
	var cr = ColorRect.new()
	cr.name = "Rect"
	cr.position = Vector2(0, 0)
	cr.size = Vector2(4, 3)
	cr.color = Color(1, 0.5, 0, 1)
	add_child(cr)
	print("cr1=", int(round(cr.color.r * 10)), ",", int(round(cr.color.g * 10)), ",", int(round(cr.color.b * 10)), ",", int(round(cr.color.a * 10)), ",", cr.visible, ",", int(cr.size.x), ",", int(cr.size.y))
	cr.set_color(Color(0.25, 0.75, 0.5, 1))
	var cc = cr.get_color()
	print("cr2=", int(round(cc.r * 100)), ",", int(round(cc.g * 100)), ",", int(round(cc.b * 100)), ",", cr.get_class())

	var tex = load("res://texture.tres")
	print("tex=", tex != null, ",", tex.get_class())
	var sf = SpriteFrames.new()
	print("sf0=", sf.has_animation("default"), ",", sf.get_animation_names().size(), ",", int(sf.get_animation_speed("default")), ",", sf.get_animation_loop("default"), ",", sf.get_animation_loop_mode("default"), ",", sf.get_frame_count("default"))
	sf.add_animation("walk")
	sf.set_animation_speed("walk", 60.0)
	sf.set_animation_loop("walk", true)
	sf.add_frame("walk", tex)
	sf.add_frame("walk", tex, 1.0)
	sf.add_animation("once")
	sf.set_animation_speed("once", 60.0)
	sf.set_animation_loop("once", false)
	sf.add_frame("once", tex)
	print("sf1=", sf.has_animation("walk"), ",", sf.has_animation("once"), ",", sf.get_frame_count("walk"), ",", sf.get_animation_loop_mode("walk"), ",", sf.get_animation_loop_mode("once"), ",", int(sf.get_animation_speed("walk")), ",", sf.get_frame_duration("walk", 0) == 1.0, ",", sf.get_frame_texture("walk", 0) == tex)
	sf.set_frame("walk", 0, tex, 2.0)
	print("sf2=", sf.get_frame_duration("walk", 0) == 2.0)
	sf.duplicate_animation("walk", "copy")
	sf.rename_animation("copy", "renamed")
	print("sf3=", sf.has_animation("copy"), ",", sf.has_animation("renamed"), ",", sf.get_frame_count("renamed"))
	sf.remove_frame("renamed", 1)
	print("sf4=", sf.get_frame_count("renamed"))
	sf.remove_animation("renamed")
	print("sf5=", sf.has_animation("renamed"))
	sf.clear("walk")
	print("sf6=", sf.has_animation("walk"), ",", sf.has_animation("once"), ",", sf.get_frame_count("walk"))
	sf.clear_all()
	print("sf7=", sf.has_animation("default"), ",", sf.get_animation_names().size())
	sf.add_animation("walk")
	sf.set_animation_speed("walk", 60.0)
	sf.set_animation_loop_mode("walk", 1)
	sf.add_frame("walk", tex)
	sf.add_frame("walk", tex)
	sf.add_animation("loop")
	sf.set_animation_speed("loop", 60.0)
	sf.set_animation_loop_mode("loop", 1)
	sf.add_frame("loop", tex)
	sf.add_frame("loop", tex)
	sf.add_animation("once")
	sf.set_animation_speed("once", 60.0)
	sf.set_animation_loop_mode("once", 0)
	sf.add_frame("once", tex)
	sf.add_frame("once", tex)
	var raw = sf._get_animations()
	print("sf8=", raw.size())
	sf._set_animations(raw)
	print("sf9=", sf.get_animation_names().size())

	var anim = AnimatedSprite2D.new()
	anim.name = "Anim"
	anim.set_autoplay("loop")
	anim.sprite_frames = sf
	anim.set_sprite_frames(sf)
	anim.position = Vector2(8, 8)
	anim.offset = Vector2(0, 0)
	anim.centered = true
	anim.flip_h = false
	anim.flip_v = false
	anim.speed_scale = 1.0
	add_child(anim)
	anim.animation = "loop"
	anim.play("loop")
	print("anim0=", int(anim.position.x), ",", int(anim.position.y), ",", int(anim.offset.x), ",", int(anim.offset.y), ",", anim.centered, ",", anim.flip_h, ",", anim.flip_v, ",", anim.speed_scale == 1.0, ",", anim.get_class())
	print("anim1=", anim.get_animation(), ",", anim.is_playing(), ",", anim.get_playing_speed() == 1.0)
	anim.pause()
	print("anim2=", anim.is_playing(), ",", anim.get_playing_speed() == 0.0)
	anim.set_frame_and_progress(1, 0.5)
	print("anim3=", anim.get_frame(), ",", int(anim.get_frame_progress() * 10.0))
	anim.set_frame_progress(0.25)
	print("anim4=", int(anim.get_frame_progress() * 100.0))
	anim.set_speed_scale(1.0)
	print("anim5=", anim.get_speed_scale() == 1.0)
	anim.set_centered(true)
	anim.set_offset(Vector2(5, 6))
	anim.set_flip_h(false)
	anim.set_flip_v(false)
	print("anim6=", anim.is_centered(), ",", int(anim.get_offset().x), ",", int(anim.get_offset().y), ",", anim.is_flipped_h(), ",", anim.is_flipped_v())
	anim.set_frame(0)
	anim.play_backwards("loop")
	print("anim7=", anim.is_playing(), ",", anim.get_playing_speed() < 0.0)
	anim.stop()
	print("anim8=", anim.is_playing(), ",", anim.get_frame())
	print("anim9=", anim.get_autoplay(), ",", anim.get_sprite_frames() == sf)
	anim.animation = "loop"
	anim.set_animation("loop")
	anim.offset = Vector2(0, 0)
	anim.play("loop")

	var once = AnimatedSprite2D.new()
	once.name = "Once"
	once.position = Vector2(100, 100)
	var sf_once = SpriteFrames.new()
	sf_once.add_animation("once")
	sf_once.set_animation_speed("once", 60.0)
	sf_once.set_animation_loop_mode("once", 0)
	sf_once.add_frame("once", tex)
	sf_once.add_frame("once", tex)
	once.sprite_frames = sf_once
	once.animation = "once"
	add_child(once)
	once.play("once")

	var d = Node2D.new()
	d.name = "Deferred"
	d.position = Vector2(1, 2)
	add_child(d)
	d.set_deferred("position", Vector2(7, 8))
	print("defer=", int(d.position.x), ",", int(d.position.y))
	d.reset_physics_interpolation()
	print("reset=", int(d.position.x), ",", int(d.position.y))

	var vp = SubViewport.new()
	vp.name = "VP"
	vp.size = Vector2i(320, 180)
	add_child(vp)
	var probe = Node2D.new()
	probe.name = "Probe"
	vp.add_child(probe)
	var vr = probe.get_viewport_rect()
	print("viewport=", int(vr.position.x), ",", int(vr.position.y), ",", int(vr.size.x), ",", int(vr.size.y))

	var look = Node3D.new()
	look.name = "Look"
	add_child(look)
	look.look_at_from_position(Vector3(0, 0, 5), Vector3(0, 0, 0), Vector3.UP)
	print("look1=", int(round(look.position.z)), ",", look.basis.z.dot(Vector3(0, 0, 1)) > 0.99, ",", look.basis.y.dot(Vector3(0, 1, 0)) > 0.99)
	look.look_at_from_position(Vector3(1, 2, 3), Vector3(1, 2, 0), Vector3.UP, true)
	print("look2=", int(round(look.position.y)), ",", look.basis.z.dot(Vector3(0, 0, -1)) > 0.99)

	get_tree().call_group("g", "ping", 1)
	get_tree().call_group_flags(1, "g", "ping", 2)
	print("groups=done")
	timer = get_tree().create_timer(0.05)
	var probe_timer = get_tree().create_timer(10.0)
	probe_timer.set_time_left(5.0)
	print("timers=", timer != null, ",", timer.get_class(), ",", timer.time_left > 0.0, ",", probe_timer.get_time_left() > 4.0, ",", timer.time_left < probe_timer.time_left)

func _process(_delta):
	ticks += 1
	if ticks == 1:
		get_node("Anim").animation = "walk"
	if ticks == 8:
		get_node("Anim").sprite_frames = SpriteFrames.new()
