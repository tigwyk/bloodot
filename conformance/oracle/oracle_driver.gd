extends SceneTree

# Godot-side oracle driver for Bloodot scenario conformance.
# It executes the same scenario vocabulary using public Godot APIs and writes a JSONL trace
# with the same field order and normalization as the Blood runtime.

const SCHEMA_VERSION := 1

var _steps: Array = []
var _step_index := 0
var _pending_frames := 0
var _frames := 0
var _process_delta := 1.0 / 60.0
var _vars := {}
var _rid_ids := {}
var _trace_lines: Array[String] = []
var _out_path := ""
var _root_node: Node = null
var _started := false
var _finished := false
var _effective_main_scene := ""
var _watch_sinks: Array = []
var _signal_counts: Dictionary = {}
var _waiting_signal: String = ""
var _wait_signal_initial: int = 0
var _capture_dir: String = ""
var _capture_names: Dictionary = {}
var _audio_resources: Dictionary = {}
var _pending_inputs: Array = []
var _script_logger = null
var _logger_active := false
var _in_logger := false
var _last_script_error := ""


class WatchSink extends RefCounted:
	var driver
	var label: String

	func record(_a = null, _b = null, _c = null, _d = null) -> void:
		driver._record_watched_signal(label)


class PhysicsSignalSink extends RefCounted:
	var driver
	var label: String

	func record(other = null, _d = null) -> void:
		driver._record_physics_signal(label, other)


class ScriptCaptureLogger extends Logger:
	var driver

	func _log_message(message: String, error: bool) -> void:
		if driver != null:
			driver._capture_log_message(message, error)

	func _log_error(
		function: String,
		file: String,
		line: int,
		code: String,
		rationale: String,
		editor_notify: bool,
		error_type: int,
		script_backtraces: Array[ScriptBacktrace]
	) -> void:
		if driver != null:
			driver._capture_log_error(function, file, line, code, rationale, editor_notify, error_type)


class ProbeNode extends Node:
	var driver
	var label: String

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PARENTED:
			driver._record_probe(label, "parented")
		elif what == NOTIFICATION_POST_ENTER_TREE:
			driver._record_probe(label, "post_enter_tree")
		elif what == NOTIFICATION_UNPARENTED:
			driver._record_probe(label, "unparented")
		elif what == NOTIFICATION_PREDELETE:
			driver._record_probe(label, "predelete")

	func _enter_tree() -> void:
		driver._record_probe(label, "enter_tree")

	func _ready() -> void:
		driver._record_probe(label, "ready")

	func _exit_tree() -> void:
		driver._record_probe(label, "exit_tree")

	func _process(_delta: float) -> void:
		driver._record_probe(label, "process")

	func _physics_process(_delta: float) -> void:
		driver._record_probe(label, "physics_process")


func _record_watched_signal(label: String) -> void:
	_trace_lines.append('{"v":1,"event":"signal_emitted","name":' + _js(label) + "}")
	var current: int = int(_signal_counts.get(label, 0))
	_signal_counts[label] = current + 1


func _record_physics_signal(label: String, other) -> void:
	var other_path := ""
	if other != null and typeof(other) == TYPE_OBJECT and is_instance_valid(other) and other is Node:
		other_path = str(other.get_path())
	_trace_lines.append(
		'{"v":1,"event":"physics_signal","name":' + _js(label)
		+ ',"other":' + _js(other_path) + "}"
	)
	var current: int = int(_signal_counts.get(label, 0))
	_signal_counts[label] = current + 1


func _record_probe(label: String, phase: String) -> void:
	_trace_lines.append(
		'{"v":1,"event":"probe","frame":' + str(_frames)
		+ ',"label":' + _js(label)
		+ ',"phase":' + _js(phase) + "}"
	)


func _initialize() -> void:
	var scenario_path := ""
	_out_path = ""
	_effective_main_scene = ""
	_capture_dir = ""
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		var arg := args[i]
		if arg == "--scenario" and i + 1 < args.size():
			scenario_path = args[i + 1]
			i += 2
		elif arg == "--out" and i + 1 < args.size():
			_out_path = args[i + 1]
			i += 2
		elif arg == "--scene-override" and i + 1 < args.size():
			_effective_main_scene = args[i + 1]
			i += 2
		elif arg == "--capture-dir" and i + 1 < args.size():
			_capture_dir = args[i + 1]
			i += 2
		else:
			i += 1
	if scenario_path == "":
		_startup_fail("scenario.malformed", "oracle driver requires --scenario <file>", 2)
		return
	if _out_path == "":
		_startup_fail("scenario.malformed", "oracle driver requires --out <file>", 2)
		return
	var file := FileAccess.open(scenario_path, FileAccess.READ)
	if file == null:
		_startup_fail("scenario.file_missing", "scenario file '" + scenario_path + "' not found", 1)
		return
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_startup_fail("scenario.malformed", "scenario is not a JSON object", 2)
		return
	var raw_schema = parsed.get("schema")
	if typeof(raw_schema) != TYPE_INT and typeof(raw_schema) != TYPE_FLOAT:
		_startup_fail("scenario.malformed", "scenario field 'schema' must be an integer", 2)
		return
	if int(raw_schema) != SCHEMA_VERSION:
		_startup_fail("scenario.schema_unsupported", "unsupported scenario schema " + str(int(raw_schema)), 3)
		return
	if typeof(parsed.get("name")) != TYPE_STRING or str(parsed.get("name")) == "":
		_startup_fail("scenario.malformed", "scenario requires field 'name'", 2)
		return
	var raw_steps = parsed.get("steps")
	if typeof(raw_steps) != TYPE_ARRAY:
		_startup_fail("scenario.malformed", "scenario field 'steps' must be an array", 2)
		return
	_steps = raw_steps
	_trace_lines.append('{"v":1,"event":"run_started","mode":"headless"}')
	var project_name := str(ProjectSettings.get_setting("application/config/name", ""))
	var main_scene := str(ProjectSettings.get_setting("application/run/main_scene", ""))
	if _effective_main_scene == "":
		_effective_main_scene = main_scene
	else:
		main_scene = _effective_main_scene
	_trace_lines.append(
		'{"v":1,"event":"project_loaded","project":'
		+ _js(project_name)
		+ ',"main_scene":'
		+ _js(main_scene)
		+ "}"
	)
	_register_project_uids()
	_script_logger = ScriptCaptureLogger.new()
	_script_logger.driver = self
	OS.add_logger(_script_logger)
	_logger_active = true


func _detach_logger() -> void:
	_logger_active = false
	if _script_logger != null:
		OS.remove_logger(_script_logger)
		_script_logger = null


func _capture_log_message(message: String, error: bool) -> void:
	if not _logger_active or _in_logger or error:
		return
	_in_logger = true
	var text := message
	if text.ends_with("\n"):
		text = text.substr(0, text.length() - 1)
	_trace_lines.append('{"v":1,"event":"script_output","text":' + _js(text) + "}")
	_in_logger = false


func _capture_log_error(
	function: String,
	file: String,
	line: int,
	code: String,
	rationale: String,
	_editor_notify: bool,
	error_type: int
) -> void:
	if not _logger_active or _in_logger:
		return
	if not (file.begins_with("res://") or file.begins_with("gdscript://")):
		return
	var is_parse := code.begins_with("Parse Error")
	if error_type != 2 and not is_parse and not function.begins_with("GDScript::"):
		return
	_in_logger = true
	var phase := "parse" if is_parse or function == "GDScript::reload" or function == "GDScript::compile" else "runtime"
	var diag_code := "script.parse_error" if phase == "parse" else "script.runtime_error"
	var diag_path := file
	if diag_path.begins_with("gdscript://"):
		diag_path = "res://" + diag_path.substr(11)
	var fn_name := ""
	if phase != "parse":
		if function.begins_with("GDScript::"):
			var stripped := function.substr(10)
			if stripped != "" and stripped != "reload" and stripped != "compile":
				fn_name = stripped
		elif function != "":
			fn_name = function
	var message := rationale
	if message == "":
		message = code
	if message.begins_with("Parse Error: "):
		message = message.substr(13)
	_trace_lines.append(
		'{"v":1,"event":"script_diagnostic","phase":' + _js(phase)
		+ ',"severity":"error","code":' + _js(diag_code)
		+ ',"path":' + _js(diag_path)
		+ ',"line":' + str(line)
		+ ',"column":0'
		+ ',"function":' + _js(fn_name)
		+ ',"message":' + _js(message) + "}"
	)
	if phase == "parse":
		_last_script_error = diag_code
	_in_logger = false


func _process(delta: float) -> bool:
	_process_delta = delta
	if _finished:
		return true
	if not _started:
		_started = true
		_run_until_block()
		return _finished
	if _waiting_signal != "":
		_trace_lines.append('{"v":1,"event":"frame_finished","frame":' + str(_frames) + "}")
		_frames += 1
		var current: int = int(_signal_counts.get(_waiting_signal, 0))
		if current > _wait_signal_initial:
			_waiting_signal = ""
			_run_until_block()
			return _finished
		_flush_pending_inputs()
		_trace_lines.append('{"v":1,"event":"frame_started","frame":' + str(_frames) + "}")
		return false
	if _pending_frames > 0:
		_trace_lines.append('{"v":1,"event":"frame_finished","frame":' + str(_frames) + "}")
		_frames += 1
		_pending_frames -= 1
		if _pending_frames > 0:
			_flush_pending_inputs()
			_trace_lines.append('{"v":1,"event":"frame_started","frame":' + str(_frames) + "}")
			return false
		_run_until_block()
		return _finished
	_run_until_block()
	return _finished


func _wait_timer_frames(seconds: float) -> int:
	if seconds <= 0.0:
		return 0
	var ratio := seconds / _process_delta
	if ratio <= 0.0:
		return 0
	var nearest: float = round(ratio)
	var frames: float = nearest if abs(ratio - nearest) <= 0.000000001 else ceil(ratio)
	if frames <= 0.0:
		return 0
	return int(frames)


func _try_expected_error(err: Dictionary) -> bool:
	var next_index := _step_index + 1
	if next_index < _steps.size() and typeof(_steps[next_index]) == TYPE_DICTIONARY:
		var next_step = _steps[next_index]
		if _string_or_empty(next_step.get("action")) == "expect_diagnostic":
			if _string_or_empty(next_step.get("code")) == err["code"]:
				_trace_lines.append(
					'{"v":1,"event":"diagnostic","code":' + _js(err["code"]) + "}"
				)
				_step_index += 2
				return true
	_fatal(err["code"], err["message"], _exit_code_for(err["code"]))
	return false


func _run_until_block() -> void:
	while _step_index < _steps.size():
		var step = _steps[_step_index]
		if typeof(step) != TYPE_DICTIONARY:
			_fatal("scenario.malformed", "each scenario step must be a JSON object", 2)
			return
		var action = _string_or_empty(step.get("action"))
		if action == "":
			_fatal("scenario.malformed", "step requires field 'action'", 2)
			return
		if action == "advance_frames":
			if not _is_integer(step.get("count")):
				_fatal("scenario.malformed", "advance_frames field 'count' must be a non-negative integer", 2)
				return
			var count := int(step.get("count"))
			if count < 0:
				_fatal("scenario.malformed", "advance_frames field 'count' must be a non-negative integer", 2)
				return
			_step_index += 1
			if count > 0:
				_pending_frames = count
				_flush_pending_inputs()
				_trace_lines.append('{"v":1,"event":"frame_started","frame":' + str(_frames) + "}")
				return
			continue
		if action == "wait_timer":
			var seconds = step.get("seconds")
			if not _is_number(seconds) or float(seconds) < 0.0:
				_fatal("scenario.malformed", "wait_timer field 'seconds' must be a non-negative number", 2)
				return
			_step_index += 1
			var wait_frames := _wait_timer_frames(float(seconds))
			if wait_frames > 0:
				_pending_frames = wait_frames
				_flush_pending_inputs()
				_trace_lines.append('{"v":1,"event":"frame_started","frame":' + str(_frames) + "}")
				return
			continue
		if action == "wait_signal":
			var sig = step.get("signal")
			if typeof(sig) != TYPE_STRING or str(sig) == "":
				if not _try_expected_error(
					_err("scenario.malformed", "wait_signal requires field 'signal'")
				):
					return
				continue
			var label := str(sig)
			if not _signal_counts.has(label):
				if not _try_expected_error(
					_err(
						"scenario.argument_invalid",
						"wait_signal signal '" + label + "' is not watched"
					)
				):
					return
				continue
			_step_index += 1
			_waiting_signal = label
			_wait_signal_initial = int(_signal_counts[label])
			_flush_pending_inputs()
			_trace_lines.append('{"v":1,"event":"frame_started","frame":' + str(_frames) + "}")
			return
		var err = _execute_step(step, action)
		if err != null:
			if _try_expected_error(err):
				continue
			return
		_step_index += 1
	_finish_run()


func _execute_step(step: Dictionary, action: String):
	if action == "capture_frame":
		return _step_capture_frame(step)
	if action == "inject_input":
		return _step_inject_input(step)
	if action == "capture_audio":
		return _step_capture_audio(step)
	if action == "load_scene":
		var scene = step.get("scene")
		if typeof(scene) != TYPE_STRING or str(scene) == "":
			return _err("scenario.malformed", "load_scene requires field 'scene'")
		return _step_load_scene(str(scene))
	if action == "get_property":
		var prop = step.get("property")
		if typeof(prop) != TYPE_STRING or str(prop) == "":
			return _err("scenario.malformed", "get_property requires field 'property'")
		var target = _parse_target(step, action)
		if target == null:
			return _err("scenario.malformed", "get_property requires 'target' or 'target_var'")
		var into = _optional_string(step.get("into"))
		if into == null and step.has("into"):
			return _err("scenario.malformed", "get_property field 'into' must be a string")
		return _step_get_property(target, str(prop), into)
	if action == "set_property":
		var prop = step.get("property")
		if typeof(prop) != TYPE_STRING or str(prop) == "":
			return _err("scenario.malformed", "set_property requires field 'property'")
		var target = _parse_target(step, action)
		if target == null:
			return _err("scenario.malformed", "set_property requires 'target' or 'target_var'")
		var expr = _parse_value_expr(step, action)
		if expr == null:
			return _err("scenario.malformed", "set_property requires 'value' or 'value_var'")
		return _step_set_property(target, str(prop), expr)
	if action == "call":
		var method = step.get("method")
		if typeof(method) != TYPE_STRING or str(method) == "":
			return _err("scenario.malformed", "call requires field 'method'")
		var target = _parse_target(step, action)
		if target == null:
			return _err("scenario.malformed", "call requires 'target' or 'target_var'")
		var args = _parse_args(step, action)
		if args == null:
			return _err("scenario.malformed", "call field 'args' must be an array")
		var into = _optional_string(step.get("into"))
		if into == null and step.has("into"):
			return _err("scenario.malformed", "call field 'into' must be a string")
		return _step_call(target, str(method), args, into)
	if action == "alias":
		var from = step.get("from")
		var into = step.get("into")
		if typeof(from) != TYPE_STRING or str(from) == "" or typeof(into) != TYPE_STRING or str(into) == "":
			return _err("scenario.malformed", "alias requires string fields 'from' and 'into'")
		if not _vars.has(str(from)):
			return _err("scenario.variable_missing", "scenario variable '" + str(from) + "' is not defined")
		_vars[str(into)] = _vars[str(from)]
		return null
	if action == "set_var":
		var name = step.get("name")
		if typeof(name) != TYPE_STRING or str(name) == "":
			return _err("scenario.malformed", "set_var requires field 'name'")
		var expr = _parse_value_expr(step, action)
		if expr == null:
			return _err("scenario.malformed", "set_var requires 'value' or 'value_var'")
		var evaluated = _eval_expr(expr)
		if evaluated == null:
			return _err("scenario.variable_missing", "scenario variable is not defined")
		_vars[str(name)] = evaluated["value"]
		return null
	if action == "snapshot":
		var name = step.get("name")
		if typeof(name) != TYPE_STRING or str(name) == "":
			return _err("scenario.malformed", "snapshot requires field 'name'")
		return _step_snapshot(str(name), step)
	if action == "ui_state":
		var state_name = step.get("name")
		if typeof(state_name) != TYPE_STRING or str(state_name) == "":
			return _err("scenario.malformed", "ui_state requires field 'name'")
		return _step_ui_state(str(state_name))
	if action == "watch_signal":
		return _step_watch_signal(step)
	if action == "watch_physics_signal":
		return _step_watch_physics_signal(step)
	if action == "physics_raycast":
		return _step_physics_raycast(step)
	if action == "physics_point_query":
		return _step_physics_point_query(step)
	if action == "physics_shape_query":
		return _step_physics_shape_query(step)
	if action == "physics_raycast_3d":
		return _step_physics_raycast_3d(step)
	if action == "physics_point_query_3d":
		return _step_physics_point_query_3d(step)
	if action == "physics_shape_query_3d":
		return _step_physics_shape_query_3d(step)
	if action == "probe":
		return _step_probe(step)
	if action == "expect_diagnostic":
		return _err("scenario.malformed", "expect_diagnostic must immediately follow a failing step")
	if action == "instantiate":
		var class_value = step.get("class")
		if typeof(class_value) != TYPE_STRING or str(class_value) == "":
			return _err("scenario.malformed", "instantiate requires field 'class'")
		var into = _optional_string(step.get("into"))
		if into == null and step.has("into"):
			return _err("scenario.malformed", "instantiate field 'into' must be a string")
		var cls_name := str(class_value)
		if cls_name == "ConfigFile":
			if into != null:
				_vars[str(into)] = ConfigFile.new()
			return null
		if cls_name == "PCKPacker":
			if into != null:
				_vars[str(into)] = ClassDB.instantiate("PCKPacker")
			return null
		if cls_name == "StreamPeerBuffer":
			if into != null:
				_vars[str(into)] = StreamPeerBuffer.new()
			return null
		if cls_name == "Gradient":
			if into != null:
				_vars[str(into)] = Gradient.new()
			return null
		if cls_name == "Curve":
			if into != null:
				_vars[str(into)] = Curve.new()
			return null
		if cls_name == "Curve2D":
			if into != null:
				_vars[str(into)] = Curve2D.new()
			return null
		if cls_name == "Curve3D":
			if into != null:
				_vars[str(into)] = Curve3D.new()
			return null
		if cls_name == "CurveTexture":
			if into != null:
				_vars[str(into)] = CurveTexture.new()
			return null
		if cls_name == "CurveXYZTexture":
			if into != null:
				_vars[str(into)] = CurveXYZTexture.new()
			return null
		if cls_name == "GradientTexture1D":
			if into != null:
				_vars[str(into)] = GradientTexture1D.new()
			return null
		if cls_name == "ParticleProcessMaterial":
			if into != null:
				_vars[str(into)] = ParticleProcessMaterial.new()
			return null
		if cls_name == "CircleShape2D":
			if into != null:
				_vars[str(into)] = CircleShape2D.new()
			return null
		if cls_name == "RectangleShape2D":
			if into != null:
				_vars[str(into)] = RectangleShape2D.new()
			return null
		if cls_name == "CapsuleShape2D":
			if into != null:
				_vars[str(into)] = CapsuleShape2D.new()
			return null
		if cls_name == "SegmentShape2D":
			if into != null:
				_vars[str(into)] = SegmentShape2D.new()
			return null
		if cls_name == "WorldBoundaryShape2D":
			if into != null:
				_vars[str(into)] = WorldBoundaryShape2D.new()
			return null
		if cls_name == "BoxShape3D":
			if into != null:
				_vars[str(into)] = BoxShape3D.new()
			return null
		if cls_name == "SphereShape3D":
			if into != null:
				_vars[str(into)] = SphereShape3D.new()
			return null
		if cls_name == "CapsuleShape3D":
			if into != null:
				_vars[str(into)] = CapsuleShape3D.new()
			return null
		if cls_name == "CylinderShape3D":
			if into != null:
				_vars[str(into)] = CylinderShape3D.new()
			return null
		if cls_name == "WorldBoundaryShape3D":
			if into != null:
				_vars[str(into)] = WorldBoundaryShape3D.new()
			return null
		if cls_name == "Resource":
			if into != null:
				_vars[str(into)] = Resource.new()
			return null
		if cls_name == "PackedScene":
			if into != null:
				_vars[str(into)] = PackedScene.new()
			return null
		if cls_name == "WeakRef":
			if into != null:
				_vars[str(into)] = WeakRef.new()
			return null
		if cls_name in ["Node3D", "Camera3D", "MeshInstance3D", "DirectionalLight3D", "OmniLight3D", "SpotLight3D", "WorldEnvironment", "BoxMesh", "SphereMesh", "PlaneMesh", "QuadMesh", "CapsuleMesh", "CylinderMesh", "ArrayMesh", "StandardMaterial3D", "Environment", "Sky", "ProceduralSkyMaterial", "Path2D", "Path3D", "PathFollow2D", "PathFollow3D", "RayCast2D", "RayCast3D", "ShapeCast2D", "ShapeCast3D", "SpringArm3D", "RemoteTransform2D", "RemoteTransform3D", "CanvasModulate", "PointLight2D", "DirectionalLight2D", "LightOccluder2D"]:
			if into != null:
				_vars[str(into)] = ClassDB.instantiate(cls_name)
			return null
		if cls_name == "OccluderPolygon2D":
			if into != null:
				_vars[str(into)] = OccluderPolygon2D.new()
			return null
		if cls_name == "Node":
			if into != null:
				_vars[str(into)] = Node.new()
			return null
		if cls_name == "Node2D":
			if into != null:
				_vars[str(into)] = Node2D.new()
			return null
		if cls_name == "Animation":
			if into != null:
				_vars[str(into)] = Animation.new()
			return null
		if cls_name == "AnimationLibrary":
			if into != null:
				_vars[str(into)] = AnimationLibrary.new()
			return null
		if cls_name == "AnimationPlayer":
			if into != null:
				_vars[str(into)] = AnimationPlayer.new()
			return null
		if cls_name == "AnimationTree":
			if into != null:
				_vars[str(into)] = AnimationTree.new()
			return null
		if cls_name == "AnimationNodeBlendTree":
			if into != null:
				_vars[str(into)] = AnimationNodeBlendTree.new()
			return null
		if cls_name == "AnimationNodeAnimation":
			if into != null:
				_vars[str(into)] = AnimationNodeAnimation.new()
			return null
		if cls_name == "AnimationNodeBlend2":
			if into != null:
				_vars[str(into)] = AnimationNodeBlend2.new()
			return null
		if cls_name == "AnimationNodeStateMachine":
			if into != null:
				_vars[str(into)] = AnimationNodeStateMachine.new()
			return null
		if cls_name == "AnimationNodeStateMachineTransition":
			if into != null:
				_vars[str(into)] = AnimationNodeStateMachineTransition.new()
			return null
		if cls_name == "AnimationNodeStateMachinePlayback":
			if into != null:
				_vars[str(into)] = AnimationNodeStateMachinePlayback.new()
			return null
		if cls_name == "Sprite2D":
			if into != null:
				_vars[str(into)] = Sprite2D.new()
			return null
		if cls_name == "Camera2D":
			if into != null:
				_vars[str(into)] = Camera2D.new()
			return null
		if cls_name == "CanvasLayer":
			if into != null:
				_vars[str(into)] = CanvasLayer.new()
			return null
		if cls_name == "Timer":
			if into != null:
				_vars[str(into)] = Timer.new()
			return null
		if cls_name == "Window":
			if into != null:
				_vars[str(into)] = Window.new()
			return null
		if cls_name == "DisplayServer":
			if into != null:
				_vars[str(into)] = Engine.get_singleton("DisplayServer")
			return null
		if cls_name == "AudioServer":
			if into != null:
				_vars[str(into)] = Engine.get_singleton("AudioServer")
			return null
		if cls_name == "NavigationServer2D":
			if into != null:
				_vars[str(into)] = Engine.get_singleton("NavigationServer2D")
			return null
		if cls_name == "NavigationServer3D":
			if into != null:
				_vars[str(into)] = Engine.get_singleton("NavigationServer3D")
			return null
		if cls_name == "NavigationPolygon":
			if into != null:
				_vars[str(into)] = NavigationPolygon.new()
			return null
		if cls_name == "TileSet":
			if into != null:
				_vars[str(into)] = TileSet.new()
			return null
		if cls_name == "TileSetAtlasSource":
			if into != null:
				_vars[str(into)] = TileSetAtlasSource.new()
			return null
		if cls_name == "NavigationMesh":
			if into != null:
				_vars[str(into)] = NavigationMesh.new()
			return null
		if cls_name == "NavigationMeshSourceGeometryData3D":
			if into != null:
				_vars[str(into)] = NavigationMeshSourceGeometryData3D.new()
			return null
		if cls_name == "NavigationPathQueryParameters2D":
			if into != null:
				_vars[str(into)] = NavigationPathQueryParameters2D.new()
			return null
		if cls_name == "NavigationPathQueryResult2D":
			if into != null:
				_vars[str(into)] = NavigationPathQueryResult2D.new()
			return null
		if cls_name == "NavigationPathQueryParameters3D":
			if into != null:
				_vars[str(into)] = NavigationPathQueryParameters3D.new()
			return null
		if cls_name == "NavigationPathQueryResult3D":
			if into != null:
				_vars[str(into)] = NavigationPathQueryResult3D.new()
			return null
		if cls_name == "Input":
			if into != null:
				_vars[str(into)] = Input
			return null
		if cls_name == "InputMap":
			if into != null:
				_vars[str(into)] = InputMap
			return null
		if cls_name == "AudioBusLayout":
			if into != null:
				_vars[str(into)] = AudioBusLayout.new()
			return null
		if cls_name == "SubViewport":
			if into != null:
				_vars[str(into)] = SubViewport.new()
			return null
		if cls_name == "ViewportTexture":
			if into != null:
				_vars[str(into)] = ViewportTexture.new()
			return null
		if cls_name == "Image":
			if into != null:
				_vars[str(into)] = Image.new()
			return null
		if cls_name == "ImageTexture":
			if into != null:
				_vars[str(into)] = ImageTexture.new()
			return null
		if cls_name == "CompressedTexture2D":
			if into != null:
				_vars[str(into)] = CompressedTexture2D.new()
			return null
		if cls_name == "Texture2D":
			if into != null:
				_vars[str(into)] = Texture2D.new()
			return null
		if cls_name == "Texture":
			if into != null:
				_vars[str(into)] = Texture.new()
			return null
		if _is_control_cls(cls_name):
			var control_instance: Node = null
			if cls_name == "Control":
				control_instance = Control.new()
			elif cls_name == "Container":
				control_instance = Container.new()
			elif cls_name == "BoxContainer":
				control_instance = BoxContainer.new()
			elif cls_name == "HBoxContainer":
				control_instance = HBoxContainer.new()
			elif cls_name == "VBoxContainer":
				control_instance = VBoxContainer.new()
			elif cls_name == "MarginContainer":
				control_instance = MarginContainer.new()
			elif cls_name == "PanelContainer":
				control_instance = PanelContainer.new()
			elif cls_name == "CenterContainer":
				control_instance = CenterContainer.new()
			elif cls_name == "GridContainer":
				control_instance = GridContainer.new()
			elif cls_name == "Panel":
				control_instance = Panel.new()
			elif cls_name == "Label":
				control_instance = Label.new()
			elif cls_name == "BaseButton":
				control_instance = BaseButton.new()
			elif cls_name == "Button":
				control_instance = Button.new()
			elif cls_name == "LineEdit":
				control_instance = LineEdit.new()
			if into != null:
				_vars[str(into)] = control_instance
			return null
		if cls_name == "Theme":
			if into != null:
				_vars[str(into)] = Theme.new()
			return null
		if cls_name == "StyleBox":
			if into != null:
				_vars[str(into)] = StyleBox.new()
			return null
		if cls_name == "StyleBoxFlat":
			if into != null:
				_vars[str(into)] = StyleBoxFlat.new()
			return null
		if cls_name == "StyleBoxEmpty":
			if into != null:
				_vars[str(into)] = StyleBoxEmpty.new()
			return null
		return _err("scenario.class_unsupported", "class '" + cls_name + "' is not supported")
	if action == "read_text":
		var path = step.get("path")
		if typeof(path) != TYPE_STRING or str(path) == "":
			return _err("scenario.malformed", "read_text requires field 'path'")
		var into = _optional_string(step.get("into"))
		if into == null and step.has("into"):
			return _err("scenario.malformed", "read_text field 'into' must be a string")
		var path_text := str(path)
		if not _valid_res_path(path_text):
			return _err("scenario.malformed", "file '" + path_text + "' must name a file under res://")
		var file := FileAccess.open(path_text, FileAccess.READ)
		if file == null:
			return _err("scenario.file_missing", "file '" + path_text + "' not found")
		var text := file.get_as_text()
		file.close()
		if into != null:
			_vars[str(into)] = text
		return null
	if action == "parse_variant":
		var expr = _parse_named_expr(step, "text", action)
		if expr == null:
			return _err("scenario.malformed", "parse_variant requires 'text' or 'text_var'")
		var evaluated = _eval_expr(expr)
		if evaluated == null:
			return _err("scenario.variable_missing", "scenario variable is not defined")
		var raw = evaluated["value"]
		if typeof(raw) != TYPE_STRING:
			return _err("scenario.argument_invalid", "parse_variant requires a string value")
		var text := str(raw)
		var parsed = str_to_var(text)
		var trimmed := text.strip_edges()
		if parsed == null and trimmed != "null" and trimmed != "nil":
			return _err("variant.malformed", "malformed text Variant")
		if step.has("into"):
			var into = _optional_string(step.get("into"))
			if into == null:
				return _err("scenario.malformed", "parse_variant field 'into' must be a string")
			_vars[str(into)] = parsed
		return null
	if action == "compare":
		var op_value = step.get("op")
		if typeof(op_value) != TYPE_STRING or str(op_value) == "":
			return _err("scenario.malformed", "compare requires field 'op'")
		var op := str(op_value)
		if op != "eq" and op != "ne" and op != "lt" and op != "le" and op != "gt" and op != "ge":
			return _err("scenario.malformed", "compare field 'op' must be one of eq, ne, lt, le, gt, ge")
		var left_expr = _parse_named_expr(step, "left", action)
		if left_expr == null:
			return _err("scenario.malformed", "compare requires 'left' or 'left_var'")
		var right_expr = _parse_named_expr(step, "right", action)
		if right_expr == null:
			return _err("scenario.malformed", "compare requires 'right' or 'right_var'")
		var left_eval = _eval_expr(left_expr)
		if left_eval == null:
			return _err("scenario.variable_missing", "scenario variable is not defined")
		var right_eval = _eval_expr(right_expr)
		if right_eval == null:
			return _err("scenario.variable_missing", "scenario variable is not defined")
		var compared = _compare_values(left_eval["value"], right_eval["value"], op)
		if compared.has("error"):
			return compared["error"]
		if step.has("into"):
			var into = _optional_string(step.get("into"))
			if into == null:
				return _err("scenario.malformed", "compare field 'into' must be a string")
			_vars[str(into)] = compared["value"]
		return null
	if action == "convert":
		var expr = _parse_value_expr(step, action)
		if expr == null:
			return _err("scenario.malformed", "convert requires 'value' or 'value_var'")
		var to_value = step.get("to")
		if typeof(to_value) != TYPE_STRING or str(to_value) == "":
			return _err("scenario.malformed", "convert requires field 'to'")
		var evaluated = _eval_expr(expr)
		if evaluated == null:
			return _err("scenario.variable_missing", "scenario variable is not defined")
		var target_type = _target_type(str(to_value))
		if target_type == null:
			return _err("variant.type_unsupported", "conversion target '" + str(to_value) + "' is not supported")
		var converted = type_convert(evaluated["value"], int(target_type))
		if step.has("into"):
			var into = _optional_string(step.get("into"))
			if into == null:
				return _err("scenario.malformed", "convert field 'into' must be a string")
			_vars[str(into)] = converted
		return null
	if action == "load_main_scene":
		if _effective_main_scene == "":
			return _err("project.main_scene_missing", "project setting application/run/main_scene is missing")
		return _step_load_scene(_effective_main_scene)
	if action == "project_setting":
		var key_value = step.get("key")
		if typeof(key_value) != TYPE_STRING or str(key_value) == "":
			return _err("scenario.malformed", "project_setting requires field 'key'")
		var key := str(key_value)
		if step.has("into"):
			var into = _optional_string(step.get("into"))
			if into == null:
				return _err("scenario.malformed", "project_setting field 'into' must be a string")
			_vars[str(into)] = ProjectSettings.get_setting(key, null)
		return null
	if action == "resolve_path":
		var path_value = step.get("path")
		if typeof(path_value) != TYPE_STRING or str(path_value) == "":
			return _err("scenario.malformed", "resolve_path requires field 'path'")
		var resolved = _resolve_vfs_display(str(path_value))
		if resolved.has("error"):
			return resolved["error"]
		if step.has("into"):
			var into = _optional_string(step.get("into"))
			if into == null:
				return _err("scenario.malformed", "resolve_path field 'into' must be a string")
			_vars[str(into)] = resolved["value"]
		return null
	if action == "load_resource":
		var path_value = step.get("path")
		if typeof(path_value) != TYPE_STRING or str(path_value) == "":
			return _err("scenario.malformed", "load_resource requires field 'path'")
		var into = _optional_string(step.get("into"))
		if into == null and step.has("into"):
			return _err("scenario.malformed", "load_resource field 'into' must be a string")
		return _step_load_resource(str(path_value), into)
	if action == "check_script":
		var check_path = step.get("path")
		if typeof(check_path) != TYPE_STRING or str(check_path) == "":
			return _err("scenario.malformed", "check_script requires field 'path'")
		return _step_check_script(str(check_path))
	if action == "load_script":
		var load_path = step.get("path")
		if typeof(load_path) != TYPE_STRING or str(load_path) == "":
			return _err("scenario.malformed", "load_script requires field 'path'")
		var load_into = _optional_string(step.get("into"))
		if load_into == null and step.has("into"):
			return _err("scenario.malformed", "load_script field 'into' must be a string")
		return _step_load_script(str(load_path), load_into)
	if action == "run_script":
		var run_path = step.get("path")
		if typeof(run_path) != TYPE_STRING or str(run_path) == "":
			return _err("scenario.malformed", "run_script requires field 'path'")
		var run_method := "_ready"
		if step.has("method"):
			if typeof(step.get("method")) != TYPE_STRING:
				return _err("scenario.malformed", "run_script field 'method' must be a string")
			run_method = str(step.get("method"))
		var run_into = _optional_string(step.get("into"))
		if run_into == null and step.has("into"):
			return _err("scenario.malformed", "run_script field 'into' must be a string")
		return _step_run_script(str(run_path), run_method, run_into)
	if action == "weakref":
		var expr = _parse_named_expr(step, "from", action)
		if expr == null:
			return _err("scenario.malformed", "weakref requires 'from' or 'from_var'")
		var into = _optional_string(step.get("into"))
		if into == null and step.has("into"):
			return _err("scenario.malformed", "weakref field 'into' must be a string")
		var evaluated = _eval_expr(expr)
		if evaluated == null:
			return _err("scenario.variable_missing", "scenario variable is not defined")
		var raw = evaluated["value"]
		if typeof(raw) != TYPE_OBJECT:
			return _err("scenario.argument_invalid", "weakref requires an object value")
		var ref = weakref(raw)
		if into != null:
			_vars[str(into)] = ref
		return null
	if action == "is_instance_valid":
		var expr = _parse_from_or_value_expr(step, action)
		if expr == null:
			return _err("scenario.malformed", "is_instance_valid requires 'from', 'from_var', 'value', or 'value_var'")
		var into = _optional_string(step.get("into"))
		if into == null and step.has("into"):
			return _err("scenario.malformed", "is_instance_valid field 'into' must be a string")
		var evaluated = _eval_expr(expr)
		if evaluated == null:
			return _err("scenario.variable_missing", "scenario variable is not defined")
		var valid := is_instance_valid(evaluated["value"])
		if into != null:
			_vars[str(into)] = valid
		return null
	if action == "platform_feature":
		var tag_value = step.get("tag")
		if typeof(tag_value) != TYPE_STRING or str(tag_value) == "":
			return _err("scenario.malformed", "platform_feature requires field 'tag'")
		var into = _optional_string(step.get("into"))
		if into == null and step.has("into"):
			return _err("scenario.malformed", "platform_feature field 'into' must be a string")
		if into != null:
			_vars[str(into)] = OS.has_feature(str(tag_value))
		return null
	if action == "class_exists":
		var class_value = step.get("class")
		if typeof(class_value) != TYPE_STRING or str(class_value) == "":
			return _err("scenario.malformed", "class_exists requires field 'class'")
		var into = _optional_string(step.get("into"))
		if into == null and step.has("into"):
			return _err("scenario.malformed", "class_exists field 'into' must be a string")
		if into != null:
			_vars[str(into)] = ClassDB.class_exists(str(class_value))
		return null
	if action == "class_parent":
		var class_value = step.get("class")
		if typeof(class_value) != TYPE_STRING or str(class_value) == "":
			return _err("scenario.malformed", "class_parent requires field 'class'")
		var into = _optional_string(step.get("into"))
		if into == null and step.has("into"):
			return _err("scenario.malformed", "class_parent field 'into' must be a string")
		var cls_name := str(class_value)
		if not ClassDB.class_exists(cls_name):
			return _err("scenario.class_unsupported", "class '" + cls_name + "' is not supported")
		if into != null:
			_vars[str(into)] = ClassDB.get_parent_class(cls_name)
		return null
	if action == "class_property_default":
		var class_value = step.get("class")
		if typeof(class_value) != TYPE_STRING or str(class_value) == "":
			return _err("scenario.malformed", "class_property_default requires field 'class'")
		var prop_value = step.get("property")
		if typeof(prop_value) != TYPE_STRING or str(prop_value) == "":
			return _err("scenario.malformed", "class_property_default requires field 'property'")
		var into = _optional_string(step.get("into"))
		if into == null and step.has("into"):
			return _err("scenario.malformed", "class_property_default field 'into' must be a string")
		var cls_name := str(class_value)
		if not ClassDB.class_exists(cls_name):
			return _err("scenario.class_unsupported", "class '" + cls_name + "' is not supported")
		if into != null:
			_vars[str(into)] = ClassDB.class_get_property_default_value(cls_name, str(prop_value))
		return null
	if action == "callable":
		var target_var = step.get("target_var")
		if typeof(target_var) != TYPE_STRING or str(target_var) == "":
			return _err("scenario.malformed", "callable requires field 'target_var'")
		var method_value = step.get("method")
		if typeof(method_value) != TYPE_STRING or str(method_value) == "":
			return _err("scenario.malformed", "callable requires field 'method'")
		var into = _optional_string(step.get("into"))
		if into == null and step.has("into"):
			return _err("scenario.malformed", "callable field 'into' must be a string")
		var target_name := str(target_var)
		if not _vars.has(target_name):
			return _err("scenario.variable_missing", "scenario variable '" + target_name + "' is not defined")
		var raw = _vars[target_name]
		if typeof(raw) != TYPE_OBJECT:
			return _err("scenario.argument_invalid", "callable target '" + target_name + "' must be an object")
		if not is_instance_valid(raw):
			return _err("scenario.target_invalid", "scenario object is no longer valid")
		if into != null:
			_vars[str(into)] = Callable(raw, str(method_value))
		return null
	return _err("scenario.action_unknown", "unknown scenario action '" + action + "'")


func _trim_slashes(path: String) -> String:
	var out := path
	while out.length() > 1 and out.ends_with("/"):
		out = out.substr(0, out.length() - 1)
	return out


func _os_data_root() -> String:
	var home := OS.get_environment("HOME")
	if OS.get_name() == "macOS":
		if home != "":
			return _trim_slashes(home + "/Library/Application Support")
		return "."
	var xdg_data := OS.get_environment("XDG_DATA_HOME")
	if xdg_data != "" and xdg_data.begins_with("/"):
		return _trim_slashes(xdg_data)
	if home != "":
		return _trim_slashes(home + "/.local/share")
	var xdg_config := OS.get_environment("XDG_CONFIG_HOME")
	if xdg_config != "" and xdg_config.begins_with("/"):
		return _trim_slashes(xdg_config)
	if home != "":
		return _trim_slashes(home + "/.config")
	return "."


func _valid_vfs_relative(relative: String, allow_root: bool) -> bool:
	if relative == "":
		return allow_root
	if relative.begins_with("/") or relative.ends_with("/") or relative.contains("\\"):
		return false
	for part in relative.split("/"):
		if part == "" or part == "." or part == "..":
			return false
	return true


func _replace_prefix(path: String, prefix: String, token: String) -> String:
	if path == prefix:
		return token
	if path.begins_with(prefix + "/"):
		return token + "/" + path.substr(prefix.length() + 1)
	return path


func _resolve_vfs_display(path: String):
	if path.begins_with("res://"):
		var relative := path.substr(6)
		if not _valid_vfs_relative(relative, true):
			return {"error": _err("path.invalid", "res path must be a relative path without backslashes")}
		var actual := _trim_slashes(str(ProjectSettings.globalize_path(path)))
		var root := _trim_slashes(str(ProjectSettings.globalize_path("res://")))
		return {"value": _replace_prefix(actual, root, "<project>")}
	if path.begins_with("user://"):
		var relative := path.substr(7)
		if not _valid_vfs_relative(relative, true):
			return {"error": _err("path.invalid", "user path must be a relative path without backslashes")}
		var actual := _trim_slashes(str(ProjectSettings.globalize_path(path)))
		var data := _trim_slashes(_os_data_root())
		var normalized := _replace_prefix(actual, data, "<data>")
		var engine := "Godot" if OS.get_name() == "macOS" else "godot"
		var engine_prefix := "<data>/" + engine
		if normalized == engine_prefix:
			return {"value": "<data>/<engine>"}
		if normalized.begins_with(engine_prefix + "/"):
			return {"value": "<data>/<engine>/" + normalized.substr(engine_prefix.length() + 1)}
		return {"value": normalized}
	return {"error": _err("path.unsupported", "path '" + path + "' must start with res:// or user://")}


func _target_type(name: String):
	if name == "Nil" or name == "Variant":
		return TYPE_NIL
	if name == "bool" or name == "Bool":
		return TYPE_BOOL
	if name == "int" or name == "Int":
		return TYPE_INT
	if name == "float" or name == "Float":
		return TYPE_FLOAT
	if name == "String":
		return TYPE_STRING
	if name == "StringName":
		return TYPE_STRING_NAME
	if name == "NodePath":
		return TYPE_NODE_PATH
	return null


func _valid_res_path(path: String) -> bool:
	if not path.begins_with("res://"):
		return false
	var relative := path.substr(6)
	if relative == "" or relative.begins_with("/") or relative.ends_with("/") or relative.contains("\\"):
		return false
	for part in relative.split("/"):
		if part == "" or part == "." or part == "..":
			return false
	return true


class BloodotBinaryReader:
	var data: PackedByteArray
	var pos: int = 0
	var big_endian: bool = false
	var real_double: bool = false
	var failed: bool = false

	func _init(bytes: PackedByteArray):
		data = bytes

	func need(count: int) -> bool:
		if count < 0 or pos < 0 or pos + count > data.size():
			failed = true
			return false
		return true

	func u16() -> int:
		if not need(2):
			return 0
		var a: int = data[pos]
		var b: int = data[pos + 1]
		pos += 2
		if big_endian:
			return (a << 8) | b
		return a | (b << 8)

	func u32() -> int:
		if not need(4):
			return 0
		var a: int = data[pos]
		var b: int = data[pos + 1]
		var c: int = data[pos + 2]
		var d: int = data[pos + 3]
		pos += 4
		if big_endian:
			return (a << 24) | (b << 16) | (c << 8) | d
		return a | (b << 8) | (c << 16) | (d << 24)

	func u64() -> int:
		var a: int = u32()
		var b: int = u32()
		if big_endian:
			return (a << 32) | b
		return a | (b << 32)

	func skip(count: int) -> void:
		if need(count):
			pos += count

	func raw_utf8(count: int) -> String:
		if not need(count):
			return ""
		var start: int = pos
		pos += count
		var end: int = pos
		if end > start and data[end - 1] == 0:
			end -= 1
		if end <= start:
			return ""
		return data.slice(start, end).get_string_from_utf8()

	func ustr() -> String:
		var count: int = u32()
		if failed:
			return ""
		return raw_utf8(count)

	func string_ref(strings: Array) -> String:
		var raw: int = u32()
		if failed:
			return ""
		if (raw & 2147483648) != 0:
			return raw_utf8(raw & 2147483647)
		if raw < 0 or raw >= strings.size():
			failed = true
			return ""
		return str(strings[raw])


func _binary_class_error(type_name: String) -> String:
	if type_name == "GDScript" or type_name == "Script" or type_name == "CSharpScript" or type_name == "ScriptExtension":
		return "resource.binary_script_unsupported"
	if type_name.begins_with("AudioEffect"):
		return "audio.effect_unsupported"
	if type_name == "Resource" or type_name == "Gradient" or type_name == "PackedScene" \
			or type_name == "Image" or type_name == "Texture" or type_name == "Texture2D" \
			or type_name == "ImageTexture" or type_name == "CompressedTexture2D" \
			or type_name == "ViewportTexture" or type_name == "AudioStream" \
			or type_name == "AudioStreamWAV" or type_name == "AudioStreamFLAC" \
			or type_name == "AudioBusLayout":
		return ""
	return "resource.type_unsupported"


func _binary_resolve_path(from_path: String, ext_path: String) -> String:
	if ext_path.begins_with("res://"):
		return ext_path
	return from_path.get_base_dir().path_join(ext_path)


func _binary_scan_reals(r: BloodotBinaryReader, count: int) -> void:
	var size := 8 if r.real_double else 4
	if count < 0 or count > 1000000:
		r.failed = true
		return
	r.skip(count * size)


func _binary_scan_variant(r: BloodotBinaryReader, strings: Array, ext_count: int, internal_count: int, depth: int) -> String:
	var tag: int = r.u32()
	if r.failed:
		return "resource.binary_malformed"
	return _binary_scan_variant_tag(tag, r, strings, ext_count, internal_count, depth)


func _binary_scan_variant_tag(tag: int, r: BloodotBinaryReader, strings: Array, ext_count: int, internal_count: int, depth: int) -> String:
	if tag == 1:
		return ""
	if tag == 2 or tag == 3:
		r.skip(4)
	elif tag == 4:
		r.skip(8 if r.real_double else 4)
	elif tag == 5 or tag == 44:
		var _text: String = r.ustr()
	elif tag == 10:
		_binary_scan_reals(r, 2)
	elif tag == 11:
		_binary_scan_reals(r, 4)
	elif tag == 13 or tag == 14:
		_binary_scan_reals(r, 4)
	elif tag == 15:
		_binary_scan_reals(r, 6)
	elif tag == 16:
		_binary_scan_reals(r, 9)
	elif tag == 17:
		_binary_scan_reals(r, 12)
	elif tag == 23 or tag == 25 or tag == 42 or tag == 43 or tag == 46 or tag == 52:
		return "resource.binary_variant_unsupported"
	elif tag == 12:
		_binary_scan_reals(r, 3)
	elif tag == 18:
		_binary_scan_reals(r, 6)
	elif tag == 20:
		r.skip(16)
	elif tag == 22:
		var name_count: int = r.u16()
		var sub_raw: int = r.u16()
		var sub_count: int = sub_raw & 32767
		for _i in range(name_count + sub_count):
			var _part: String = r.string_ref(strings)
	elif tag == 24:
		var kind: int = r.u32()
		if r.failed:
			return "resource.binary_malformed"
		if kind == 0:
			return ""
		if kind == 2:
			var idx: int = r.u32()
			if r.failed:
				return "resource.binary_malformed"
			if idx < 0 or idx >= internal_count:
				return "resource.binary_reference_invalid"
			return ""
		if kind == 3:
			var idx2: int = r.u32()
			if r.failed:
				return "resource.binary_malformed"
			if idx2 < 0 or idx2 >= ext_count:
				return "resource.binary_reference_invalid"
			return ""
		return "resource.binary_reference_invalid"
	elif tag == 26:
		var pair_count: int = r.u32() & 2147483647
		if r.failed or depth >= 128:
			return "resource.binary_malformed"
		for _i in range(pair_count):
			var code: String = _binary_scan_variant(r, strings, ext_count, internal_count, depth + 1)
			if code != "":
				return code
			code = _binary_scan_variant(r, strings, ext_count, internal_count, depth + 1)
			if code != "":
				return code
	elif tag == 30:
		var item_count: int = r.u32() & 2147483647
		if r.failed or depth >= 128:
			return "resource.binary_malformed"
		for _i in range(item_count):
			var code: String = _binary_scan_variant(r, strings, ext_count, internal_count, depth + 1)
			if code != "":
				return code
	elif tag == 31:
		var byte_count: int = r.u32()
		if r.failed:
			return "resource.binary_malformed"
		r.skip(byte_count)
		var rem: int = byte_count % 4
		if rem != 0:
			r.skip(4 - rem)
	elif tag == 32:
		var count32: int = r.u32()
		if r.failed or count32 > 1000000:
			r.failed = true
		r.skip(count32 * 4)
	elif tag == 33:
		var count33: int = r.u32()
		if r.failed or count33 > 1000000:
			r.failed = true
		r.skip(count33 * 4)
	elif tag == 34:
		var count34: int = r.u32()
		if r.failed or count34 > 1000000:
			r.failed = true
		else:
			for _i in range(count34):
				var _item: String = r.ustr()
				if r.failed:
					return "resource.binary_malformed"
	elif tag == 35:
		var count35: int = r.u32()
		if r.failed:
			return "resource.binary_malformed"
		_binary_scan_reals(r, count35 * 3)
	elif tag == 36:
		var count36: int = r.u32()
		if r.failed or count36 > 1000000:
			r.failed = true
		r.skip(count36 * 16)
	elif tag == 37:
		var count37: int = r.u32()
		if r.failed:
			return "resource.binary_malformed"
		_binary_scan_reals(r, count37 * 2)
	elif tag == 40:
		r.skip(8)
	elif tag == 41:
		r.skip(8)
	elif tag == 45 or tag == 47:
		r.skip(8 if tag == 45 else 12)
	elif tag == 48 or tag == 49:
		var count48: int = r.u32()
		if r.failed or count48 > 1000000:
			r.failed = true
		r.skip(count48 * 8)
	elif tag == 50:
		_binary_scan_reals(r, 4)
	elif tag == 51:
		r.skip(16)
	elif tag == 53:
		var count53: int = r.u32()
		if r.failed:
			return "resource.binary_malformed"
		_binary_scan_reals(r, count53 * 4)
	else:
		return "resource.binary_malformed"
	if r.failed:
		return "resource.binary_malformed"
	return ""


func _binary_preflight(path: String, stack: Array = []) -> String:
	if not path.ends_with(".res") and not path.ends_with(".scn"):
		return ""
	if stack.has(path):
		return "resource.dependency_cycle"
	if not FileAccess.file_exists(path):
		return "resource.file_missing"
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return "resource.file_missing"
	var bytes := file.get_buffer(file.get_length())
	file.close()
	if bytes.size() < 4:
		return "resource.binary_malformed"
	if bytes[0] == 82 and bytes[1] == 83 and bytes[2] == 67 and bytes[3] == 67:
		return "resource.binary_compressed"
	if bytes[0] != 82 or bytes[1] != 83 or bytes[2] != 82 or bytes[3] != 67:
		return "resource.binary_malformed"
	var r := BloodotBinaryReader.new(bytes)
	r.pos = 4
	r.big_endian = r.u32() != 0
	r.u32()
	var major := r.u32()
	r.u32()
	var format_version := r.u32()
	if r.failed:
		return "resource.binary_malformed"
	if format_version != 6 or major != 4:
		return "resource.binary_format_unsupported"
	var main_type: String = r.ustr()
	if r.failed or main_type == "":
		return "resource.binary_malformed"
	r.u64()
	var flags := r.u32()
	if r.failed:
		return "resource.binary_malformed"
	if (flags & ~15) != 0:
		return "resource.binary_flag_unsupported"
	if (flags & 8) != 0:
		return "resource.binary_script_unsupported"
	if (flags & 1) == 0 or (flags & 2) == 0:
		return "resource.binary_flag_unsupported"
	r.real_double = (flags & 4) != 0
	r.u64()
	for _i in range(11):
		r.u32()
	var string_count := r.u32()
	if r.failed:
		return "resource.binary_malformed"
	if string_count > bytes.size() / 4:
		return "resource.binary_table_invalid"
	var strings: Array = []
	for _i in range(string_count):
		var s: String = r.ustr()
		if r.failed:
			return "resource.binary_malformed"
		strings.append(s)
	var ext_count := r.u32()
	if r.failed:
		return "resource.binary_malformed"
	if ext_count > bytes.size() / 16:
		return "resource.binary_table_invalid"
	var ext_paths: Array = []
	var ext_types: Array = []
	for _i in range(ext_count):
		var ext_type: String = r.ustr()
		var ext_path: String = r.ustr()
		r.u64()
		if r.failed or ext_type == "" or ext_path == "":
			return "resource.binary_malformed"
		if ext_paths.has(ext_path):
			return "resource.binary_duplicate_id"
		ext_paths.append(ext_path)
		ext_types.append(ext_type)
	var internal_count := r.u32()
	if r.failed:
		return "resource.binary_malformed"
	if internal_count == 0:
		return "resource.binary_malformed"
	if internal_count > bytes.size() / 12:
		return "resource.binary_table_invalid"
	var raw_paths: Array = []
	var raw_offsets: Array = []
	for _i in range(internal_count):
		var resource_path: String = r.ustr()
		var offset: int = r.u64()
		if r.failed or resource_path == "":
			return "resource.binary_malformed"
		raw_paths.append(resource_path)
		raw_offsets.append(offset)
	var table_end := r.pos
	var seen_ids: Array = []
	var seen_offsets: Array = []
	var entry_offsets: Array = []
	var entry_types: Array = []
	for i in range(internal_count):
		var resource_path2: String = str(raw_paths[i])
		var entry_offset: int = int(raw_offsets[i])
		var is_main := i == internal_count - 1
		var unique_id := ""
		if resource_path2.begins_with("local://"):
			unique_id = resource_path2.substr(8)
		if unique_id == "" and not is_main:
			return "resource.binary_table_invalid"
		if unique_id != "":
			if seen_ids.has(unique_id):
				return "resource.binary_duplicate_id"
			seen_ids.append(unique_id)
		if entry_offset < table_end or entry_offset < 0 or entry_offset >= bytes.size():
			return "resource.binary_table_invalid"
		if seen_offsets.has(entry_offset):
			return "resource.binary_table_invalid"
		seen_offsets.append(entry_offset)
		var rr := BloodotBinaryReader.new(bytes)
		rr.pos = entry_offset
		rr.big_endian = r.big_endian
		rr.real_double = r.real_double
		var type_name: String = rr.ustr()
		if rr.failed or type_name == "":
			return "resource.binary_malformed"
		rr.u32()
		if rr.failed:
			return "resource.binary_malformed"
		if is_main and type_name != main_type:
			return "resource.binary_malformed"
		entry_offsets.append(entry_offset)
		entry_types.append(type_name)
	if path.ends_with(".scn") and main_type != "PackedScene":
		return "scene.unsupported"
	var main_class_error := _binary_class_error(main_type)
	if main_class_error != "":
		return main_class_error
	for i in range(internal_count - 1):
		var sub_error := _binary_class_error(str(entry_types[i]))
		if sub_error != "":
			return sub_error
	for i in range(ext_count):
		var ext_type_name := str(ext_types[i])
		if ext_type_name == "GDScript" or ext_type_name == "Script":
			if not str(ext_paths[i]).ends_with(".gd"):
				return "resource.script_unsupported"
			continue
		var ext_class_error := _binary_class_error(ext_type_name)
		if ext_class_error != "":
			return ext_class_error
	var next_stack := stack.duplicate()
	next_stack.append(path)
	for i in range(ext_count):
		var resolved_ext := _binary_resolve_path(path, str(ext_paths[i]))
		if not FileAccess.file_exists(resolved_ext):
			return "resource.dependency_missing"
		var ext_type_script := str(ext_types[i])
		if ext_type_script == "GDScript" or ext_type_script == "Script":
			var loaded_script = load(resolved_ext)
			if loaded_script == null:
				return "resource.dependency_missing"
			continue
		if resolved_ext.ends_with(".res") or resolved_ext.ends_with(".scn"):
			var dep_error := _binary_preflight(resolved_ext, next_stack)
			if dep_error != "":
				return dep_error
			var dep = load(resolved_ext)
			if dep == null:
				return "resource.dependency_missing"
			if not dep.is_class(str(ext_types[i])):
				return "resource.type_mismatch"
	for i in range(internal_count):
		var pr := BloodotBinaryReader.new(bytes)
		pr.pos = int(entry_offsets[i])
		pr.big_endian = r.big_endian
		pr.real_double = r.real_double
		var _type2: String = pr.ustr()
		var prop_count := pr.u32()
		if pr.failed:
			return "resource.binary_malformed"
		for _p in range(prop_count):
			var prop_name: String = pr.string_ref(strings)
			if pr.failed or prop_name == "":
				return "resource.binary_malformed"
			var tag: int = pr.u32()
			if pr.failed:
				return "resource.binary_malformed"
			if prop_name == "script":
				if tag == 1:
					continue
				if tag == 24:
					var object_kind: int = pr.u32()
					if pr.failed:
						return "resource.binary_malformed"
					if object_kind == 3:
						var ext_idx: int = pr.u32()
						if not pr.failed and ext_idx >= 0 and ext_idx < ext_count:
							var ext_script_type := str(ext_types[ext_idx])
							if (ext_script_type == "GDScript" or ext_script_type == "Script") \
									and str(ext_paths[ext_idx]).ends_with(".gd"):
								continue
				return "resource.binary_script_unsupported"
			var code: String = _binary_scan_variant_tag(tag, pr, strings, ext_count, internal_count, 0)
			if code != "":
				return code
	return ""


func _binary_header_uid(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return -1
	var bytes := file.get_buffer(file.get_length())
	file.close()
	if bytes.size() < 57:
		return -1
	if bytes[0] != 82 or bytes[1] != 83 or bytes[2] != 82 or bytes[3] != 67:
		return -1
	var r := BloodotBinaryReader.new(bytes)
	r.pos = 4
	r.big_endian = r.u32() != 0
	r.u32()
	var major := r.u32()
	r.u32()
	var format_version := r.u32()
	if format_version != 6 or major != 4:
		return -1
	var _main_type2: String = r.ustr()
	r.u64()
	var flags := r.u32()
	if (flags & 2) == 0:
		return -1
	var uid := r.u64()
	if uid < 0:
		return -1
	return uid


func _step_load_scene(scene: String):
	if not _valid_res_path(scene):
		return _err("scenario.malformed", "scene '" + scene + "' must name a file under res://")
	var scene_error := _binary_preflight(scene)
	if scene_error != "":
		return _err(scene_error, "binary scene '" + scene + "' failed validation")
	_last_script_error = ""
	var packed = load(scene)
	if _last_script_error != "":
		return _err(_last_script_error, "scene '" + scene + "' has a script that failed to compile")
	if packed == null:
		if scene.ends_with(".res") or scene.ends_with(".scn"):
			return _err("resource.file_missing", "resource '" + scene + "' was not found or could not be read")
		return _err("scene.file_missing", "scene '" + scene + "' not found")
	if not (packed is PackedScene):
		if scene.ends_with(".res") or scene.ends_with(".scn"):
			return _err("scene.unsupported", "scene '" + scene + "' must contain a PackedScene resource")
		return _err("scene.file_missing", "scene '" + scene + "' not found")
	var instance = packed.instantiate()
	if instance == null or not (instance is Node):
		return _err("scene.malformed", "scene root must be a Node")
	var seen := {}
	_emit_script_loaded_for_tree(instance, seen)
	if _root_node != null:
		root.remove_child(_root_node)
		_root_node.free()
	_root_node = instance
	root.add_child(_root_node)
	_emit_node_added(_root_node)
	return null


func _emit_script_loaded_for_tree(node: Node, seen: Dictionary) -> void:
	var script = node.get_script()
	if script != null:
		var path := str(script.resource_path)
		if path.begins_with("res://") and path.ends_with(".gd") and not seen.has(path):
			seen[path] = true
			_trace_lines.append('{"v":1,"event":"script_loaded","path":' + _js(path) + "}")
	for child in node.get_children():
		_emit_script_loaded_for_tree(child, seen)


func _compile_script_preflight(path: String):
	_last_script_error = ""
	var script := GDScript.new()
	script.source_code = FileAccess.get_file_as_string(path)
	script.resource_path = path
	var code := script.reload()
	if code != OK or _last_script_error != "":
		var err_code := _last_script_error if _last_script_error != "" else "script.parse_error"
		return _err(err_code, "script '" + path + "' failed to compile")
	return null


func _step_check_script(path: String):
	if not _valid_res_path(path):
		return _err("script.path_invalid", "script '" + path + "' must name a file under res://")
	if not FileAccess.file_exists(path):
		return _err("script.file_missing", "script '" + path + "' not found")
	var preflight = _compile_script_preflight(path)
	if preflight != null:
		return preflight
	_trace_lines.append('{"v":1,"event":"script_checked","path":' + _js(path) + "}")
	return null


func _step_load_script(path: String, into):
	if not _valid_res_path(path):
		return _err("script.path_invalid", "script '" + path + "' must name a file under res://")
	if not FileAccess.file_exists(path):
		return _err("script.file_missing", "script '" + path + "' not found")
	var preflight = _compile_script_preflight(path)
	if preflight != null:
		return preflight
	var script = load(path)
	if script == null:
		return _err("script.load_failed", "script '" + path + "' could not be loaded")
	_trace_lines.append('{"v":1,"event":"script_loaded","path":' + _js(path) + "}")
	if into != null:
		_vars[str(into)] = script
	return null


func _step_run_script(path: String, method: String, into):
	if not _valid_res_path(path):
		return _err("script.path_invalid", "script '" + path + "' must name a file under res://")
	if not FileAccess.file_exists(path):
		return _err("script.file_missing", "script '" + path + "' not found")
	var preflight = _compile_script_preflight(path)
	if preflight != null:
		return preflight
	var script = load(path)
	if script == null:
		return _err("script.load_failed", "script '" + path + "' could not be loaded")
	_trace_lines.append('{"v":1,"event":"script_loaded","path":' + _js(path) + "}")
	var instance = script.new()
	if instance == null:
		return _err("script.instantiate_failed", "script '" + path + "' could not be instantiated")
	if not instance.has_method(method):
		return _err("script.function_missing", "script '" + path + "' has no function '" + method + "'")
	var result = instance.call(method)
	if into != null:
		_vars[str(into)] = result
	return null


func _step_watch_signal(step: Dictionary):
	var target = _parse_target(step, "watch_signal")
	if target == null:
		return _err("scenario.malformed", "watch_signal requires 'target' or 'target_var'")
	var sig_value = step.get("signal")
	if typeof(sig_value) != TYPE_STRING or str(sig_value) == "":
		return _err("scenario.malformed", "watch_signal requires field 'signal'")
	var label_value = step.get("name")
	if typeof(label_value) != TYPE_STRING or str(label_value) == "":
		return _err("scenario.malformed", "watch_signal requires field 'name'")
	var target_obj
	if target["kind"] == "node":
		var node = _find_node(str(target["path"]))
		if node == null:
			return _err("scenario.target_not_found", "node target '" + str(target["path"]) + "' was not found")
		target_obj = node
	else:
		var var_name := str(target["name"])
		if not _vars.has(var_name):
			return _err("scenario.variable_missing", "scenario variable '" + var_name + "' is not defined")
		var raw_target = _vars[var_name]
		if typeof(raw_target) != TYPE_OBJECT:
			return _err("scenario.argument_invalid", "watch_signal target variable '" + var_name + "' must be an object")
		if not is_instance_valid(raw_target):
			return _err("scenario.target_invalid", "scenario object is no longer valid")
		target_obj = raw_target
	var sig := str(sig_value)
	if not target_obj.has_signal(sig):
		return _err("scenario.argument_invalid", "object has no signal '" + sig + "'")
	var sink = WatchSink.new()
	sink.driver = self
	sink.label = str(label_value)
	_watch_sinks.append(sink)
	var code = target_obj.connect(sig, Callable(sink, "record"), 0)
	if code != OK:
		return _err("scenario.argument_invalid", "could not watch signal '" + sig + "'")
	if not _signal_counts.has(sink.label):
		_signal_counts[sink.label] = 0
	return null


func _step_watch_physics_signal(step: Dictionary):
	var target = _parse_target(step, "watch_physics_signal")
	if target == null:
		return _err("scenario.malformed", "watch_physics_signal requires 'target' or 'target_var'")
	var sig_value = step.get("signal")
	if typeof(sig_value) != TYPE_STRING or str(sig_value) == "":
		return _err("scenario.malformed", "watch_physics_signal requires field 'signal'")
	var label_value = step.get("name")
	if typeof(label_value) != TYPE_STRING or str(label_value) == "":
		return _err("scenario.malformed", "watch_physics_signal requires field 'name'")
	var target_obj
	if target["kind"] == "node":
		var node = _find_node(str(target["path"]))
		if node == null:
			return _err("scenario.target_not_found", "node target '" + str(target["path"]) + "' was not found")
		target_obj = node
	else:
		var var_name := str(target["name"])
		if not _vars.has(var_name):
			return _err("scenario.variable_missing", "scenario variable '" + var_name + "' is not defined")
		var raw_target = _vars[var_name]
		if typeof(raw_target) != TYPE_OBJECT:
			return _err("scenario.argument_invalid", "watch_physics_signal target variable '" + var_name + "' must be an object")
		if not is_instance_valid(raw_target):
			return _err("scenario.target_invalid", "scenario object is no longer valid")
		target_obj = raw_target
	var sig := str(sig_value)
	if not target_obj.has_signal(sig):
		return _err("scenario.argument_invalid", "object has no signal '" + sig + "'")
	var sink = PhysicsSignalSink.new()
	sink.driver = self
	sink.label = str(label_value)
	_watch_sinks.append(sink)
	var code = target_obj.connect(sig, Callable(sink, "record").bind(str(label_value)), 0)
	if code != OK:
		return _err("scenario.argument_invalid", "could not watch signal '" + sig + "'")
	if not _signal_counts.has(sink.label):
		_signal_counts[sink.label] = 0
	return null


func _query_num(step: Dictionary, key: String, default_value: float):
	if not step.has(key):
		return {"ok": true, "value": default_value}
	var raw = step.get(key)
	if typeof(raw) != TYPE_INT and typeof(raw) != TYPE_FLOAT:
		return {"ok": false}
	return {"ok": true, "value": float(raw)}


func _query_int(step: Dictionary, key: String, default_value: int):
	if not step.has(key):
		return {"ok": true, "value": default_value}
	var raw = step.get(key)
	if not _is_integer(raw):
		return {"ok": false}
	return {"ok": true, "value": int(raw)}


func _query_bool(step: Dictionary, key: String, default_value: bool):
	if not step.has(key):
		return {"ok": true, "value": default_value}
	var raw = step.get(key)
	if typeof(raw) != TYPE_BOOL:
		return {"ok": false}
	return {"ok": true, "value": bool(raw)}


func _bloodot_float(value: float) -> String:
	if value == floor(value) and value >= -9007199254740991.0 and value <= 9007199254740991.0:
		return str(int(value))
	var text := String.num(value, 18)
	if text.find(".") >= 0:
		while text.ends_with("0"):
			text = text.substr(0, text.length() - 1)
		if text.ends_with("."):
			text = text.substr(0, text.length() - 1)
	return text


func _physics_query_event(label: String, kind: String, hits: Array) -> String:
	return '{"v":1,"event":"physics_query","label":' + _js(label) + ',"kind":' + _js(kind) + ',"hits":[' + ",".join(hits) + "]}"


func _physics_ray_hit_json(path: String, shape_index: int, point: Vector2, normal: Vector2) -> String:
	return '{"path":' + _js(path) + ',"shape":' + str(shape_index) \
		+ ',"point":[' + _bloodot_float(point.x) + "," + _bloodot_float(point.y) + "]" \
		+ ',"normal":[' + _bloodot_float(normal.x) + "," + _bloodot_float(normal.y) + "]}"


func _physics_overlap_hit_json(path: String, shape_index: int) -> String:
	return '{"path":' + _js(path) + ',"shape":' + str(shape_index) + "}"


func _physics_overlap_hits(results: Array) -> Array:
	var entries := []
	for result in results:
		var cid := int(result.get("collider_id", 0))
		var collider = instance_from_id(cid)
		var path := ""
		if collider != null and collider is Node:
			path = str(collider.get_path())
		entries.append({"path": path, "shape": int(result.get("shape", 0))})
	entries.sort_custom(func(a, b):
		if a["path"] < b["path"]:
			return true
		if a["path"] > b["path"]:
			return false
		return a["shape"] < b["shape"])
	var hits := []
	for entry in entries:
		hits.append(_physics_overlap_hit_json(entry["path"], entry["shape"]))
	return hits


func _step_physics_raycast(step: Dictionary):
	var label_value = step.get("label")
	if typeof(label_value) != TYPE_STRING or str(label_value) == "":
		return _err("scenario.malformed", "physics_raycast requires field 'label'")
	var field_names := ["from_x", "from_y", "to_x", "to_y"]
	var fields := {}
	for field in field_names:
		var parsed = _query_num(step, field, 0.0)
		if not parsed["ok"]:
			return _err("scenario.malformed", "physics_raycast field '" + field + "' must be a number")
		fields[field] = parsed["value"]
	var mask_field = _query_int(step, "mask", 4294967295)
	if not mask_field["ok"]:
		return _err("scenario.malformed", "physics_raycast field 'mask' must be an integer")
	var mask: int = int(mask_field["value"])
	if mask < 0 or mask > 4294967295:
		return _err("scenario.argument_invalid", "physics query mask must be a 32-bit unsigned integer")
	var bodies_field = _query_bool(step, "bodies", true)
	if not bodies_field["ok"]:
		return _err("scenario.malformed", "physics_raycast field 'bodies' must be a bool")
	var areas_field = _query_bool(step, "areas", false)
	if not areas_field["ok"]:
		return _err("scenario.malformed", "physics_raycast field 'areas' must be a bool")
	var inside_field = _query_bool(step, "hit_from_inside", false)
	if not inside_field["ok"]:
		return _err("scenario.malformed", "physics_raycast field 'hit_from_inside' must be a bool")
	var space = _physics_space()
	var query := PhysicsRayQueryParameters2D.create(
		Vector2(fields["from_x"], fields["from_y"]),
		Vector2(fields["to_x"], fields["to_y"]),
		mask
	)
	query.collide_with_bodies = bool(bodies_field["value"])
	query.collide_with_areas = bool(areas_field["value"])
	query.hit_from_inside = bool(inside_field["value"])
	var result = space.intersect_ray(query)
	var hits := []
	if not result.is_empty():
		var collider = result.get("collider")
		var path := ""
		if collider != null and collider is Node:
			path = str(collider.get_path())
		hits.append(
			_physics_ray_hit_json(
				path,
				int(result.get("shape", 0)),
				result.get("position", Vector2.ZERO),
				result.get("normal", Vector2.ZERO)
			)
		)
	_trace_lines.append(_physics_query_event(str(label_value), "ray", hits))
	return null


func _step_physics_point_query(step: Dictionary):
	var label_value = step.get("label")
	if typeof(label_value) != TYPE_STRING or str(label_value) == "":
		return _err("scenario.malformed", "physics_point_query requires field 'label'")
	var x_field = _query_num(step, "x", 0.0)
	if not x_field["ok"]:
		return _err("scenario.malformed", "physics_point_query field 'x' must be a number")
	var y_field = _query_num(step, "y", 0.0)
	if not y_field["ok"]:
		return _err("scenario.malformed", "physics_point_query field 'y' must be a number")
	var mask_field = _query_int(step, "mask", 4294967295)
	if not mask_field["ok"]:
		return _err("scenario.malformed", "physics_point_query field 'mask' must be an integer")
	var mask: int = int(mask_field["value"])
	if mask < 0 or mask > 4294967295:
		return _err("scenario.argument_invalid", "physics query mask must be a 32-bit unsigned integer")
	var bodies_field = _query_bool(step, "bodies", true)
	if not bodies_field["ok"]:
		return _err("scenario.malformed", "physics_point_query field 'bodies' must be a bool")
	var areas_field = _query_bool(step, "areas", false)
	if not areas_field["ok"]:
		return _err("scenario.malformed", "physics_point_query field 'areas' must be a bool")
	var space = _physics_space()
	var params := PhysicsPointQueryParameters2D.new()
	params.position = Vector2(x_field["value"], y_field["value"])
	params.collision_mask = mask
	params.collide_with_bodies = bool(bodies_field["value"])
	params.collide_with_areas = bool(areas_field["value"])
	var results = space.intersect_point(params, 128)
	var hits := _physics_overlap_hits(results)
	_trace_lines.append(_physics_query_event(str(label_value), "point", hits))
	return null


func _step_physics_shape_query(step: Dictionary):
	var label_value = step.get("label")
	if typeof(label_value) != TYPE_STRING or str(label_value) == "":
		return _err("scenario.malformed", "physics_shape_query requires field 'label'")
	var cls_value = step.get("shape_class")
	if typeof(cls_value) != TYPE_STRING or str(cls_value) == "":
		return _err("scenario.malformed", "physics_shape_query requires field 'shape_class'")
	var defaults := {
		"radius": 10.0,
		"width": 20.0,
		"height": 30.0,
		"a_x": 0.0,
		"a_y": 0.0,
		"b_x": 0.0,
		"b_y": 10.0,
		"normal_x": 0.0,
		"normal_y": -1.0,
		"distance": 0.0,
		"x": 0.0,
		"y": 0.0,
		"rotation": 0.0,
	}
	var fields := {}
	for field in defaults.keys():
		var parsed = _query_num(step, field, float(defaults[field]))
		if not parsed["ok"]:
			return _err("scenario.malformed", "physics_shape_query field '" + field + "' must be a number")
		fields[field] = parsed["value"]
	var mask_field = _query_int(step, "mask", 4294967295)
	if not mask_field["ok"]:
		return _err("scenario.malformed", "physics_shape_query field 'mask' must be an integer")
	var mask: int = int(mask_field["value"])
	if mask < 0 or mask > 4294967295:
		return _err("scenario.argument_invalid", "physics query mask must be a 32-bit unsigned integer")
	var bodies_field = _query_bool(step, "bodies", true)
	if not bodies_field["ok"]:
		return _err("scenario.malformed", "physics_shape_query field 'bodies' must be a bool")
	var areas_field = _query_bool(step, "areas", false)
	if not areas_field["ok"]:
		return _err("scenario.malformed", "physics_shape_query field 'areas' must be a bool")
	var max_field = _query_int(step, "max_results", 32)
	if not max_field["ok"]:
		return _err("scenario.malformed", "physics_shape_query field 'max_results' must be an integer")
	var max_results: int = int(max_field["value"])
	if max_results <= 0 or max_results > 128:
		return _err("physics.limit_exceeded", "physics query max_results must be between 1 and 128")
	var cls_name := str(cls_value)
	var shape: Shape2D
	if cls_name == "CircleShape2D":
		var circle := CircleShape2D.new()
		circle.radius = float(fields["radius"])
		shape = circle
	elif cls_name == "RectangleShape2D":
		var rect := RectangleShape2D.new()
		rect.size = Vector2(fields["width"], fields["height"])
		shape = rect
	elif cls_name == "CapsuleShape2D":
		var capsule := CapsuleShape2D.new()
		capsule.radius = float(fields["radius"])
		capsule.height = float(fields["height"])
		shape = capsule
	elif cls_name == "SegmentShape2D":
		var segment := SegmentShape2D.new()
		segment.a = Vector2(fields["a_x"], fields["a_y"])
		segment.b = Vector2(fields["b_x"], fields["b_y"])
		shape = segment
	elif cls_name == "WorldBoundaryShape2D":
		var boundary := WorldBoundaryShape2D.new()
		boundary.normal = Vector2(fields["normal_x"], fields["normal_y"])
		boundary.distance = float(fields["distance"])
		shape = boundary
	else:
		return _err("physics.unsupported_shape", "shape class '" + cls_name + "' is not supported in this stage")
	var space = _physics_space()
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = shape
	params.transform = Transform2D(float(fields["rotation"]), Vector2(fields["x"], fields["y"]))
	params.collision_mask = mask
	params.collide_with_bodies = bool(bodies_field["value"])
	params.collide_with_areas = bool(areas_field["value"])
	var results = space.intersect_shape(params, max_results)
	var hits := _physics_overlap_hits(results)
	_trace_lines.append(_physics_query_event(str(label_value), "shape", hits))
	return null


func _physics_space():
	return root.find_world_2d().direct_space_state


func _physics_space_3d():
	return root.find_world_3d().direct_space_state


func _physics_ray_hit_json_3d(path: String, shape_index: int, point: Vector3, normal: Vector3) -> String:
	return '{"path":' + _js(path) + ',"shape":' + str(shape_index) \
		+ ',"point":[' + _bloodot_float(point.x) + "," + _bloodot_float(point.y) + "," + _bloodot_float(point.z) + "]" \
		+ ',"normal":[' + _bloodot_float(normal.x) + "," + _bloodot_float(normal.y) + "," + _bloodot_float(normal.z) + "]}"


func _step_physics_raycast_3d(step: Dictionary):
	var label_value = step.get("label")
	if typeof(label_value) != TYPE_STRING or str(label_value) == "":
		return _err("scenario.malformed", "physics_raycast_3d requires field 'label'")
	var field_names := ["from_x", "from_y", "from_z", "to_x", "to_y", "to_z"]
	var fields := {}
	for field in field_names:
		var parsed = _query_num(step, field, 0.0)
		if not parsed["ok"]:
			return _err("scenario.malformed", "physics_raycast_3d field '" + field + "' must be a number")
		fields[field] = parsed["value"]
	var mask_field = _query_int(step, "mask", 4294967295)
	if not mask_field["ok"]:
		return _err("scenario.malformed", "physics_raycast_3d field 'mask' must be an integer")
	var mask: int = int(mask_field["value"])
	if mask < 0 or mask > 4294967295:
		return _err("scenario.argument_invalid", "physics query mask must be a 32-bit unsigned integer")
	var bodies_field = _query_bool(step, "bodies", true)
	if not bodies_field["ok"]:
		return _err("scenario.malformed", "physics_raycast_3d field 'bodies' must be a bool")
	var areas_field = _query_bool(step, "areas", false)
	if not areas_field["ok"]:
		return _err("scenario.malformed", "physics_raycast_3d field 'areas' must be a bool")
	var inside_field = _query_bool(step, "hit_from_inside", false)
	if not inside_field["ok"]:
		return _err("scenario.malformed", "physics_raycast_3d field 'hit_from_inside' must be a bool")
	var space = _physics_space_3d()
	var query := PhysicsRayQueryParameters3D.create(
		Vector3(fields["from_x"], fields["from_y"], fields["from_z"]),
		Vector3(fields["to_x"], fields["to_y"], fields["to_z"]),
		mask
	)
	query.collide_with_bodies = bool(bodies_field["value"])
	query.collide_with_areas = bool(areas_field["value"])
	query.hit_from_inside = bool(inside_field["value"])
	var result = space.intersect_ray(query)
	var hits := []
	if not result.is_empty():
		var collider = result.get("collider")
		var path := ""
		if collider != null and collider is Node:
			path = str(collider.get_path())
		hits.append(
			_physics_ray_hit_json_3d(
				path,
				int(result.get("shape", 0)),
				result.get("position", Vector3.ZERO),
				result.get("normal", Vector3.ZERO)
			)
		)
	_trace_lines.append(_physics_query_event(str(label_value), "ray3d", hits))
	return null


func _step_physics_point_query_3d(step: Dictionary):
	var label_value = step.get("label")
	if typeof(label_value) != TYPE_STRING or str(label_value) == "":
		return _err("scenario.malformed", "physics_point_query_3d requires field 'label'")
	var x_field = _query_num(step, "x", 0.0)
	var y_field = _query_num(step, "y", 0.0)
	var z_field = _query_num(step, "z", 0.0)
	if not x_field["ok"] or not y_field["ok"] or not z_field["ok"]:
		return _err("scenario.malformed", "physics_point_query_3d fields x, y, z must be numbers")
	var mask_field = _query_int(step, "mask", 4294967295)
	if not mask_field["ok"]:
		return _err("scenario.malformed", "physics_point_query_3d field 'mask' must be an integer")
	var mask: int = int(mask_field["value"])
	if mask < 0 or mask > 4294967295:
		return _err("scenario.argument_invalid", "physics query mask must be a 32-bit unsigned integer")
	var bodies_field = _query_bool(step, "bodies", true)
	if not bodies_field["ok"]:
		return _err("scenario.malformed", "physics_point_query_3d field 'bodies' must be a bool")
	var areas_field = _query_bool(step, "areas", false)
	if not areas_field["ok"]:
		return _err("scenario.malformed", "physics_point_query_3d field 'areas' must be a bool")
	var space = _physics_space_3d()
	var params := PhysicsPointQueryParameters3D.new()
	params.position = Vector3(x_field["value"], y_field["value"], z_field["value"])
	params.collision_mask = mask
	params.collide_with_bodies = bool(bodies_field["value"])
	params.collide_with_areas = bool(areas_field["value"])
	var results = space.intersect_point(params, 128)
	var hits := _physics_overlap_hits(results)
	_trace_lines.append(_physics_query_event(str(label_value), "point3d", hits))
	return null


func _step_physics_shape_query_3d(step: Dictionary):
	var label_value = step.get("label")
	if typeof(label_value) != TYPE_STRING or str(label_value) == "":
		return _err("scenario.malformed", "physics_shape_query_3d requires field 'label'")
	var cls_value = step.get("shape_class")
	if typeof(cls_value) != TYPE_STRING or str(cls_value) == "":
		return _err("scenario.malformed", "physics_shape_query_3d requires field 'shape_class'")
	var defaults := {
		"radius": 0.5,
		"height": 2.0,
		"sx": 1.0,
		"sy": 1.0,
		"sz": 1.0,
		"normal_x": 0.0,
		"normal_y": 1.0,
		"normal_z": 0.0,
		"distance": 0.0,
		"x": 0.0,
		"y": 0.0,
		"z": 0.0,
		"rotation_x": 0.0,
		"rotation_y": 0.0,
		"rotation_z": 0.0,
	}
	var fields := {}
	for field in defaults.keys():
		var parsed = _query_num(step, field, float(defaults[field]))
		if not parsed["ok"]:
			return _err("scenario.malformed", "physics_shape_query_3d field '" + field + "' must be a number")
		fields[field] = parsed["value"]
	var mask_field = _query_int(step, "mask", 4294967295)
	if not mask_field["ok"]:
		return _err("scenario.malformed", "physics_shape_query_3d field 'mask' must be an integer")
	var mask: int = int(mask_field["value"])
	if mask < 0 or mask > 4294967295:
		return _err("scenario.argument_invalid", "physics query mask must be a 32-bit unsigned integer")
	var bodies_field = _query_bool(step, "bodies", true)
	if not bodies_field["ok"]:
		return _err("scenario.malformed", "physics_shape_query_3d field 'bodies' must be a bool")
	var areas_field = _query_bool(step, "areas", false)
	if not areas_field["ok"]:
		return _err("scenario.malformed", "physics_shape_query_3d field 'areas' must be a bool")
	var max_field = _query_int(step, "max_results", 32)
	if not max_field["ok"]:
		return _err("scenario.malformed", "physics_shape_query_3d field 'max_results' must be an integer")
	var max_results: int = int(max_field["value"])
	if max_results <= 0 or max_results > 128:
		return _err("physics.limit_exceeded", "physics query max_results must be between 1 and 128")
	var cls_name := str(cls_value)
	var shape: Shape3D
	if cls_name == "SphereShape3D":
		var sphere := SphereShape3D.new()
		sphere.radius = float(fields["radius"])
		shape = sphere
	elif cls_name == "BoxShape3D":
		var box := BoxShape3D.new()
		box.size = Vector3(fields["sx"], fields["sy"], fields["sz"])
		shape = box
	elif cls_name == "CapsuleShape3D":
		var capsule := CapsuleShape3D.new()
		capsule.radius = float(fields["radius"])
		capsule.height = float(fields["height"])
		shape = capsule
	elif cls_name == "CylinderShape3D":
		var cylinder := CylinderShape3D.new()
		cylinder.radius = float(fields["radius"])
		cylinder.height = float(fields["height"])
		shape = cylinder
	elif cls_name == "WorldBoundaryShape3D":
		var boundary := WorldBoundaryShape3D.new()
		boundary.plane = Plane(Vector3(fields["normal_x"], fields["normal_y"], fields["normal_z"]), float(fields["distance"]))
		shape = boundary
	else:
		return _err("physics.unsupported_shape", "shape class '" + cls_name + "' is not supported in this stage")
	var space = _physics_space_3d()
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	var basis := Basis.from_euler(Vector3(fields["rotation_x"], fields["rotation_y"], fields["rotation_z"]), 2)
	params.transform = Transform3D(basis, Vector3(fields["x"], fields["y"], fields["z"]))
	params.collision_mask = mask
	params.collide_with_bodies = bool(bodies_field["value"])
	params.collide_with_areas = bool(areas_field["value"])
	var results = space.intersect_shape(params, max_results)
	var hits := _physics_overlap_hits(results)
	_trace_lines.append(_physics_query_event(str(label_value), "shape3d", hits))
	return null


func _optional_field_int(step: Dictionary, field: String):
	if not step.has(field):
		return {"ok": true, "value": null}
	var raw = step.get(field)
	if not _is_integer(raw):
		return {"ok": false}
	return {"ok": true, "value": int(raw)}


func _step_probe(step: Dictionary):
	var parent_value = step.get("parent")
	if typeof(parent_value) != TYPE_STRING or str(parent_value) == "":
		return _err("scenario.malformed", "probe requires field 'parent'")
	var name_value = step.get("name")
	if typeof(name_value) != TYPE_STRING or str(name_value) == "":
		return _err("scenario.malformed", "probe requires field 'name'")
	var label := str(name_value)
	if step.has("label"):
		if typeof(step.get("label")) != TYPE_STRING:
			return _err("scenario.malformed", "probe field 'label' must be a string")
		label = str(step.get("label"))
	var into = null
	if step.has("into"):
		if typeof(step.get("into")) != TYPE_STRING:
			return _err("scenario.malformed", "probe field 'into' must be a string")
		into = str(step.get("into"))
	var process_flag := true
	if step.has("process"):
		if typeof(step.get("process")) != TYPE_BOOL:
			return _err("scenario.malformed", "probe field 'process' must be a bool")
		process_flag = bool(step.get("process"))
	var physics_flag := true
	if step.has("physics_process"):
		if typeof(step.get("physics_process")) != TYPE_BOOL:
			return _err("scenario.malformed", "probe field 'physics_process' must be a bool")
		physics_flag = bool(step.get("physics_process"))
	var mode_field = _optional_field_int(step, "process_mode")
	if not mode_field["ok"]:
		return _err("scenario.malformed", "probe field 'process_mode' must be an integer")
	var prio_field = _optional_field_int(step, "process_priority")
	if not prio_field["ok"]:
		return _err("scenario.malformed", "probe field 'process_priority' must be an integer")
	var pprio_field = _optional_field_int(step, "physics_priority")
	if not pprio_field["ok"]:
		return _err("scenario.malformed", "probe field 'physics_priority' must be an integer")
	var parent = _find_node(str(parent_value))
	if parent == null:
		return _err("scenario.target_not_found", "node target '" + str(parent_value) + "' was not found")
	var probe = ProbeNode.new()
	probe.driver = self
	probe.label = label
	probe.name = str(name_value)
	if mode_field["value"] != null:
		var mode_value := int(mode_field["value"])
		if mode_value < 0 or mode_value > 4:
			return _err("scenario.argument_invalid", "process mode must be between 0 and 4")
		probe.set_process_mode(mode_value)
	if prio_field["value"] != null:
		probe.set_process_priority(int(prio_field["value"]))
	if pprio_field["value"] != null:
		probe.set_physics_process_priority(int(pprio_field["value"]))
	parent.add_child(probe)
	probe.set_process(process_flag)
	probe.set_physics_process(physics_flag)
	if into != null:
		_vars[into] = probe
	return null


func _emit_node_added(node: Node) -> void:
	_trace_lines.append(
		'{"v":1,"event":"node_added","path":'
		+ _js(str(node.get_path()))
		+ ',"class":'
		+ _js(node.get_class())
		+ "}"
	)
	for child in node.get_children():
		_emit_node_added(child)


func _is_control_cls(cls_name: String) -> bool:
	return cls_name in [
		"Control", "Container", "BoxContainer", "HBoxContainer", "VBoxContainer",
		"MarginContainer", "PanelContainer", "CenterContainer", "GridContainer",
		"Panel", "Label", "BaseButton", "Button", "LineEdit",
	]


func _is_canvas_item_prop(prop: String) -> bool:
	return prop in [
		"visible", "modulate", "self_modulate", "show_behind_parent", "top_level",
		"z_as_relative", "y_sort_enabled", "use_parent_material", "material",
		"clip_children", "oversampling_with_scale", "light_mask", "visibility_layer",
		"z_index", "texture_filter", "texture_repeat",
	]


func _canvas_item_property_kind(prop: String) -> String:
	if prop in ["visible", "show_behind_parent", "top_level", "z_as_relative", "y_sort_enabled", "use_parent_material"]:
		return "bool"
	if prop in ["modulate", "self_modulate"]:
		return "color"
	if prop == "material":
		return "object"
	if prop in ["clip_children", "oversampling_with_scale", "light_mask", "visibility_layer", "z_index", "texture_filter", "texture_repeat"]:
		return "int"
	return ""


func _control_property_kind(cls_name: String, prop: String) -> String:
	if prop.begins_with("theme_override_colors/"):
		return "color" if prop.length() > 22 else ""
	if prop.begins_with("theme_override_constants/"):
		return "int" if prop.length() > 25 else ""
	if prop.begins_with("theme_override_fonts/"):
		return "object" if prop.length() > 22 else ""
	if prop.begins_with("theme_override_font_sizes/"):
		return "int" if prop.length() > 27 else ""
	if prop.begins_with("theme_override_styles/"):
		return "object" if prop.length() > 23 else ""
	var canvas_kind := _canvas_item_property_kind(prop)
	if canvas_kind != "":
		return canvas_kind
	if prop in ["custom_minimum_size", "size", "position", "global_position"]:
		return "vector2"
	if prop in ["clip_contents"]:
		return "bool"
	if prop in ["anchor_left", "anchor_top", "anchor_right", "anchor_bottom",
			"offset_left", "offset_top", "offset_right", "offset_bottom",
			"size_flags_stretch_ratio"]:
		return "float"
	if prop in ["grow_horizontal", "grow_vertical", "size_flags_horizontal", "size_flags_vertical", "focus_mode", "mouse_filter"]:
		return "int"
	if prop in ["focus_neighbor_left", "focus_neighbor_top", "focus_neighbor_right", "focus_neighbor_bottom", "focus_next", "focus_previous"]:
		return "node_path"
	if cls_name in ["BaseButton", "Button"] and prop == "action_mode":
		return "int"
	if prop == "theme":
		return "object"
	if prop == "theme_type_variation":
		return "string_name"
	if cls_name in ["BoxContainer", "HBoxContainer", "VBoxContainer", "Button", "LineEdit"] and prop == "alignment":
		return "int"
	if cls_name == "GridContainer" and prop == "columns":
		return "int"
	if cls_name == "Label":
		if prop == "text":
			return "string"
		if prop in ["horizontal_alignment", "vertical_alignment", "autowrap_mode", "text_overrun_behavior"]:
			return "int"
		if prop == "clip_text":
			return "bool"
	if cls_name in ["BaseButton", "Button"]:
		if prop in ["disabled", "toggle_mode", "button_pressed"]:
			return "bool"
		if cls_name == "Button" and prop == "text":
			return "string"
		if cls_name == "Button" and prop == "clip_text":
			return "bool"
	if cls_name == "LineEdit":
		if prop in ["text", "placeholder_text"]:
			return "string"
		if prop in ["alignment", "max_length", "caret_column"]:
			return "int"
		if prop == "editable":
			return "bool"
	return ""


func _node2d_property_kind(prop: String) -> String:
	if prop in ["visible", "show_behind_parent", "top_level", "z_as_relative", "y_sort_enabled", "use_parent_material"]:
		return "bool"
	if prop in ["modulate", "self_modulate"]:
		return "color"
	if prop == "material":
		return "object"
	if prop in ["position", "scale", "global_position", "global_scale"]:
		return "vector2"
	if prop in ["rotation", "rotation_degrees", "skew", "global_rotation", "global_rotation_degrees", "global_skew"]:
		return "float"
	if prop in ["clip_children", "oversampling_with_scale", "light_mask", "visibility_layer", "z_index", "texture_filter", "texture_repeat"]:
		return "int"
	return ""


func _particle_property_kind(cls_name: String, prop: String) -> String:
	if cls_name != "CPUParticles2D" and cls_name != "GPUParticles2D":
		return ""
	var cpu := cls_name == "CPUParticles2D"
	var gpu := cls_name == "GPUParticles2D"
	if prop in ["emitting", "one_shot", "use_fixed_seed", "fract_delta", "local_coords"]:
		return "bool"
	if gpu and prop == "interpolate":
		return "bool"
	if cpu and prop in ["split_scale", "particle_flag_align_y"]:
		return "bool"
	if prop in ["amount", "seed", "fixed_fps", "draw_order"]:
		return "int"
	if cpu and prop == "emission_shape":
		return "int"
	if prop in ["lifetime", "preprocess", "speed_scale", "explosiveness", "randomness"]:
		return "float"
	if cpu and prop == "lifetime_randomness":
		return "float"
	if gpu and prop == "amount_ratio":
		return "float"
	if gpu and prop == "visibility_rect":
		return "rect2"
	if prop == "texture":
		return "object"
	if gpu and prop == "process_material":
		return "object"
	if cpu and prop in [
		"direction", "gravity", "emission_rect_extents",
	]:
		return "vector2"
	if cpu and prop in ["emission_points", "emission_normals"]:
		return "packed_vector2"
	if cpu and prop == "emission_colors":
		return "packed_color"
	if cpu and prop == "color":
		return "color"
	if cpu and prop in ["color_ramp", "color_initial_ramp"]:
		return "object"
	if cpu and (prop in [
		"emission_sphere_radius", "emission_ring_inner_radius", "emission_ring_radius",
		"spread", "initial_velocity_min", "initial_velocity_max",
		"angular_velocity_min", "angular_velocity_max", "orbit_velocity_min",
		"orbit_velocity_max", "linear_accel_min", "linear_accel_max",
		"radial_accel_min", "radial_accel_max", "tangential_accel_min",
		"tangential_accel_max", "damping_min", "damping_max",
		"angle_min", "angle_max", "scale_amount_min", "scale_amount_max",
		"hue_variation_min", "hue_variation_max",
	]):
		return "float"
	if cpu and prop.ends_with("_curve"):
		return "object"
	if cpu and prop in ["scale_curve_x", "scale_curve_y"]:
		return "object"
	return ""


func _is_node2d_cls(cls_name: String) -> bool:
	return cls_name == "Node2D" or cls_name == "Sprite2D" or cls_name == "Camera2D" \
		or cls_name == "StaticBody2D" or cls_name == "RigidBody2D" \
		or cls_name == "CharacterBody2D" or cls_name == "Area2D" \
		or cls_name == "CollisionShape2D" or cls_name == "CPUParticles2D" \
		or cls_name == "GPUParticles2D" or cls_name in ["Path2D", "PathFollow2D", "RayCast2D", "ShapeCast2D", "RemoteTransform2D", "CanvasModulate", "Light2D", "PointLight2D", "DirectionalLight2D", "LightOccluder2D"]


func _is_node3d_cls(cls_name: String) -> bool:
	return cls_name in ["Node3D", "Camera3D", "MeshInstance3D", "DirectionalLight3D", "OmniLight3D", "SpotLight3D", "StaticBody3D", "RigidBody3D", "CharacterBody3D", "Area3D", "CollisionShape3D", "Joint3D", "PinJoint3D", "HingeJoint3D", "SliderJoint3D", "ConeTwistJoint3D", "Path3D", "PathFollow3D", "RayCast3D", "ShapeCast3D", "SpringArm3D", "RemoteTransform3D"]


func _helper_node_class(cls_name: String) -> bool:
	return cls_name in ["Path2D", "Path3D", "PathFollow2D", "PathFollow3D", "RayCast2D", "RayCast3D", "ShapeCast2D", "ShapeCast3D", "SpringArm3D", "RemoteTransform2D", "RemoteTransform3D", "CanvasModulate", "Light2D", "PointLight2D", "DirectionalLight2D", "LightOccluder2D"]


func _helper_property_kind(cls_name: String, prop: String) -> String:
	if cls_name == "Path2D":
		return "object" if prop == "curve" else ""
	if cls_name == "Path3D":
		if prop == "curve":
			return "object"
		return "color" if prop == "debug_custom_color" else ""
	if cls_name == "PathFollow2D" or cls_name == "PathFollow3D":
		if prop in ["progress", "progress_ratio", "h_offset", "v_offset"]:
			return "float"
		if prop == "rotates" and cls_name == "PathFollow2D":
			return "bool"
		if prop in ["cubic_interp", "loop", "use_model_front", "tilt_enabled"]:
			return "bool"
		return "int" if prop == "rotation_mode" else ""
	if cls_name == "RayCast2D" or cls_name == "RayCast3D":
		if prop in ["enabled", "exclude_parent", "hit_from_inside", "collide_with_areas", "collide_with_bodies", "hit_back_faces"]:
			return "bool"
		if prop == "target_position":
			return "vector3" if cls_name == "RayCast3D" else "vector2"
		if prop in ["collision_mask", "debug_shape_thickness"]:
			return "int"
		if prop == "debug_shape_custom_color":
			return "color"
		return ""
	if cls_name == "ShapeCast2D" or cls_name == "ShapeCast3D":
		if prop in ["enabled", "exclude_parent", "collide_with_areas", "collide_with_bodies"]:
			return "bool"
		if prop == "shape":
			return "object"
		if prop == "target_position":
			return "vector3" if cls_name == "ShapeCast3D" else "vector2"
		if prop == "margin":
			return "float"
		if prop in ["max_results", "collision_mask"]:
			return "int"
		if prop == "collision_result":
			return "any"
		return "color" if prop == "debug_shape_custom_color" else ""
	if cls_name == "SpringArm3D":
		if prop == "shape":
			return "object"
		if prop in ["spring_length", "margin"]:
			return "float"
		return "int" if prop == "collision_mask" else ""
	if cls_name == "RemoteTransform2D" or cls_name == "RemoteTransform3D":
		if prop == "remote_path":
			return "node_path"
		if prop in ["use_global_coordinates", "update_position", "update_rotation", "update_scale"]:
			return "bool"
		return ""
	if cls_name == "CanvasModulate":
		return "color" if prop == "color" else ""
	if cls_name in ["Light2D", "PointLight2D", "DirectionalLight2D"]:
		if prop in ["enabled", "editor_only", "shadow_enabled"]:
			return "bool"
		if prop in ["color", "shadow_color"]:
			return "color"
		if prop in ["energy", "shadow_filter_smooth", "texture_scale", "height", "max_distance"]:
			return "float"
		if prop in ["blend_mode", "range_z_min", "range_z_max", "range_layer_min", "range_layer_max", "range_item_cull_mask", "shadow_filter", "shadow_item_cull_mask"]:
			return "int"
		if prop in ["texture"]:
			return "object"
		if prop == "offset":
			return "vector2"
		return ""
	if cls_name == "LightOccluder2D":
		if prop == "occluder":
			return "object"
		if prop == "sdf_collision":
			return "bool"
		return "int" if prop == "occluder_light_mask" else ""
	return ""


func _helper_node_method_supported(cls_name: String, method: String) -> bool:
	if cls_name == "Path2D" or cls_name == "Path3D":
		if method in ["set_curve", "get_curve"]:
			return true
		return cls_name == "Path3D" and method in ["set_debug_custom_color", "get_debug_custom_color"]
	if cls_name == "PathFollow2D" or cls_name == "PathFollow3D":
		if method in ["set_progress", "get_progress", "set_progress_ratio", "get_progress_ratio", "set_h_offset", "get_h_offset", "set_v_offset", "get_v_offset", "set_cubic_interpolation", "get_cubic_interpolation", "set_loop", "has_loop"]:
			return true
		if cls_name == "PathFollow2D" and method in ["set_rotates", "is_rotating"]:
			return true
		return cls_name == "PathFollow3D" and method in ["set_rotation_mode", "get_rotation_mode", "set_use_model_front", "is_using_model_front", "set_tilt_enabled", "is_tilt_enabled"]
	if cls_name == "RayCast2D" or cls_name == "RayCast3D":
		if method in ["set_enabled", "is_enabled", "set_target_position", "get_target_position", "is_colliding", "force_raycast_update", "get_collider", "get_collider_shape", "get_collision_point", "get_collision_normal", "add_exception", "remove_exception", "clear_exceptions", "set_collision_mask", "get_collision_mask", "set_collision_mask_value", "get_collision_mask_value", "set_exclude_parent_body", "get_exclude_parent_body", "set_collide_with_areas", "is_collide_with_areas_enabled", "set_collide_with_bodies", "is_collide_with_bodies_enabled", "set_hit_from_inside", "is_hit_from_inside_enabled"]:
			return true
		return cls_name == "RayCast3D" and method in ["get_collision_face_index", "set_hit_back_faces", "is_hit_back_faces_enabled"]
	if cls_name == "ShapeCast2D" or cls_name == "ShapeCast3D":
		return method in ["set_enabled", "is_enabled", "set_shape", "get_shape", "set_target_position", "get_target_position", "set_margin", "get_margin", "set_max_results", "get_max_results", "is_colliding", "get_collision_count", "force_shapecast_update", "get_closest_collision_safe_fraction", "get_closest_collision_unsafe_fraction", "get_collision_result"]
	if cls_name == "SpringArm3D":
		return method in ["get_hit_length", "set_length", "get_length", "set_shape", "get_shape", "add_excluded_object", "remove_excluded_object", "clear_excluded_objects", "set_collision_mask", "get_collision_mask", "set_margin", "get_margin"]
	if cls_name == "RemoteTransform2D" or cls_name == "RemoteTransform3D":
		return method in ["set_remote_node", "get_remote_node", "force_update_cache", "set_use_global_coordinates", "get_use_global_coordinates", "set_update_position", "get_update_position", "set_update_rotation", "get_update_rotation", "set_update_scale", "get_update_scale"]
	return false


func _helper_node_call(node, method: String, args: Array):
	var call_args := args.duplicate()
	if method in ["set_progress", "set_progress_ratio", "set_h_offset", "set_v_offset", "set_length", "set_margin"]:
		if call_args.size() == 1:
			call_args[0] = float(call_args[0])
	elif method == "set_collision_mask_value":
		if call_args.size() == 2:
			call_args[0] = int(call_args[0])
			call_args[1] = bool(call_args[1])
	return {"value": node.callv(method, call_args)}



func _node3d_property_kind(cls_name: String, prop: String) -> String:
	if prop == "transform" or prop == "global_transform":
		return "transform3d"
	if prop == "quaternion":
		return "quaternion"
	if prop == "basis" or prop == "global_basis":
		return "basis"
	if prop in ["position", "rotation", "rotation_degrees", "scale", "global_position", "global_rotation", "global_rotation_degrees"]:
		return "vector3"
	if prop == "rotation_order":
		return "int"
	if prop == "top_level" or prop == "visible":
		return "bool"
	if cls_name == "Camera3D":
		if prop in ["fov", "near", "far", "size", "h_offset", "v_offset"]:
			return "float"
		if prop in ["projection", "keep_aspect", "cull_mask"]:
			return "int"
		if prop == "current":
			return "bool"
		if prop == "frustum_offset":
			return "vector2"
	if cls_name == "MeshInstance3D":
		if prop == "layers":
			return "int"
		if prop == "material_override" or prop == "mesh":
			return "object"
	if cls_name in ["DirectionalLight3D", "OmniLight3D", "SpotLight3D"]:
		if prop == "light_color":
			return "color"
		if prop in ["light_energy", "shadow_opacity"]:
			return "float"
		if prop == "light_cull_mask":
			return "int"
		if prop == "shadow_enabled":
			return "bool"
		if cls_name == "OmniLight3D":
			if prop in ["omni_range", "omni_attenuation"]:
				return "float"
		if cls_name == "SpotLight3D":
			if prop in ["spot_range", "spot_attenuation", "spot_angle", "spot_angle_attenuation"]:
				return "float"
	return ""


func _physics_property_kind(cls_name: String, prop: String) -> String:
	if cls_name in ["StaticBody2D", "RigidBody2D", "CharacterBody2D", "Area2D"]:
		if prop == "collision_layer" or prop == "collision_mask":
			return "int"
	if cls_name == "StaticBody2D":
		if prop == "constant_linear_velocity":
			return "vector2"
		if prop == "constant_angular_velocity":
			return "float"
	if cls_name == "RigidBody2D":
		if prop in ["linear_velocity", "constant_force"]:
			return "vector2"
		if prop in ["lock_rotation", "freeze", "contact_monitor"]:
			return "bool"
		if prop in ["linear_damp_mode", "angular_damp_mode", "freeze_mode", "max_contacts_reported"]:
			return "int"
		if prop in ["mass", "gravity_scale", "linear_damp", "angular_velocity", "angular_damp", "constant_torque"]:
			return "float"
	if cls_name == "CharacterBody2D":
		if prop in ["up_direction", "velocity"]:
			return "vector2"
		if prop in ["slide_on_ceiling", "floor_stop_on_slope", "floor_constant_speed", "floor_block_on_wall"]:
			return "bool"
		if prop in ["motion_mode", "max_slides", "platform_on_leave", "platform_floor_layers", "platform_wall_layers"]:
			return "int"
		if prop in ["wall_min_slide_angle", "floor_max_angle", "floor_snap_length", "safe_margin"]:
			return "float"
	if cls_name == "Area2D":
		if prop in ["gravity_direction", "gravity_point_center"]:
			return "vector2"
		if prop in ["monitoring", "monitorable", "gravity_point"]:
			return "bool"
		if prop in ["priority", "gravity_space_override"]:
			return "int"
		if prop in ["gravity", "gravity_point_unit_distance"]:
			return "float"
	if cls_name == "CollisionShape2D":
		if prop == "shape":
			return "object"
		if prop == "disabled":
			return "bool"
	if cls_name in ["CollisionObject3D", "StaticBody3D", "RigidBody3D", "CharacterBody3D", "Area3D", "CollisionShape3D"]:
		if prop == "collision_layer" or prop == "collision_mask":
			return "int"
	if cls_name == "StaticBody3D":
		if prop in ["constant_linear_velocity", "constant_angular_velocity"]:
			return "vector3"
	if cls_name == "RigidBody3D":
		if prop in ["linear_velocity", "angular_velocity", "constant_force", "constant_torque"]:
			return "vector3"
		if prop in ["lock_rotation", "freeze", "contact_monitor"]:
			return "bool"
		if prop in ["linear_damp_mode", "angular_damp_mode", "freeze_mode", "max_contacts_reported"]:
			return "int"
		if prop in ["mass", "gravity_scale", "linear_damp", "angular_damp"]:
			return "float"
	if cls_name == "CharacterBody3D":
		if prop in ["up_direction", "velocity"]:
			return "vector3"
		if prop in ["slide_on_ceiling", "floor_stop_on_slope", "floor_constant_speed", "floor_block_on_wall"]:
			return "bool"
		if prop in ["motion_mode", "max_slides", "platform_on_leave", "platform_floor_layers", "platform_wall_layers"]:
			return "int"
		if prop in ["wall_min_slide_angle", "floor_max_angle", "floor_snap_length", "safe_margin"]:
			return "float"
	if cls_name == "Area3D":
		if prop in ["gravity_direction", "gravity_point_center"]:
			return "vector3"
		if prop in ["monitoring", "monitorable", "gravity_point"]:
			return "bool"
		if prop in ["priority", "gravity_space_override"]:
			return "int"
		if prop in ["gravity", "gravity_point_unit_distance"]:
			return "float"
	if cls_name == "CollisionShape3D":
		if prop == "shape":
			return "object"
		if prop == "disabled":
			return "bool"
	if cls_name in ["Joint3D", "PinJoint3D", "HingeJoint3D", "SliderJoint3D", "ConeTwistJoint3D"]:
		if prop in ["node_a", "node_b"]:
			return "node_path"
		if prop in ["solver_priority"]:
			return "int"
		if prop in ["exclude_nodes_from_collision"]:
			return "bool"
	if cls_name == "ConeTwistJoint3D":
		if prop in ["swing_span", "twist_span", "bias", "softness", "relaxation"]:
			return "float"
	return ""


func _camera2d_property_kind(prop: String) -> String:
	if prop in ["enabled", "ignore_rotation"]:
		return "bool"
	if prop in ["offset", "zoom"]:
		return "vector2"
	if prop == "anchor_mode":
		return "int"
	return ""


func _canvas_layer_property_kind(prop: String) -> String:
	if prop in ["visible", "follow_viewport_enabled"]:
		return "bool"
	if prop == "layer":
		return "int"
	if prop in ["rotation", "follow_viewport_scale"]:
		return "float"
	if prop in ["offset", "scale"]:
		return "vector2"
	if prop == "transform":
		return "transform2d"
	return ""


func _sprite2d_property_kind(prop: String) -> String:
	if prop in ["centered", "flip_h", "flip_v", "region_enabled", "region_filter_clip_enabled"]:
		return "bool"
	if prop in ["hframes", "vframes", "frame"]:
		return "int"
	if prop == "offset":
		return "vector2"
	if prop == "frame_coords":
		return "vector2i"
	if prop == "region_rect":
		return "rect2"
	if prop == "texture":
		return "object"
	return ""


func _timer_property_kind(prop: String) -> String:
	if prop in ["autostart", "ignore_time_scale", "one_shot", "paused"]:
		return "bool"
	if prop == "process_callback":
		return "int"
	if prop == "wait_time":
		return "float"
	return ""


func _viewport_property_kind(cls_name: String, prop: String) -> String:
	if cls_name == "SubViewport":
		if prop == "transparent_bg":
			return "bool"
		if prop == "size":
			return "vector2i"
		if prop == "render_target_update_mode":
			return "int"
	return ""


func _audio_player_property_kind(prop: String) -> String:
	if prop in ["playing", "autoplay", "stream_paused"]:
		return "bool"
	if prop in ["max_polyphony", "mix_target", "playback_type"]:
		return "int"
	if prop in ["volume_db", "volume_linear", "pitch_scale"]:
		return "float"
	if prop == "stream":
		return "object"
	if prop == "bus":
		return "string_name"
	return ""


func _node_script_property_names(node) -> Array:
	var names := []
	var script = node.get_script()
	if script == null:
		return names
	for entry in script.get_script_property_list():
		var prop_name := str(entry.get("name", ""))
		if prop_name != "":
			names.append(prop_name)
	return names


func _script_property_allowed(target, prop: String) -> bool:
	return prop in _node_script_property_names(target)


func _node_property_read(node, prop: String):
	if prop == "script" or prop in _node_script_property_names(node):
		return {"value": node.get(prop)}
	if prop == "name" or prop == "unique_name_in_owner" or prop == "scene_file_path":
		return {"value": node.get(prop)}
	if prop == "owner":
		return {"value": node.get_owner()}
	if prop == "process_mode" or prop == "process_priority" or prop == "process_physics_priority":
		return {"value": int(node.get(prop))}
	if prop.begins_with("metadata/"):
		if prop.length() <= 9:
			return {"error": _err("scenario.property_unsupported", "metadata property name must not be empty")}
		return {"value": node.get(prop)}
	var cls_name := str(node.get_class())
	if _is_control_cls(cls_name):
		var control_kind := _control_property_kind(cls_name, prop)
		if control_kind != "":
			return {"value": node.get(prop)}
	if _is_node2d_cls(cls_name) and _node2d_property_kind(prop) != "":
		return {"value": node.get(prop)}
	if _particle_property_kind(cls_name, prop) != "":
		return {"value": node.get(prop)}
	if cls_name == "Sprite2D" and _sprite2d_property_kind(prop) != "":
		return {"value": node.get(prop)}
	if cls_name == "Camera2D" and _camera2d_property_kind(prop) != "":
		return {"value": node.get(prop)}
	if cls_name == "CanvasLayer" and _canvas_layer_property_kind(prop) != "":
		return {"value": node.get(prop)}
	if cls_name == "Timer" and (prop == "time_left" or _timer_property_kind(prop) != ""):
		return {"value": node.get(prop)}
	if cls_name == "AudioStreamPlayer" and _audio_player_property_kind(prop) != "":
		return {"value": node.get(prop)}
	if cls_name == "SubViewport" and _viewport_property_kind(cls_name, prop) != "":
		return {"value": node.get(prop)}
	if cls_name == "AnimationTree" and (prop in ["tree_root", "advance_expression_base_node", "anim_player"] or prop.begins_with("parameters/")):
		return {"value": node.get(prop)}
	if cls_name == "TileMapLayer" and _tilemap_layer_property_kind(prop) != "":
		return {"value": node.get(prop)}
	if _helper_property_kind(cls_name, prop) != "":
		return {"value": node.get(prop)}
	if cls_name == "WorldEnvironment" and prop == "environment":
		return {"value": node.get(prop)}
	if _nav_node_property_kind(cls_name, prop) != "":
		return {"value": node.get(prop)}
	if _is_node3d_cls(cls_name) and _node3d_property_kind(cls_name, prop) != "":
		return {"value": node.get(prop)}
	if _physics_property_kind(cls_name, prop) != "":
		return {"value": node.get(prop)}
	if node is AnimationMixer and _animation_property_kind(cls_name, prop) != "":
		return {"value": node.get(prop)}
	return {"error": _err("scenario.property_unsupported", "property '" + prop + "' is not supported on " + cls_name)}


func _node_property_write(node, prop: String, raw):
	if prop in _node_script_property_names(node):
		node.set(prop, raw)
		return {"value": node.get(prop)}
	if prop == "name":
		if typeof(raw) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "property 'name' requires a string value")}
		if str(raw) == "":
			return {"error": _err("scenario.argument_invalid", "property 'name' must not be empty")}
		node.set(prop, raw)
		return {"value": raw}
	if prop == "unique_name_in_owner":
		if typeof(raw) != TYPE_BOOL:
			return {"error": _err("scenario.argument_invalid", "property 'unique_name_in_owner' requires a bool value")}
		node.set(prop, raw)
		return {"value": node.get(prop)}
	if prop == "process_mode":
		if typeof(raw) != TYPE_INT:
			return {"error": _err("scenario.argument_invalid", "property 'process_mode' must be an integer")}
		if int(raw) < 0 or int(raw) > 4:
			return {"error": _err("scenario.argument_invalid", "property 'process_mode' must be between 0 and 4")}
		node.set(prop, int(raw))
		return {"value": int(node.get(prop))}
	if prop == "process_priority" or prop == "process_physics_priority":
		if typeof(raw) != TYPE_INT:
			return {"error": _err("scenario.argument_invalid", "property '" + prop + "' must be an integer")}
		node.set(prop, int(raw))
		return {"value": int(node.get(prop))}
	if prop.begins_with("metadata/"):
		var key := prop.substr(9)
		if key == "":
			return {"error": _err("scenario.argument_invalid", "metadata property name must not be empty")}
		node.set_meta(key, raw)
		return {"value": node.get_meta(key)}
	var cls_name := str(node.get_class())
	var kind := ""
	if _is_control_cls(cls_name):
		kind = _control_property_kind(cls_name, prop)
	if kind == "" and _is_node2d_cls(cls_name):
		kind = _node2d_property_kind(prop)
	if kind == "" and cls_name == "Sprite2D":
		kind = _sprite2d_property_kind(prop)
	elif kind == "" and cls_name == "Camera2D":
		kind = _camera2d_property_kind(prop)
	elif kind == "" and cls_name == "CanvasLayer":
		kind = _canvas_layer_property_kind(prop)
	elif kind == "" and cls_name == "Timer":
		kind = _timer_property_kind(prop)
	elif kind == "" and cls_name == "AudioStreamPlayer":
		kind = _audio_player_property_kind(prop)
	elif kind == "" and cls_name == "SubViewport":
		kind = _viewport_property_kind(cls_name, prop)
	elif kind == "" and _nav_node_property_kind(cls_name, prop) != "":
		kind = _nav_node_property_kind(cls_name, prop)
	elif kind == "" and _is_node3d_cls(cls_name):
		kind = _node3d_property_kind(cls_name, prop)
	elif kind == "" and cls_name == "TileMapLayer":
		kind = _tilemap_layer_property_kind(prop)
	elif kind == "" and cls_name == "WorldEnvironment" and prop == "environment":
		kind = "object"
	if kind == "":
		kind = _helper_property_kind(cls_name, prop)
	if kind == "":
		kind = _particle_property_kind(cls_name, prop)
	if kind == "":
		kind = _physics_property_kind(cls_name, prop)
	if kind == "" and node is AnimationMixer:
		kind = _animation_property_kind(cls_name, prop)
	if cls_name == "AnimationTree" and prop.begins_with("parameters/"):
		var current = node.get(prop)
		var converted = raw
		if typeof(current) == TYPE_FLOAT:
			converted = float(raw)
		elif typeof(current) == TYPE_INT:
			converted = int(raw)
		elif typeof(current) == TYPE_BOOL:
			converted = bool(raw)
		elif typeof(current) == TYPE_STRING:
			converted = str(raw)
		node.set(prop, converted)
		return {"value": node.get(prop)}
	if kind != "":
		if cls_name == "SubViewport" and prop == "size":
			if typeof(raw) != TYPE_VECTOR2I:
				return {"error": _err("scenario.argument_invalid", "property 'size' has an invalid value type")}
			if raw.x < 1 or raw.y < 1 or raw.x > 16384 or raw.y > 16384 or raw.x * raw.y > 32000000:
				return {"error": _err("scenario.argument_invalid", "property 'size' must be a positive Vector2i within 16384")}
			node.set(prop, raw)
			return {"value": node.get(prop)}
		if cls_name == "SubViewport" and prop == "render_target_update_mode":
			if typeof(raw) != TYPE_INT:
				return {"error": _err("scenario.argument_invalid", "property 'render_target_update_mode' has an invalid value type")}
			if int(raw) < 0 or int(raw) > 4:
				return {"error": _err("scenario.argument_invalid", "property 'render_target_update_mode' must be between 0 and 4")}
			node.set(prop, raw)
			return {"value": node.get(prop)}
		if kind == "bool":
			if typeof(raw) != TYPE_BOOL:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, raw)
		elif kind == "int":
			if typeof(raw) != TYPE_INT:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, raw)
		elif kind == "float":
			if typeof(raw) != TYPE_INT and typeof(raw) != TYPE_FLOAT:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, float(raw))
		elif kind == "vector2":
			if typeof(raw) != TYPE_VECTOR2:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, raw)
		elif kind == "color":
			if typeof(raw) != TYPE_COLOR:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, raw)
		elif kind == "vector2i":
			if typeof(raw) != TYPE_VECTOR2I:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, raw)
		elif kind == "packed_byte_array":
			if typeof(raw) != TYPE_PACKED_BYTE_ARRAY:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, raw)
		elif kind == "rect2":
			if typeof(raw) != TYPE_RECT2:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, raw)
		elif kind == "packed_vector2":
			if typeof(raw) != TYPE_PACKED_VECTOR2_ARRAY:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, raw)
		elif kind == "packed_color":
			if typeof(raw) != TYPE_PACKED_COLOR_ARRAY:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, raw)
		elif kind == "transform2d":
			if typeof(raw) != TYPE_TRANSFORM2D:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, raw)
		elif kind == "vector3":
			if typeof(raw) != TYPE_VECTOR3:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, raw)
		elif kind == "transform3d":
			if typeof(raw) != TYPE_TRANSFORM3D:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, raw)
		elif kind == "basis":
			if typeof(raw) != TYPE_BASIS:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, raw)
		elif kind == "plane":
			if typeof(raw) != TYPE_PLANE:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, raw)
		elif kind == "quaternion":
			if typeof(raw) != TYPE_QUATERNION:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, raw)
		elif kind == "object":
			var object_ok := raw == null
			if raw is Texture2D and cls_name == "Sprite2D" and prop == "texture":
				object_ok = true
			if raw is AudioStream and cls_name == "AudioStreamPlayer" and prop == "stream":
				object_ok = true
			if raw is Material and prop == "material":
				object_ok = true
			if cls_name == "MeshInstance3D" and prop == "material_override" and raw is Material:
				object_ok = true
			if cls_name == "MeshInstance3D" and prop == "mesh" and raw is Mesh:
				object_ok = true
			if cls_name == "WorldEnvironment" and prop == "environment" and (raw == null or raw is Environment):
				object_ok = true
			if raw is Shape2D and cls_name == "CollisionShape2D":
				object_ok = true
			if raw is Texture2D and prop == "texture" and cls_name in ["CPUParticles2D", "GPUParticles2D"]:
				object_ok = true
			if raw is Material and prop == "process_material":
				object_ok = true
			if raw is Gradient and cls_name == "CPUParticles2D" and prop in ["color_ramp", "color_initial_ramp"]:
				object_ok = true
			if raw is Curve and cls_name == "CPUParticles2D" and (prop.ends_with("_curve") or prop in ["scale_curve_x", "scale_curve_y"]):
				object_ok = true
			if raw is Shape3D and cls_name == "CollisionShape3D":
				object_ok = true
			if raw is Curve2D and cls_name in ["Path2D", "Path3D"] and prop == "curve":
				object_ok = true
			if raw is Curve3D and cls_name == "Path3D" and prop == "curve":
				object_ok = true
			if raw is OccluderPolygon2D and cls_name == "LightOccluder2D" and prop == "occluder":
				object_ok = true
			if raw is Shape2D and cls_name == "ShapeCast2D" and prop == "shape":
				object_ok = true
			if raw is Shape3D and cls_name in ["ShapeCast3D", "SpringArm3D"] and prop == "shape":
				object_ok = true
			if raw is Texture2D and cls_name == "PointLight2D" and prop == "texture":
				object_ok = true
			if cls_name == "AnimationTree" and prop == "tree_root" and (raw is AnimationNodeStateMachine or raw is AnimationNodeBlendTree or raw is AnimationNode):
				object_ok = true
			if raw is Theme and prop == "theme":
				object_ok = true
			if raw is Font and prop.begins_with("theme_override_fonts/"):
				object_ok = true
			if raw is StyleBox and prop.begins_with("theme_override_styles/"):
				object_ok = true
			if not object_ok:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, raw)
		elif kind == "string":
			if typeof(raw) != TYPE_STRING:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, raw)
		elif kind == "string_name":
			if typeof(raw) != TYPE_STRING and typeof(raw) != TYPE_STRING_NAME:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, StringName(str(raw)))
		elif kind == "node_path":
			if typeof(raw) != TYPE_STRING and typeof(raw) != TYPE_STRING_NAME and typeof(raw) != TYPE_NODE_PATH:
				return {"error": _err("scenario.argument_invalid", "property '" + prop + "' has an invalid value type")}
			node.set(prop, NodePath(str(raw)))
		elif kind == "any":
			node.set(prop, raw)
		return {"value": node.get(prop)}
	return {"error": _err("scenario.property_unsupported", "property '" + prop + "' is not supported on " + cls_name)}


func _step_get_property(target: Dictionary, prop: String, into):
	if target["kind"] == "node":
		var node = _find_node(target["path"])
		if node == null:
			return _err("scenario.target_not_found", "node target '" + target["path"] + "' was not found")
		var read = _node_property_read(node, prop)
		if read.has("error"):
			return read["error"]
		var raw = read["value"]
		var value = _norm(raw)
		if into != null:
			_vars[str(into)] = raw
		_trace_lines.append(
			'{"v":1,"event":"property_read","target":'
			+ _js(target["path"])
			+ ',"property":'
			+ _js(prop)
			+ ',"value":'
			+ _js(value)
			+ "}"
		)
		return null
	var name := str(target["name"])
	if not _vars.has(name):
		return _err("scenario.variable_missing", "scenario variable '" + name + "' is not defined")
	var target_value = _vars[name]
	if typeof(target_value) != TYPE_OBJECT:
		return _err("scenario.property_unsupported", "property '" + prop + "' is not supported on a scenario variable")
	if not is_instance_valid(target_value):
		return _err("scenario.target_invalid", "scenario object is no longer valid")
	if target_value is Window:
		if not _window_property_allowed(prop):
			return _err("scenario.property_unsupported", "property '" + prop + "' is not supported on Window")
		var window_raw = target_value.get(prop)
		if into != null:
			_vars[str(into)] = window_raw
		_trace_lines.append(
			'{"v":1,"event":"property_read","target":'
			+ _js("$" + name)
			+ ',"property":'
			+ _js(prop)
			+ ',"value":'
			+ _js(_norm(window_raw))
			+ "}"
		)
		return null
	if target_value is Node:
		var read = _node_property_read(target_value, prop)
		if read.has("error"):
			return read["error"]
		var node_raw = read["value"]
		if into != null:
			_vars[str(into)] = node_raw
		_trace_lines.append(
			'{"v":1,"event":"property_read","target":'
			+ _js("$" + name)
			+ ',"property":'
			+ _js(prop)
			+ ',"value":'
			+ _js(_norm(node_raw))
			+ "}"
		)
		return null
	if target_value is SceneTree:
		if prop != "paused":
			return _err("scenario.property_unsupported", "property '" + prop + "' is not supported on SceneTree")
		var tree_raw = target_value.paused
		if into != null:
			_vars[str(into)] = tree_raw
		_trace_lines.append(
			'{"v":1,"event":"property_read","target":'
			+ _js("$" + name)
			+ ',"property":'
			+ _js(prop)
			+ ',"value":'
			+ _js(_norm(tree_raw))
			+ "}"
		)
		return null
	if str(target_value.get_class()) == "AudioServer":
		if prop != "bus_count":
			return _err("scenario.property_unsupported", "property '" + prop + "' is not supported on AudioServer")
		var server_raw = target_value.get(prop)
		if into != null:
			_vars[str(into)] = server_raw
		_trace_lines.append(
			'{"v":1,"event":"property_read","target":'
			+ _js("$" + name)
			+ ',"property":'
			+ _js(prop)
			+ ',"value":'
			+ _js(_norm(server_raw))
			+ "}"
		)
		return null
	if str(target_value.get_class()) == "Input":
		if prop != "mouse_mode":
			return _err("scenario.property_unsupported", "property '" + prop + "' is not supported on Input")
		var input_raw = target_value.get(prop)
		if into != null:
			_vars[str(into)] = input_raw
		_trace_lines.append(
			'{"v":1,"event":"property_read","target":'
			+ _js("$" + name)
			+ ',"property":'
			+ _js(prop)
			+ ',"value":'
			+ _js(_norm(input_raw))
			+ "}"
		)
		return null
	if not (target_value is Resource) and not (target_value is NavigationPathQueryParameters2D or target_value is NavigationPathQueryResult2D or target_value is NavigationPathQueryParameters3D or target_value is NavigationPathQueryResult3D) and str(target_value.get_class()) != "TileData":
		return _err("scenario.property_unsupported", "property '" + prop + "' is not supported on a scenario variable")
	var cls_name := str(target_value.get_class())
	if not _resource_class_supported(cls_name):
		return _err("scenario.property_unsupported", "property '" + prop + "' is not supported on a scenario variable")
	if not _resource_property_allowed(cls_name, prop) and not _script_property_allowed(target_value, prop):
		return _err("scenario.property_unsupported", "property '" + prop + "' is not supported on resource '" + cls_name + "'")
	var raw = target_value.get(prop)
	if into != null:
		_vars[str(into)] = raw
	_trace_lines.append(
		'{"v":1,"event":"property_read","target":'
		+ _js("$" + name)
		+ ',"property":'
		+ _js(prop)
		+ ',"value":'
		+ _js(_norm(raw))
		+ "}"
	)
	return null


func _resource_property_allowed(cls_name: String, prop: String) -> bool:
	if cls_name == "OccluderPolygon2D":
		return prop == "closed" or prop == "cull_mode" or prop == "polygon"
	if prop.begins_with("metadata/"):
		return prop.length() > 9
	if prop == "resource_local_to_scene" or prop == "resource_path" \
			or prop == "resource_name" or prop == "resource_scene_unique_id" \
			or prop == "script":
		return true
	if (cls_name == "GDScript" or cls_name == "Script") and prop == "source_code":
		return true
	if cls_name == "Gradient":
		return prop == "interpolation_mode" or prop == "interpolation_color_space" \
			or prop == "offsets" or prop == "colors"
	if cls_name == "Curve":
		return prop == "min_domain" or prop == "max_domain" or prop == "min_value" \
			or prop == "max_value" or prop == "bake_resolution" or prop == "point_count" \
			or prop == "_data"
	if cls_name == "Curve2D":
		return prop == "bake_interval" or prop == "point_count" or prop == "_data"
	if cls_name == "Curve3D":
		return prop == "closed" or prop == "bake_interval" or prop == "point_count" \
			or prop == "up_vector_enabled" or prop == "_data"
	if cls_name == "CurveTexture":
		return prop == "width" or prop == "texture_mode" or prop == "curve"
	if cls_name == "CurveXYZTexture":
		return prop == "width" or prop == "curve_x" or prop == "curve_y" or prop == "curve_z"
	if cls_name == "GradientTexture1D":
		return prop == "gradient" or prop == "width" or prop == "use_hdr"
	if cls_name == "ParticleProcessMaterial":
		return prop == "render_priority" or prop in [
			"lifetime_randomness", "particle_flag_align_y",
			"particle_flag_damping_as_friction",
			"particle_flag_inherit_emitter_scale", "particle_flag_preserve_color",
			"emission_shape_offset", "emission_shape_scale", "emission_shape",
			"emission_sphere_radius", "emission_box_extents",
			"emission_ring_radius", "emission_ring_inner_radius",
			"angle", "angle_min", "angle_max", "angle_curve",
			"direction", "spread", "flatness",
			"initial_velocity", "initial_velocity_min", "initial_velocity_max",
			"angular_velocity", "angular_velocity_min", "angular_velocity_max",
			"angular_velocity_curve", "orbit_velocity",
			"orbit_velocity_min", "orbit_velocity_max", "orbit_velocity_curve",
			"gravity", "linear_accel", "linear_accel_min", "linear_accel_max",
			"linear_accel_curve", "radial_accel", "radial_accel_min",
			"radial_accel_max", "radial_accel_curve", "tangential_accel",
			"tangential_accel_min", "tangential_accel_max",
			"tangential_accel_curve", "damping", "damping_min", "damping_max",
			"damping_curve", "scale", "scale_min", "scale_max", "scale_curve",
			"color", "color_ramp", "color_initial_ramp", "alpha_curve",
			"emission_curve", "hue_variation", "hue_variation_min",
			"hue_variation_max", "hue_variation_curve",
		]
	if cls_name == "Material":
		return prop == "render_priority"
	if cls_name == "StandardMaterial3D" or cls_name == "BaseMaterial3D":
		return prop in ["render_priority", "albedo_color", "albedo_texture", "transparency", "cull_mode", "shading_mode", "no_depth_test", "metallic", "roughness", "metallic_texture", "roughness_texture", "emission_enabled", "emission", "emission_energy_multiplier", "emission_texture"]
	if cls_name == "Environment":
		return prop in ["background_mode", "background_color", "background_energy_multiplier", "sky", "ambient_light_source", "ambient_light_color", "ambient_light_sky_contribution", "ambient_light_energy", "tonemap_mode", "tonemap_exposure", "tonemap_white", "fog_enabled", "fog_mode", "fog_light_color", "fog_light_energy", "fog_density", "fog_depth_curve", "fog_depth_begin", "fog_depth_end"]
	if cls_name == "Sky":
		return prop == "sky_material"
	if cls_name == "ProceduralSkyMaterial":
		return prop in ["render_priority", "sky_top_color", "sky_horizon_color", "sky_curve", "sky_energy_multiplier", "ground_bottom_color", "ground_horizon_color", "ground_curve", "ground_energy_multiplier", "energy_multiplier"]
	if cls_name == "BoxMesh":
		return prop in ["material", "custom_aabb", "flip_faces", "size", "subdivide_width", "subdivide_height", "subdivide_depth"]
	if cls_name == "SphereMesh":
		return prop in ["material", "custom_aabb", "flip_faces", "radius", "height", "radial_segments", "rings", "is_hemisphere"]
	if cls_name == "PlaneMesh" or cls_name == "QuadMesh":
		return prop in ["material", "custom_aabb", "flip_faces", "size", "subdivide_width", "subdivide_depth", "center_offset", "orientation"]
	if cls_name == "CapsuleMesh":
		return prop in ["material", "custom_aabb", "flip_faces", "radius", "height", "radial_segments", "rings"]
	if cls_name == "CylinderMesh":
		return prop in ["material", "custom_aabb", "flip_faces", "top_radius", "bottom_radius", "height", "radial_segments", "rings", "cap_top", "cap_bottom"]
	if cls_name == "ArrayMesh":
		return false
	if cls_name == "Shader":
		return prop == "code"
	if cls_name == "ShaderMaterial":
		return prop == "shader" or prop == "render_priority" or prop.begins_with("shader_parameter/")
	if cls_name == "AudioStreamWAV" or cls_name == "AudioStreamFLAC":
		return prop == "data" or prop == "format" or prop == "loop_begin" \
			or prop == "loop_end" or prop == "loop_mode" \
			or prop == "mix_rate" or prop == "stereo"
	if cls_name == "ViewportTexture":
		return prop == "viewport_path"
	if cls_name == "Image":
		return prop == "data"
	if cls_name == "Texture2D" or cls_name == "ImageTexture" or cls_name == "CompressedTexture2D":
		return prop == "image"
	if cls_name == "NavigationPolygon":
		return prop == "vertices" or prop == "polygons" or prop == "agent_radius" \
			or prop == "cell_size" or prop == "cell_height"
	if cls_name == "TileSet":
		return prop == "tile_shape" or prop == "tile_layout" or prop == "tile_offset_axis" \
			or prop == "tile_size" or prop == "uv_clipping" or prop.begins_with("sources/") \
			or prop.begins_with("physics_layer_") or prop.begins_with("navigation_layer_")
	if cls_name == "TileSetAtlasSource":
		return prop == "texture" or prop == "margins" or prop == "separation" \
			or prop == "texture_region_size" or prop == "use_texture_padding" \
			or prop.contains(":")
	if cls_name == "TileData":
		return prop in ["flip_h", "flip_v", "transpose", "texture_origin", "material", \
			"modulate", "z_index", "y_sort_origin", "probability"] \
			or prop.begins_with("physics_layer_") or prop.begins_with("navigation_layer_")
	if cls_name == "NavigationMesh":
		return prop == "vertices" or prop == "polygons" \
			or prop == "cell_size" or prop == "agent_max_slope"
	if cls_name == "NavigationMeshSourceGeometryData3D":
		return prop == "vertices" or prop == "indices"
	if cls_name == "NavigationPathQueryParameters3D":
		return prop in ["map", "start_position", "target_position", "navigation_layers", \
			"pathfinding_algorithm", "path_postprocessing", "metadata_flags", \
			"simplify_path", "simplify_epsilon", "included_regions", \
			"excluded_regions", "path_return_max_length", "path_return_max_radius", \
			"path_search_max_polygons", "path_search_max_distance"]
	if cls_name == "NavigationPathQueryResult3D":
		return prop in ["path", "path_types", "path_rids", "path_owner_ids", "path_length"]
	if cls_name == "NavigationPathQueryParameters2D":
		return prop in ["map", "start_position", "target_position", "navigation_layers", \
			"pathfinding_algorithm", "path_postprocessing", "metadata_flags", \
			"simplify_path", "simplify_epsilon", "included_regions", \
			"excluded_regions", "path_return_max_length", "path_return_max_radius", \
			"path_search_max_polygons", "path_search_max_distance"]
	if cls_name == "NavigationPathQueryResult2D":
		return prop in ["path", "path_types", "path_rids", "path_owner_ids", "path_length"]
	if cls_name == "CircleShape2D":
		return prop == "radius"
	if cls_name == "RectangleShape2D":
		return prop == "size"
	if cls_name == "CapsuleShape2D":
		return prop == "radius" or prop == "height"
	if cls_name == "SegmentShape2D":
		return prop == "a" or prop == "b"
	if cls_name == "WorldBoundaryShape2D":
		return prop == "normal" or prop == "distance"
	if cls_name == "BoxShape3D":
		return prop == "size"
	if cls_name == "SphereShape3D":
		return prop == "radius"
	if cls_name == "CapsuleShape3D" or cls_name == "CylinderShape3D":
		return prop == "radius" or prop == "height"
	if cls_name == "WorldBoundaryShape3D":
		return prop == "plane"
	if cls_name == "AudioBusLayout":
		if not prop.begins_with("bus/"):
			return false
		var parts := prop.split("/")
		if parts.size() != 3 or parts[0] != "bus":
			return false
		if not parts[1].is_valid_int() or int(parts[1]) < 0:
			return false
		return parts[2] == "name" or parts[2] == "solo" or parts[2] == "mute" \
			or parts[2] == "bypass_fx" or parts[2] == "volume_db" or parts[2] == "send"
	if cls_name == "Theme":
		if prop in ["default_font", "default_font_size", "default_base_scale"]:
			return true
		var parts := prop.split("/")
		if parts.size() == 2 and parts[0] != "" and parts[1] == "base_type":
			return true
		if parts.size() == 3 and parts[0] != "" and parts[2] != "" \
				and parts[1] in ["colors", "constants", "fonts", "font_sizes", "styles"]:
			return true
		return false
	if cls_name == "StyleBox":
		return prop in ["content_margin_left", "content_margin_top", "content_margin_right", "content_margin_bottom"]
	if cls_name == "StyleBoxFlat":
		if _resource_property_allowed("StyleBox", prop):
			return true
		return prop in ["bg_color", "draw_center", "border_width_left", "border_width_top",
			"border_width_right", "border_width_bottom", "border_color"]
	if _animation_tree_resource_class(cls_name):
		if cls_name == "AnimationNodeBlendTree":
			return prop == "graph_offset" or prop == "node_connections" \
				or (prop.begins_with("nodes/") and (prop.ends_with("/node") or prop.ends_with("/position")))
		if cls_name == "AnimationNodeStateMachine":
			return prop in ["state_machine_type", "allow_transition_to_self", "reset_ends", "transitions"] \
				or (prop.begins_with("states/") and (prop.ends_with("/node") or prop.ends_with("/position")))
		if cls_name == "AnimationNodeSync":
			return prop == "sync"
		if cls_name == "AnimationNodeAnimation":
			return prop in ["animation", "play_mode", "advance_on_start", "use_custom_timeline",
				"timeline_length", "stretch_time_scale", "start_offset", "loop_mode"]
		if cls_name == "AnimationNodeOneShot":
			return prop in ["mix_mode", "fadein_time", "fadein_curve", "fadeout_time",
				"fadeout_curve", "break_loop_at_end", "abort_on_reset", "autorestart",
				"autorestart_delay", "autorestart_random_delay"]
		if cls_name == "AnimationNodeTimeSeek":
			return prop == "explicit_elapse"
		if cls_name == "AnimationNodeTransition":
			return prop in ["xfade_time", "xfade_curve", "allow_transition_to_self", "input_count"] \
				or prop.begins_with("input_")
		if cls_name == "AnimationNodeStateMachineTransition":
			return prop in ["xfade_time", "xfade_curve", "break_loop_at_end", "reset",
				"priority", "switch_mode", "advance_mode", "advance_condition", "advance_expression"]
		if cls_name == "AnimationNode":
			return prop == "filter_enabled"
		return false
	return false


func _resource_class_supported(cls_name: String) -> bool:
	return cls_name == "Resource" or cls_name == "Gradient" \
		or cls_name == "PackedScene" or cls_name == "AudioStream" \
		or cls_name == "AudioStreamWAV" or cls_name == "AudioStreamFLAC" \
		or cls_name == "AudioBusLayout" or cls_name == "ViewportTexture" \
		or cls_name == "Image" or cls_name == "Texture" or cls_name == "Texture2D" \
		or cls_name == "ImageTexture" or cls_name == "CompressedTexture2D" \
		or cls_name == "GDScript" or cls_name == "Script" \
		or cls_name == "NavigationPolygon" or cls_name == "NavigationMesh" \
		or cls_name == "NavigationMeshSourceGeometryData3D" \
		or cls_name == "NavigationPathQueryParameters2D" \
		or cls_name == "NavigationPathQueryResult2D" \
		or cls_name == "NavigationPathQueryParameters3D" \
		or cls_name == "NavigationPathQueryResult3D" \
		or cls_name == "Curve" or cls_name == "Curve2D" or cls_name == "Curve3D" \
		or cls_name == "CurveTexture" or cls_name == "CurveXYZTexture" \
		or cls_name == "GradientTexture1D" or cls_name == "ParticleProcessMaterial" \
		or cls_name == "CircleShape2D" or cls_name == "RectangleShape2D" \
		or cls_name == "CapsuleShape2D" or cls_name == "SegmentShape2D" \
		or cls_name == "WorldBoundaryShape2D" \
		or cls_name == "BoxShape3D" or cls_name == "SphereShape3D" \
		or cls_name == "CapsuleShape3D" or cls_name == "CylinderShape3D" \
		or cls_name == "WorldBoundaryShape3D" \
		or cls_name == "Material" or cls_name == "Shader" or cls_name == "ShaderMaterial" \
		or cls_name == "Theme" or cls_name == "StyleBox" or cls_name == "StyleBoxFlat" \
		or cls_name == "StyleBoxEmpty" \
		or cls_name == "Mesh" or cls_name == "PrimitiveMesh" or cls_name == "BaseMaterial3D" \
		or cls_name == "StandardMaterial3D" or cls_name == "BoxMesh" \
		or cls_name == "SphereMesh" or cls_name == "PlaneMesh" or cls_name == "QuadMesh" \
		or cls_name == "CapsuleMesh" or cls_name == "CylinderMesh" or cls_name == "ArrayMesh" \
		or cls_name == "Environment" or cls_name == "Sky" \
		or cls_name == "ProceduralSkyMaterial" \
		or cls_name == "TileSet" or cls_name == "TileSetAtlasSource" \
		or cls_name == "TileSetSource" or cls_name == "TileData" \
		or cls_name == "OccluderPolygon2D" \
		or _animation_tree_resource_class(cls_name)


func _step_set_property(target: Dictionary, prop: String, expr: Dictionary):
	if target["kind"] == "node":
		var node = _find_node(target["path"])
		if node == null:
			return _err("scenario.target_not_found", "node target '" + target["path"] + "' was not found")
		var evaluated = _eval_expr(expr)
		if evaluated == null:
			return _err("scenario.variable_missing", "scenario variable is not defined")
		var raw = evaluated["value"]
		var written = _node_property_write(node, prop, raw)
		if written.has("error"):
			return written["error"]
		_trace_lines.append(
			'{"v":1,"event":"property_written","target":'
			+ _js(target["path"])
			+ ',"property":'
			+ _js(prop)
			+ ',"value":'
			+ _js(_norm(written["value"]))
			+ "}"
		)
		return null
	var name := str(target["name"])
	if not _vars.has(name):
		return _err("scenario.variable_missing", "scenario variable '" + name + "' is not defined")
	var target_value = _vars[name]
	if typeof(target_value) != TYPE_OBJECT:
		return _err("scenario.property_unsupported", "property '" + prop + "' is not supported on a scenario variable")
	if not is_instance_valid(target_value):
		return _err("scenario.target_invalid", "scenario object is no longer valid")
	if target_value is Window:
		if not _window_property_allowed(prop):
			return _err("scenario.property_unsupported", "property '" + prop + "' is not supported on Window")
		if prop == "current_screen":
			return _err("scenario.property_unsupported", "property 'current_screen' is read-only on Window")
		var evaluated = _eval_expr(expr)
		if evaluated == null:
			return _err("scenario.variable_missing", "scenario variable is not defined")
		var raw = evaluated["value"]
		if prop == "size" or prop == "position":
			if typeof(raw) != TYPE_VECTOR2I:
				return _err("scenario.argument_invalid", "Window." + prop + " requires a Vector2i value")
			if prop == "size" and (raw.x < 0 or raw.y < 0):
				return _err("scenario.argument_invalid", "Window.size dimensions must be non-negative")
		elif prop == "mode":
			if typeof(raw) != TYPE_INT:
				return _err("scenario.argument_invalid", "Window.mode requires an int value")
		elif prop == "title":
			if typeof(raw) != TYPE_STRING:
				return _err("scenario.argument_invalid", "Window.title requires a String value")
		else:
			if typeof(raw) != TYPE_BOOL:
				return _err("scenario.argument_invalid", "Window." + prop + " requires a bool value")
		target_value.set(prop, raw)
		var written_value = target_value.get(prop)
		_trace_lines.append(
			'{"v":1,"event":"property_written","target":'
			+ _js("$" + name)
			+ ',"property":'
			+ _js(prop)
			+ ',"value":'
			+ _js(_norm(written_value))
			+ "}"
		)
		return null
	if target_value is Node:
		var evaluated = _eval_expr(expr)
		if evaluated == null:
			return _err("scenario.variable_missing", "scenario variable is not defined")
		var raw = evaluated["value"]
		var written = _node_property_write(target_value, prop, raw)
		if written.has("error"):
			return written["error"]
		_trace_lines.append(
			'{"v":1,"event":"property_written","target":'
			+ _js("$" + name)
			+ ',"property":'
			+ _js(prop)
			+ ',"value":'
			+ _js(_norm(written["value"]))
			+ "}"
		)
		return null
	if target_value is SceneTree:
		var evaluated = _eval_expr(expr)
		if evaluated == null:
			return _err("scenario.variable_missing", "scenario variable is not defined")
		var raw = evaluated["value"]
		if prop != "paused":
			return _err("scenario.property_unsupported", "property '" + prop + "' is not supported on SceneTree")
		if typeof(raw) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "property 'paused' requires a bool value")
		target_value.paused = bool(raw)
		_trace_lines.append(
			'{"v":1,"event":"property_written","target":'
			+ _js("$" + name)
			+ ',"property":'
			+ _js(prop)
			+ ',"value":'
			+ _js(_norm(target_value.paused))
			+ "}"
		)
		return null
	if str(target_value.get_class()) == "AudioServer":
		if prop != "bus_count":
			return _err("scenario.property_unsupported", "property '" + prop + "' is not supported on AudioServer")
		var evaluated_server = _eval_expr(expr)
		if evaluated_server == null:
			return _err("scenario.variable_missing", "scenario variable is not defined")
		var raw_server = evaluated_server["value"]
		if not _is_integer(raw_server):
			return _err("scenario.argument_invalid", "AudioServer.bus_count must be a number")
		target_value.set(prop, int(raw_server))
		_trace_lines.append(
			'{"v":1,"event":"property_written","target":'
			+ _js("$" + name)
			+ ',"property":'
			+ _js(prop)
			+ ',"value":'
			+ _js(_norm(target_value.get(prop)))
			+ "}"
		)
		return null
	if str(target_value.get_class()) == "Input":
		if prop != "mouse_mode":
			return _err("scenario.property_unsupported", "property '" + prop + "' is not supported on Input")
		var evaluated_input = _eval_expr(expr)
		if evaluated_input == null:
			return _err("scenario.variable_missing", "scenario variable is not defined")
		var raw_input = evaluated_input["value"]
		if not _is_integer(raw_input):
			return _err("scenario.argument_invalid", "Input.mouse_mode requires an integer value")
		if raw_input < 0 or raw_input > 4:
			return _err("scenario.argument_invalid", "Input.mouse_mode must be one of 0..4")
		target_value.set(prop, int(raw_input))
		_trace_lines.append(
			'{"v":1,"event":"property_written","target":'
			+ _js("$" + name)
			+ ',"property":'
			+ _js(prop)
			+ ',"value":'
			+ _js(_norm(target_value.get(prop)))
				+ "}"
		)
		return null
	if not (target_value is Resource) and not (target_value is NavigationPathQueryParameters2D or target_value is NavigationPathQueryResult2D or target_value is NavigationPathQueryParameters3D or target_value is NavigationPathQueryResult3D) and str(target_value.get_class()) != "TileData":
		return _err("scenario.property_unsupported", "property '" + prop + "' is not supported on a scenario variable")
	var cls_name := str(target_value.get_class())
	if not _resource_class_supported(cls_name):
		return _err("scenario.property_unsupported", "property '" + prop + "' is not supported on a scenario variable")
	if not _resource_property_allowed(cls_name, prop) and not _script_property_allowed(target_value, prop):
		return _err("scenario.property_unsupported", "property '" + prop + "' is not supported on resource '" + cls_name + "'")
	var evaluated = _eval_expr(expr)
	if evaluated == null:
		return _err("scenario.variable_missing", "scenario variable is not defined")
	var raw = evaluated["value"]
	target_value.set(prop, raw)
	var stored = target_value.get(prop)
	_trace_lines.append(
		'{"v":1,"event":"property_written","target":'
		+ _js("$" + name)
		+ ',"property":'
		+ _js(prop)
		+ ',"value":'
		+ _js(_norm(stored))
		+ "}"
	)
	return null


func _step_call(target: Dictionary, method: String, exprs: Array, into):
	if target["kind"] == "node":
		var node = _find_node(target["path"])
		if node == null:
			return _err("scenario.target_not_found", "node target '" + target["path"] + "' was not found")
		var args = _eval_exprs(exprs)
		if args == null:
			return _err("scenario.variable_missing", "scenario variable is not defined")
		var node_call = _node_call(node, method, args)
		if node_call.has("error"):
			return node_call["error"]
		var result = node_call["value"]
		if into != null:
			_vars[str(into)] = result
		_emit_method_event(target["path"], method, args, result)
		return null
	var name = target["name"]
	if not _vars.has(name):
		return _err("scenario.variable_missing", "scenario variable '" + name + "' is not defined")
	var args = _eval_exprs(exprs)
	if args == null:
		return _err("scenario.variable_missing", "scenario variable is not defined")
	var call_result
	if typeof(_vars[name]) == TYPE_OBJECT:
		call_result = _object_var_call(name, method, args)
	else:
		var target_value = _vars[name]
		call_result = _container_call(target_value, method, args)
	if call_result.has("error"):
		return call_result["error"]
	var result = call_result["value"]
	if into != null:
		_vars[str(into)] = result
	_emit_method_event("$" + name, method, args, result)
	return null


func _particle_node_method_supported(cls_name: String, method: String) -> bool:
	if cls_name != "CPUParticles2D" and cls_name != "GPUParticles2D":
		return false
	var cpu := cls_name == "CPUParticles2D"
	var gpu := cls_name == "GPUParticles2D"
	var common := [
		"is_emitting", "set_emitting", "get_amount", "set_amount",
		"get_lifetime", "set_lifetime", "get_one_shot", "set_one_shot",
		"get_pre_process_time", "set_pre_process_time",
		"get_explosiveness_ratio", "set_explosiveness_ratio",
		"get_randomness_ratio", "set_randomness_ratio",
		"get_use_local_coordinates", "set_use_local_coordinates",
		"get_fixed_fps", "set_fixed_fps", "get_fractional_delta",
		"set_fractional_delta", "get_speed_scale", "set_speed_scale",
		"get_use_fixed_seed", "set_use_fixed_seed", "get_seed", "set_seed",
		"get_draw_order", "set_draw_order", "get_texture", "set_texture",
		"restart",
	]
	if method in common:
		return true
	if cpu and method in [
		"get_lifetime_randomness", "set_lifetime_randomness",
		"get_direction", "set_direction", "get_spread", "set_spread",
		"get_param_min", "set_param_min", "get_param_max", "set_param_max",
		"get_param_curve", "set_param_curve", "get_color", "set_color",
		"get_color_ramp", "set_color_ramp", "get_color_initial_ramp",
		"set_color_initial_ramp", "get_particle_flag", "set_particle_flag",
		"get_emission_shape", "set_emission_shape",
		"get_emission_sphere_radius", "set_emission_sphere_radius",
		"get_emission_rect_extents", "set_emission_rect_extents",
		"get_emission_points", "set_emission_points",
		"get_emission_normals", "set_emission_normals",
		"get_emission_colors", "set_emission_colors",
		"get_emission_ring_inner_radius", "set_emission_ring_inner_radius",
		"get_emission_ring_radius", "set_emission_ring_radius",
		"get_gravity", "set_gravity", "get_split_scale", "set_split_scale",
		"get_scale_curve_x", "set_scale_curve_x", "get_scale_curve_y",
		"set_scale_curve_y",
	]:
		return true
	if gpu and method in [
		"get_amount_ratio", "set_amount_ratio", "get_visibility_rect",
		"set_visibility_rect", "get_interpolate", "set_interpolate",
		"get_process_material", "set_process_material",
	]:
		return true
	return false


func _particle_node_method_error(cls_name: String, method: String, args: Array):
	var no_args := [
		"is_emitting", "get_amount", "get_lifetime", "get_one_shot",
		"get_pre_process_time", "get_explosiveness_ratio", "get_randomness_ratio",
		"get_lifetime_randomness", "get_use_local_coordinates", "get_fixed_fps",
		"get_fractional_delta", "get_speed_scale", "get_use_fixed_seed",
		"get_seed", "get_draw_order", "get_texture", "get_direction",
		"get_spread", "get_color", "get_color_ramp", "get_color_initial_ramp",
		"get_emission_shape", "get_emission_sphere_radius",
		"get_emission_rect_extents", "get_emission_points",
		"get_emission_normals", "get_emission_colors",
		"get_emission_ring_inner_radius", "get_emission_ring_radius",
		"get_gravity", "get_split_scale", "get_scale_curve_x",
		"get_scale_curve_y", "get_amount_ratio", "get_visibility_rect",
		"get_interpolate", "get_process_material",
	]
	if method in no_args:
		if args.size() != 0:
			return _err("scenario.argument_invalid", "method '" + method + "' takes no arguments")
		return null
	if method == "restart":
		if args.size() != 1 or typeof(args[0]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "restart requires one bool argument")
		return null
	if method in ["set_emitting", "set_one_shot", "set_use_fixed_seed",
			"set_fractional_delta", "set_use_local_coordinates", "set_interpolate",
			"set_split_scale"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one bool argument")
		return null
	if method in ["set_amount", "set_fixed_fps", "set_seed", "set_draw_order",
			"set_emission_shape"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one integer argument")
		return null
	if method in ["set_lifetime", "set_pre_process_time",
			"set_explosiveness_ratio", "set_randomness_ratio",
			"set_lifetime_randomness", "set_speed_scale", "set_spread",
			"set_emission_sphere_radius", "set_emission_ring_inner_radius",
			"set_emission_ring_radius", "set_amount_ratio"]:
		if args.size() != 1 or (typeof(args[0]) != TYPE_INT and typeof(args[0]) != TYPE_FLOAT):
			return _err("scenario.argument_invalid", "method '" + method + "' requires one number argument")
		return null
	if method in ["set_direction", "set_gravity", "set_emission_rect_extents"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_VECTOR2:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one Vector2 argument")
		return null
	if method == "set_color":
		if args.size() != 1 or typeof(args[0]) != TYPE_COLOR:
			return _err("scenario.argument_invalid", "set_color requires one Color argument")
		return null
	if method == "set_visibility_rect":
		if args.size() != 1 or typeof(args[0]) != TYPE_RECT2:
			return _err("scenario.argument_invalid", "set_visibility_rect requires one Rect2 argument")
		return null
	if method in ["set_texture", "set_process_material", "set_color_ramp",
			"set_color_initial_ramp", "set_scale_curve_x", "set_scale_curve_y"]:
		if args.size() != 1:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one argument")
		if method == "set_texture" and args[0] != null and not (args[0] is Texture2D):
			return _err("scenario.argument_invalid", "set_texture requires a Texture2D or null")
		if method == "set_process_material" and args[0] != null and not (args[0] is Material):
			return _err("scenario.argument_invalid", "set_process_material requires a Material or null")
		if method in ["set_color_ramp", "set_color_initial_ramp"] and args[0] != null and not (args[0] is Gradient):
			return _err("scenario.argument_invalid", method + " requires a Gradient or null")
		if method in ["set_scale_curve_x", "set_scale_curve_y"] and args[0] != null and not (args[0] is Curve):
			return _err("scenario.argument_invalid", method + " requires a Curve or null")
		return null
	if method in ["set_emission_points", "set_emission_normals"]:
		if args.size() != 1 or (args[0] != null and typeof(args[0]) != TYPE_PACKED_VECTOR2_ARRAY):
			return _err("scenario.argument_invalid", method + " requires a PackedVector2Array or null")
		return null
	if method == "set_emission_colors":
		if args.size() != 1 or (args[0] != null and typeof(args[0]) != TYPE_PACKED_COLOR_ARRAY):
			return _err("scenario.argument_invalid", "set_emission_colors requires a PackedColorArray or null")
		return null
	if method in ["get_param_min", "get_param_max", "get_param_curve",
			"get_particle_flag"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one integer argument")
		return null
	if method in ["set_param_min", "set_param_max"]:
		if args.size() != 2 or typeof(args[0]) != TYPE_INT or (typeof(args[1]) != TYPE_INT and typeof(args[1]) != TYPE_FLOAT):
			return _err("scenario.argument_invalid", "method '" + method + "' requires an integer parameter and a number")
		return null
	if method == "set_param_curve":
		if args.size() != 2 or typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", "set_param_curve requires an integer parameter and a Curve")
		if args[1] != null and not (args[1] is Curve):
			return _err("scenario.argument_invalid", "set_param_curve argument 1 must be a Curve or null")
		return null
	if method == "set_particle_flag":
		if args.size() != 2 or typeof(args[0]) != TYPE_INT or typeof(args[1]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "set_particle_flag requires an integer flag and a bool")
		return null
	return _err("scenario.method_unsupported", "method '" + method + "' is not supported on " + cls_name)


func _particle_node_call_args(cls_name: String, method: String, args: Array) -> Array:
	var call_args := args.duplicate()
	if method == "restart" and call_args.size() == 1:
		call_args[0] = bool(args[0])
	elif method in ["set_emitting", "set_one_shot", "set_use_fixed_seed",
			"set_fractional_delta", "set_use_local_coordinates", "set_interpolate",
			"set_split_scale"] and call_args.size() == 1:
		call_args[0] = bool(args[0])
	elif method in ["set_amount", "set_fixed_fps", "set_seed", "set_draw_order",
			"set_emission_shape", "get_param_min", "get_param_max",
			"get_param_curve", "get_particle_flag"] and call_args.size() == 1:
		call_args[0] = int(args[0])
	elif method in ["set_lifetime", "set_pre_process_time",
			"set_explosiveness_ratio", "set_randomness_ratio",
			"set_lifetime_randomness", "set_speed_scale", "set_spread",
			"set_emission_sphere_radius", "set_emission_ring_inner_radius",
			"set_emission_ring_radius", "set_amount_ratio"] and call_args.size() == 1:
		call_args[0] = float(args[0])
	elif method in ["set_param_min", "set_param_max"] and call_args.size() == 2:
		call_args[0] = int(args[0])
		call_args[1] = float(args[1])
	elif method == "set_param_curve" and call_args.size() == 2:
		call_args[0] = int(args[0])
	elif method == "set_particle_flag" and call_args.size() == 2:
		call_args[0] = int(args[0])
		call_args[1] = bool(args[1])
	return call_args


func _animation_tree_resource_class(cls_name: String) -> bool:
	return cls_name == "AnimationNode" or cls_name == "AnimationRootNode" or cls_name == "AnimationNodeSync" \
		or cls_name.begins_with("AnimationNode")


func _animation_tree_resource_call_args(target, method: String, args: Array) -> Array:
	var a := args.duplicate()
	var cls := str(target.get_class())
	if cls == "AnimationNodeBlendTree":
		if method in ["get_node", "remove_node", "has_node", "get_node_position"] and a.size() == 1:
			a[0] = StringName(str(a[0]))
		elif method == "add_node" and a.size() >= 2:
			a[0] = StringName(str(a[0]))
			if a.size() == 2:
				a.append(Vector2(0, 0))
		elif method == "rename_node" and a.size() == 2:
			a[0] = StringName(str(a[0]))
			a[1] = StringName(str(a[1]))
		elif method == "connect_node" and a.size() == 3:
			a[0] = StringName(str(a[0]))
			a[1] = int(a[1])
			a[2] = StringName(str(a[2]))
		elif method == "disconnect_node" and a.size() == 2:
			a[0] = StringName(str(a[0]))
			a[1] = int(a[1])
		elif method == "set_node_position" and a.size() == 2:
			a[0] = StringName(str(a[0]))
		elif method == "set_graph_offset" and a.size() == 1:
			a[0] = Vector2(a[0][0], a[0][1]) if typeof(a[0]) == TYPE_ARRAY else a[0]
	elif cls == "AnimationNodeAnimation":
		if method == "set_animation" and a.size() == 1:
			a[0] = StringName(str(a[0]))
		elif method in ["set_play_mode", "set_loop_mode"] and a.size() == 1:
			a[0] = int(a[0])
		elif method in ["set_advance_on_start", "set_use_custom_timeline", "set_stretch_time_scale"] and a.size() == 1:
			a[0] = bool(a[0])
		elif method in ["set_timeline_length", "set_start_offset"] and a.size() == 1:
			a[0] = float(a[0])
	elif cls == "AnimationNodeStateMachine":
		if method in ["get_node", "remove_node", "has_node", "get_node_name", "get_node_position", "remove_transition"] and a.size() == 1:
			if method != "get_node_name":
				a[0] = StringName(str(a[0]))
		elif method == "add_node" and a.size() >= 2:
			a[0] = StringName(str(a[0]))
			if a.size() == 2:
				a.append(Vector2(0, 0))
		elif method == "replace_node" and a.size() == 2:
			a[0] = StringName(str(a[0]))
		elif method == "rename_node" and a.size() == 2:
			a[0] = StringName(str(a[0]))
			a[1] = StringName(str(a[1]))
		elif method == "set_node_position" and a.size() == 2:
			a[0] = StringName(str(a[0]))
		elif method in ["has_transition", "remove_transition"] and a.size() == 2:
			a[0] = StringName(str(a[0]))
			a[1] = StringName(str(a[1]))
		elif method == "add_transition" and a.size() == 3:
			a[0] = StringName(str(a[0]))
			a[1] = StringName(str(a[1]))
		elif method in ["get_transition", "get_transition_from", "get_transition_to", "remove_transition_by_index"] and a.size() == 1:
			a[0] = int(a[0])
		elif method == "set_graph_offset" and a.size() == 1:
			a[0] = Vector2(a[0][0], a[0][1]) if typeof(a[0]) == TYPE_ARRAY else a[0]
		elif method in ["set_state_machine_type"] and a.size() == 1:
			a[0] = int(a[0])
		elif method in ["set_allow_transition_to_self", "set_reset_ends"] and a.size() == 1:
			a[0] = bool(a[0])
	elif cls == "AnimationNodeStateMachineTransition":
		if method in ["set_switch_mode", "set_advance_mode", "set_priority"] and a.size() == 1:
			a[0] = int(a[0])
		elif method in ["set_advance_condition", "set_advance_expression"] and a.size() == 1:
			a[0] = str(a[0])
		elif method == "set_xfade_time" and a.size() == 1:
			a[0] = float(a[0])
		elif method in ["set_break_loop_at_end", "set_reset"] and a.size() == 1:
			a[0] = bool(a[0])
	elif cls == "AnimationNodeStateMachinePlayback":
		if method in ["travel", "start"] and a.size() >= 1:
			a[0] = StringName(str(a[0]))
			if a.size() == 2:
				a[1] = bool(a[1])
	elif cls == "AnimationNodeSync":
		if method == "set_use_sync" and a.size() == 1:
			a[0] = bool(a[0])
	elif cls == "AnimationNodeTimeSeek":
		if method == "set_explicit_elapse" and a.size() == 1:
			a[0] = bool(a[0])
	elif cls == "AnimationNodeOneShot":
		if method in ["set_fadein_time", "set_fadeout_time", "set_autorestart_delay", "set_autorestart_random_delay"] and a.size() == 1:
			a[0] = float(a[0])
		elif method in ["set_break_loop_at_end", "set_abort_on_reset", "set_autorestart"] and a.size() == 1:
			a[0] = bool(a[0])
		elif method == "set_mix_mode" and a.size() == 1:
			a[0] = int(a[0])
	elif cls == "AnimationNodeTransition":
		if method == "set_input_count" and a.size() == 1:
			a[0] = int(a[0])
		elif method in ["set_input_as_auto_advance", "set_input_break_loop_at_end", "set_input_reset"] and a.size() == 2:
			a[0] = int(a[0])
			a[1] = bool(a[1])
		elif method == "set_xfade_time" and a.size() == 1:
			a[0] = float(a[0])
		elif method == "set_allow_transition_to_self" and a.size() == 1:
			a[0] = bool(a[0])
	return a


func _animation_property_kind(cls_name: String, prop: String) -> String:
	if cls_name == "AnimationTree":
		if prop == "tree_root":
			return "object"
		if prop in ["advance_expression_base_node", "anim_player"]:
			return "node_path"
	if cls_name == "AnimationPlayer":
		if prop in ["current_animation", "assigned_animation", "autoplay"]:
			return "string_name"
		if prop in [
			"current_animation_length", "current_animation_position",
			"playback_auto_capture_duration", "playback_default_blend_time",
			"speed_scale",
		]:
			return "float"
		if prop in ["playback_auto_capture", "movie_quit_on_finish", "clear_cache_on_stop"]:
			return "bool"
		if prop in ["playback_auto_capture_transition_type", "playback_auto_capture_ease_type"]:
			return "int"
	if prop in ["root_node", "root_motion_track"]:
		return "node_path"
	if prop in ["root_motion_local", "active", "deterministic", "reset_on_save"]:
		return "bool"
	if prop in [
		"audio_max_polyphony", "callback_mode_process", "callback_mode_method",
		"callback_mode_discrete",
	]:
		return "int"
	return ""


func _animation_method_supported(method: String) -> bool:
	return method in [
		"play", "play_backwards", "pause", "stop", "is_playing",
		"is_animation_active", "advance", "seek", "queue", "get_queue",
		"clear_queue", "set_current_animation", "get_current_animation",
		"set_assigned_animation", "get_assigned_animation",
		"get_current_animation_position", "get_current_animation_length",
		"set_speed_scale", "get_speed_scale", "get_playing_speed",
		"set_autoplay", "get_autoplay", "set_callback_mode_process",
		"get_callback_mode_process", "set_callback_mode_method",
		"get_callback_mode_method", "set_callback_mode_discrete",
		"get_callback_mode_discrete", "set_root_node", "get_root_node",
		"set_root", "get_root", "set_active", "is_active",
		"set_deterministic", "is_deterministic",
		"set_root_motion_track", "get_root_motion_track",
		"set_root_motion_local", "is_root_motion_local",
		"set_audio_max_polyphony", "get_audio_max_polyphony",
		"set_default_blend_time", "get_default_blend_time",
		"set_blend_time", "get_blend_time", "animation_set_next",
		"animation_get_next", "clear_caches", "has_animation",
		"get_animation", "get_animation_list", "has_animation_library",
		"get_animation_library", "get_animation_library_list",
		"add_animation_library", "remove_animation_library",
		"rename_animation_library", "find_animation", "find_animation_library",
	]


func _animation_node_call(node, method: String, args: Array):
	var call_args := args.duplicate()
	if method == "play" or method == "play_backwards":
		if call_args.size() >= 1:
			call_args[0] = StringName(str(call_args[0]))
		if call_args.size() >= 2:
			call_args[1] = float(call_args[1])
		if call_args.size() >= 3:
			call_args[2] = float(call_args[2])
		if call_args.size() >= 4:
			call_args[3] = bool(call_args[3])
	elif method == "seek":
		call_args[0] = float(call_args[0])
		if call_args.size() >= 2:
			call_args[1] = bool(call_args[1])
		if call_args.size() >= 3:
			call_args[2] = bool(call_args[2])
	elif method == "advance":
		if call_args.size() == 1:
			call_args[0] = float(call_args[0])
	elif method in [
		"queue", "set_current_animation", "set_assigned_animation",
		"set_autoplay", "animation_get_next", "get_animation", "has_animation",
		"get_animation_library", "has_animation_library",
	]:
		if call_args.size() >= 1:
			call_args[0] = StringName(str(call_args[0]))
	elif method == "animation_set_next":
		call_args[0] = StringName(str(call_args[0]))
		call_args[1] = StringName(str(call_args[1]))
	elif method in [
		"set_callback_mode_method", "set_callback_mode_process",
		"set_callback_mode_discrete", "set_audio_max_polyphony",
	]:
		if call_args.size() == 1:
			call_args[0] = int(call_args[0])
	elif method in ["set_speed_scale", "set_default_blend_time"]:
		if call_args.size() == 1:
			call_args[0] = float(call_args[0])
	elif method == "set_blend_time":
		call_args[0] = StringName(str(call_args[0]))
		call_args[1] = StringName(str(call_args[1]))
		call_args[2] = float(call_args[2])
	elif method in ["get_blend_time"]:
		call_args[0] = StringName(str(call_args[0]))
		call_args[1] = StringName(str(call_args[1]))
	elif method in ["set_active", "set_deterministic", "set_root_motion_local"]:
		if call_args.size() == 1:
			call_args[0] = bool(call_args[0])
	elif method in ["set_root_node", "set_root", "set_root_motion_track"]:
		if call_args.size() == 1:
			call_args[0] = NodePath(str(call_args[0]))
	elif method in ["set_advance_expression_base_node", "set_animation_player"]:
		if call_args.size() == 1:
			call_args[0] = NodePath(str(call_args[0]))
	elif method == "stop":
		if call_args.size() == 1:
			call_args[0] = bool(call_args[0])
	return {"value": node.callv(method, call_args)}


func _node_class_method_error(cls_name: String, method: String, args: Array):
	if _is_control_cls(cls_name) or cls_name == "AnimationPlayer" or cls_name == "AnimationMixer":
		return null
	if _is_node3d_cls(cls_name):
		return _node3d_method_error(cls_name, method, args)
	if cls_name == "WorldEnvironment":
		if method == "get_environment":
			if args.size() != 0:
				return _err("scenario.argument_invalid", "get_environment takes no arguments")
			return null
		if args.size() != 1 or (args[0] != null and not (args[0] is Environment)):
			return _err("scenario.argument_invalid", "set_environment requires an Environment or null")
		return null
	if _particle_node_method_supported(cls_name, method):
		return _particle_node_method_error(cls_name, method, args)
	if cls_name == "AnimationPlayer" or cls_name == "AnimationMixer" or cls_name == "AnimationTree":
		return null
	var no_args := [
		"show", "hide", "is_visible", "is_visible_in_tree",
		"get_modulate", "get_self_modulate", "is_draw_behind_parent_enabled",
		"is_set_as_top_level", "get_clip_children_mode", "get_oversampling_with_scale",
		"get_light_mask", "get_visibility_layer", "get_z_index", "is_z_relative",
		"is_y_sort_enabled", "get_texture_filter", "get_texture_repeat",
		"get_use_parent_material", "get_material", "get_position", "get_rotation",
		"get_rotation_degrees", "get_scale", "get_skew", "get_global_position",
		"get_global_rotation", "get_global_rotation_degrees", "get_global_scale",
		"get_global_skew", "stop", "get_wait_time", "is_one_shot", "has_autostart",
		"is_paused", "is_ignoring_time_scale", "is_stopped", "get_time_left",
		"get_timer_process_callback", "get_frame", "get_frame_coords",
		"get_hframes", "get_offset", "get_rect", "get_region_rect",
		"get_texture", "get_vframes", "is_centered", "is_flipped_h",
		"is_flipped_v", "is_region_enabled", "is_region_filter_clip_enabled",
		"is_enabled", "is_current", "make_current", "is_ignoring_rotation",
		"get_zoom", "get_anchor_mode", "is_following_viewport",
		"get_layer", "get_transform", "get_final_transform",
		"get_follow_viewport_scale", "get_size", "get_update_mode",
		"get_texture", "has_transparent_background",
		"gui_release_focus", "gui_get_focus_owner", "gui_get_hovered_control",
	]
	var one_bool := [
		"set_visible", "set_draw_behind_parent", "set_as_top_level",
		"set_z_as_relative", "set_y_sort_enabled", "set_use_parent_material",
		"set_paused", "set_one_shot", "set_autostart", "set_ignore_time_scale",
		"set_centered", "set_flip_h", "set_flip_v", "set_region_enabled",
		"set_region_filter_clip_enabled", "set_enabled", "set_ignore_rotation",
		"set_follow_viewport", "set_transparent_background",
	]
	var one_int := [
		"set_z_index", "set_light_mask", "set_visibility_layer",
		"set_clip_children_mode", "set_oversampling_with_scale",
		"set_texture_filter", "set_texture_repeat", "set_timer_process_callback",
		"set_frame", "set_hframes", "set_vframes", "set_anchor_mode", "set_layer",
	]
	var one_float := [
		"set_rotation", "set_rotation_degrees", "set_skew",
		"set_global_rotation", "set_global_rotation_degrees", "set_global_skew",
		"rotate", "set_wait_time", "set_follow_viewport_scale",
	]
	var one_color := ["set_modulate", "set_self_modulate"]
	var one_vector2 := [
		"set_position", "set_scale", "set_global_position", "set_global_scale",
		"translate", "global_translate", "apply_scale", "to_local", "to_global",
		"set_offset", "is_pixel_opaque", "set_zoom",
	]
	if method in no_args:
		if args.size() != 0:
			return _err("scenario.argument_invalid", "method '" + method + "' takes no arguments")
		return null
	if method in one_bool:
		if args.size() != 1:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one argument")
		if typeof(args[0]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "method '" + method + "' argument 0 must be a bool")
		return null
	if method in one_int:
		if args.size() != 1:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one argument")
		if typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", "method '" + method + "' argument 0 must be an integer")
		return null
	if method in one_float:
		if args.size() != 1:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one argument")
		if typeof(args[0]) != TYPE_INT and typeof(args[0]) != TYPE_FLOAT:
			return _err("scenario.argument_invalid", "method '" + method + "' argument 0 must be a number")
		return null
	if method in one_color:
		if args.size() != 1:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one argument")
		if typeof(args[0]) != TYPE_COLOR:
			return _err("scenario.argument_invalid", "method '" + method + "' argument 0 must be a Color")
		return null
	if method in one_vector2:
		if args.size() != 1:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one argument")
		if typeof(args[0]) != TYPE_VECTOR2:
			return _err("scenario.argument_invalid", "method '" + method + "' argument 0 must be a Vector2")
		return null
	if method == "get_visibility_layer_bit":
		if args.size() != 1:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one argument")
		if typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", "method '" + method + "' argument 0 must be an integer")
		return null
	if method == "set_visibility_layer_bit":
		if args.size() != 2:
			return _err("scenario.argument_invalid", "method '" + method + "' requires two arguments")
		if typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", "method '" + method + "' argument 0 must be an integer")
		if typeof(args[1]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "method '" + method + "' argument 1 must be a bool")
		return null
	if method == "set_material":
		if args.size() != 1:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one argument")
		if args[0] != null and not (args[0] is Material):
			return _err("scenario.argument_invalid", "method '" + method + "' argument 0 must be a Material or null")
		return null
	if method == "set_region_rect":
		if args.size() != 1:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one argument")
		if typeof(args[0]) != TYPE_RECT2:
			return _err("scenario.argument_invalid", "method '" + method + "' argument 0 must be a Rect2")
		return null
	if method == "set_frame_coords":
		if args.size() != 1:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one argument")
		if typeof(args[0]) != TYPE_VECTOR2I:
			return _err("scenario.argument_invalid", "method '" + method + "' argument 0 must be a Vector2i")
		return null
	if method == "set_transform":
		if args.size() != 1:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one argument")
		if typeof(args[0]) != TYPE_TRANSFORM2D:
			return _err("scenario.argument_invalid", "method '" + method + "' argument 0 must be a Transform2D")
		return null
	if method == "set_texture":
		if args.size() != 1:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one argument")
		if args[0] != null and not (args[0] is Texture2D):
			return _err("scenario.argument_invalid", "method '" + method + "' argument 0 must be a Texture2D or null")
		return null
	if method == "start":
		if args.size() > 1:
			return _err("scenario.argument_invalid", "Timer.start accepts at most one argument")
		if args.size() == 1 and typeof(args[0]) != TYPE_INT and typeof(args[0]) != TYPE_FLOAT:
			return _err("scenario.argument_invalid", "Timer.start argument 0 must be a number")
		return null
	if method == "move_local_x" or method == "move_local_y":
		if args.size() < 1 or args.size() > 2:
			return _err("scenario.argument_invalid", "Node2D." + method + " requires one or two arguments")
		if typeof(args[0]) != TYPE_INT and typeof(args[0]) != TYPE_FLOAT:
			return _err("scenario.argument_invalid", "Node2D." + method + " argument 0 must be a number")
		if args.size() == 2 and typeof(args[1]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "Node2D." + method + " argument 1 must be a bool")
		return null
	if method == "play":
		if args.size() > 1:
			return _err("scenario.argument_invalid", "AudioStreamPlayer.play accepts at most one argument")
		if args.size() == 1 and typeof(args[0]) != TYPE_INT and typeof(args[0]) != TYPE_FLOAT:
			return _err("scenario.argument_invalid", "AudioStreamPlayer.play argument 0 must be a number")
		return null
	if method == "seek" or method == "set_volume_db" or method == "set_volume_linear" or method == "set_pitch_scale":
		if args.size() != 1:
			return _err("scenario.argument_invalid", "AudioStreamPlayer." + method + " requires one argument")
		if typeof(args[0]) != TYPE_INT and typeof(args[0]) != TYPE_FLOAT:
			return _err("scenario.argument_invalid", "AudioStreamPlayer." + method + " argument 0 must be a number")
		if method == "set_pitch_scale" and float(args[0]) <= 0.0:
			return _err("scenario.argument_invalid", "property 'pitch_scale' must be positive")
		return null
	if method == "set_playing" or method == "set_stream_paused" or method == "set_autoplay":
		if args.size() != 1 or typeof(args[0]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "AudioStreamPlayer." + method + " requires one bool argument")
		return null
	if method == "set_max_polyphony" or method == "set_mix_target" or method == "set_playback_type":
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", "AudioStreamPlayer." + method + " requires one int argument")
		return null
	if method == "set_stream":
		if args.size() != 1:
			return _err("scenario.argument_invalid", "AudioStreamPlayer.set_stream requires one argument")
		if args[0] != null and not (args[0] is AudioStream):
			return _err("scenario.argument_invalid", "AudioStreamPlayer.set_stream argument 0 must be an AudioStream or null")
		return null
	if method == "set_bus":
		if args.size() != 1:
			return _err("scenario.argument_invalid", "AudioStreamPlayer.set_bus requires one argument")
		if typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME:
			return _err("scenario.argument_invalid", "AudioStreamPlayer.set_bus argument 0 must be a string")
		return null
	if method in ["stop", "is_playing", "get_playback_position", "has_stream_playback",
			"get_stream", "get_stream_paused", "get_bus", "get_volume_db",
			"get_volume_linear", "get_pitch_scale", "is_autoplay_enabled",
			"get_max_polyphony", "get_mix_target", "get_playback_type"]:
		if args.size() != 0:
			return _err("scenario.argument_invalid", "AudioStreamPlayer." + method + " takes no arguments")
		return null
	if method == "set_size":
		if args.size() != 1 or typeof(args[0]) != TYPE_VECTOR2I:
			return _err("scenario.argument_invalid", "SubViewport.set_size requires a Vector2i argument")
		var size_arg = args[0]
		if size_arg.x < 1 or size_arg.y < 1 or size_arg.x > 16384 or size_arg.y > 16384 or size_arg.x * size_arg.y > 32000000:
			return _err("scenario.argument_invalid", "SubViewport.set_size requires a positive size within 16384")
		return null
	if method == "set_update_mode":
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", "SubViewport.set_update_mode requires an integer argument")
		if int(args[0]) < 0 or int(args[0]) > 4:
			return _err("scenario.argument_invalid", "SubViewport.set_update_mode must be between 0 and 4")
		return null
	if method in [
		"get_collision_layer", "get_collision_mask", "get_gravity", "get_world_2d",
		"get_constant_linear_velocity", "get_constant_angular_velocity",
		"get_mass", "get_gravity_scale", "get_linear_velocity", "get_linear_damp",
		"get_linear_damp_mode", "get_angular_velocity", "get_angular_damp",
		"get_angular_damp_mode", "is_lock_rotation_enabled", "is_freeze_enabled",
		"get_freeze_mode", "is_contact_monitor_enabled", "get_max_contacts_reported",
		"get_constant_force", "get_constant_torque", "get_contact_count",
		"get_colliding_bodies", "move_and_slide", "apply_floor_snap",
		"is_on_floor", "is_on_floor_only", "is_on_wall", "is_on_wall_only",
		"is_on_ceiling", "is_on_ceiling_only", "get_floor_normal",
		"get_wall_normal", "get_last_motion", "get_position_delta",
		"get_real_velocity", "get_platform_velocity", "get_slide_collision_count",
		"get_last_slide_collision", "get_velocity", "get_safe_margin",
		"get_max_slides", "get_floor_max_angle", "get_floor_snap_length",
		"get_wall_min_slide_angle", "get_up_direction", "get_motion_mode",
		"get_platform_on_leave", "get_platform_floor_layers",
		"get_platform_wall_layers", "is_floor_stop_on_slope_enabled",
		"is_floor_constant_speed_enabled", "is_floor_block_on_wall_enabled",
		"is_slide_on_ceiling_enabled", "is_monitoring", "is_monitorable",
		"get_priority", "is_gravity_a_point", "get_gravity_point_unit_distance",
		"get_gravity_point_center", "get_gravity_direction",
		"get_gravity_space_override_mode", "get_overlapping_bodies",
		"get_overlapping_areas", "has_overlapping_bodies",
		"has_overlapping_areas", "get_shape", "is_disabled",
	]:
		if args.size() != 0:
			return _err("scenario.argument_invalid", "method '" + method + "' takes no arguments")
		return null
	if method in [
		"set_collision_layer", "set_collision_mask", "get_collision_layer_value",
		"get_collision_mask_value", "set_linear_damp_mode",
		"set_angular_damp_mode", "set_max_contacts_reported", "set_freeze_mode",
		"set_max_slides", "set_motion_mode", "set_platform_on_leave",
		"set_platform_floor_layers", "set_platform_wall_layers", "set_priority",
		"set_gravity_space_override_mode", "get_slide_collision",
	]:
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one integer argument")
		return null
	if method in [
		"set_mass", "set_gravity_scale", "set_linear_damp", "set_angular_damp",
		"set_angular_velocity", "set_constant_angular_velocity",
		"set_constant_torque", "set_floor_max_angle", "set_floor_snap_length",
		"set_wall_min_slide_angle", "set_safe_margin", "set_gravity",
		"set_gravity_point_unit_distance",
	]:
		if args.size() != 1 or typeof(args[0]) != TYPE_INT and typeof(args[0]) != TYPE_FLOAT:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one number argument")
		return null
	if method in [
		"set_contact_monitor", "set_lock_rotation_enabled", "set_freeze_enabled",
		"set_monitoring", "set_monitorable", "set_gravity_is_point",
		"set_disabled", "set_slide_on_ceiling_enabled",
		"set_floor_stop_on_slope_enabled", "set_floor_constant_speed_enabled",
		"set_floor_block_on_wall_enabled",
	]:
		if args.size() != 1 or typeof(args[0]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one bool argument")
		return null
	if method in [
		"set_linear_velocity", "set_constant_force",
		"set_constant_linear_velocity", "set_up_direction", "set_velocity",
		"set_gravity_direction", "set_gravity_point_center",
	]:
		if args.size() != 1 or typeof(args[0]) != TYPE_VECTOR2:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one Vector2 argument")
		return null
	if method == "set_collision_layer_value" or method == "set_collision_mask_value":
		if args.size() != 2 or typeof(args[0]) != TYPE_INT or typeof(args[1]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "method '" + method + "' requires an integer and a bool")
		return null
	if method == "set_shape":
		if args.size() != 1 or (args[0] != null and not (args[0] is Shape2D)):
			return _err("scenario.argument_invalid", "method 'set_shape' requires one Shape2D or null")
		return null
	if method == "move_and_collide":
		if args.size() < 1 or args.size() > 3:
			return _err("scenario.argument_invalid", "move_and_collide requires motion and optional test_only and safe_margin")
		if typeof(args[0]) != TYPE_VECTOR2:
			return _err("scenario.argument_invalid", "move_and_collide argument 0 must be a Vector2")
		if args.size() >= 2 and typeof(args[1]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "move_and_collide argument 1 must be a bool")
		if args.size() >= 3 and typeof(args[2]) != TYPE_INT and typeof(args[2]) != TYPE_FLOAT:
			return _err("scenario.argument_invalid", "move_and_collide argument 2 must be a number")
		return null
	if method == "get_floor_angle":
		if args.size() > 1 or (args.size() == 1 and typeof(args[0]) != TYPE_VECTOR2):
			return _err("scenario.argument_invalid", "get_floor_angle accepts at most one Vector2")
		return null
	if method == "overlaps_body" or method == "overlaps_area":
		if args.size() != 1 or typeof(args[0]) != TYPE_OBJECT:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one object argument")
		return null
	if _is_node2d_cls(cls_name) or cls_name == "Timer" or cls_name == "CanvasLayer":
		return _err("scenario.method_unsupported", "method '" + method + "' is not supported on Node")
	if cls_name == "SubViewport":
		return _err("scenario.method_unsupported", "method '" + method + "' is not supported on Node")
	return null


func _audio_player_method_supported(method: String) -> bool:
	return method in [
		"play", "stop", "seek", "is_playing", "get_playback_position",
		"has_stream_playback", "get_stream", "set_stream", "set_playing",
		"get_stream_paused", "set_stream_paused", "get_bus", "set_bus",
		"get_volume_db", "get_volume_linear", "set_volume_db",
		"set_volume_linear", "get_pitch_scale", "set_pitch_scale",
		"is_autoplay_enabled", "set_autoplay", "get_max_polyphony",
		"set_max_polyphony", "get_mix_target", "set_mix_target",
		"get_playback_type", "set_playback_type",
	]


func _audio_stream_method_supported(method: String) -> bool:
	return method == "get_length" or method == "get_data" \
		or method == "set_data" or method == "get_format" \
		or method == "set_format" or method == "get_loop_begin" \
		or method == "set_loop_begin" or method == "get_loop_end" \
		or method == "set_loop_end" or method == "get_loop_mode" \
		or method == "set_loop_mode" or method == "get_mix_rate" \
		or method == "set_mix_rate" or method == "is_stereo" \
		or method == "set_stereo"


func _physics_node_method_supported(cls_name: String, method: String) -> bool:
	if method in [
		"get_collision_layer", "set_collision_layer", "get_collision_mask",
		"set_collision_mask", "get_collision_layer_value",
		"set_collision_layer_value", "get_collision_mask_value",
		"set_collision_mask_value",
	]:
		return cls_name in ["StaticBody2D", "RigidBody2D", "CharacterBody2D", "Area2D"]
	if cls_name in ["StaticBody2D", "RigidBody2D", "CharacterBody2D"] \
			and method in ["move_and_collide", "get_gravity"]:
		return true
	if cls_name == "StaticBody2D" and method in [
		"get_constant_linear_velocity", "set_constant_linear_velocity",
		"get_constant_angular_velocity", "set_constant_angular_velocity",
	]:
		return true
	if cls_name == "RigidBody2D":
		return method in [
			"get_mass", "set_mass", "get_gravity_scale", "set_gravity_scale",
			"get_linear_velocity", "set_linear_velocity", "get_linear_damp",
			"set_linear_damp", "get_linear_damp_mode", "set_linear_damp_mode",
			"get_angular_velocity", "set_angular_velocity", "get_angular_damp",
			"set_angular_damp", "get_angular_damp_mode", "set_angular_damp_mode",
			"is_lock_rotation_enabled", "set_lock_rotation_enabled",
			"is_freeze_enabled", "set_freeze_enabled", "get_freeze_mode",
			"set_freeze_mode", "is_contact_monitor_enabled",
			"set_contact_monitor", "get_max_contacts_reported",
			"set_max_contacts_reported", "get_constant_force",
			"set_constant_force", "get_constant_torque", "set_constant_torque",
			"get_contact_count", "get_colliding_bodies",
		]
	if cls_name == "CharacterBody2D":
		return method in [
			"move_and_slide", "apply_floor_snap", "is_on_floor", "is_on_floor_only",
			"is_on_wall", "is_on_wall_only", "is_on_ceiling",
			"is_on_ceiling_only", "get_floor_normal", "get_wall_normal",
			"get_last_motion", "get_position_delta", "get_real_velocity",
			"get_platform_velocity", "get_floor_angle", "get_slide_collision_count",
			"get_slide_collision", "get_last_slide_collision", "get_velocity",
			"set_velocity", "get_safe_margin", "set_safe_margin",
			"get_max_slides", "set_max_slides", "get_floor_max_angle",
			"set_floor_max_angle", "get_floor_snap_length",
			"set_floor_snap_length", "get_wall_min_slide_angle",
			"set_wall_min_slide_angle", "get_up_direction", "set_up_direction",
			"get_motion_mode", "set_motion_mode", "get_platform_on_leave",
			"set_platform_on_leave", "get_platform_floor_layers",
			"set_platform_floor_layers", "get_platform_wall_layers",
			"set_platform_wall_layers", "is_floor_stop_on_slope_enabled",
			"set_floor_stop_on_slope_enabled",
			"is_floor_constant_speed_enabled",
			"set_floor_constant_speed_enabled", "is_floor_block_on_wall_enabled",
			"set_floor_block_on_wall_enabled", "is_slide_on_ceiling_enabled",
			"set_slide_on_ceiling_enabled",
		]
	if cls_name == "Area2D":
		return method in [
			"is_monitoring", "set_monitoring", "is_monitorable",
			"set_monitorable", "get_priority", "set_priority", "get_gravity",
			"set_gravity", "is_gravity_a_point", "set_gravity_is_point",
			"get_gravity_point_unit_distance",
			"set_gravity_point_unit_distance", "get_gravity_point_center",
			"set_gravity_point_center", "get_gravity_direction",
			"set_gravity_direction", "get_gravity_space_override_mode",
			"set_gravity_space_override_mode", "get_overlapping_bodies",
			"get_overlapping_areas", "has_overlapping_bodies",
			"has_overlapping_areas", "overlaps_body", "overlaps_area",
		]
	if cls_name == "CollisionShape2D":
		return method in ["get_shape", "set_shape", "is_disabled", "set_disabled"]
	return false


func _control_core_method_supported(method: String) -> bool:
	return method in [
		"get_rect", "get_global_rect", "get_position", "set_position", "get_size",
		"set_size", "get_global_position", "get_custom_minimum_size",
		"set_custom_minimum_size", "get_minimum_size", "get_combined_minimum_size",
		"get_parent_area_size", "get_theme", "set_theme", "get_theme_type_variation",
		"set_theme_type_variation", "add_theme_stylebox_override",
		"add_theme_font_override", "add_theme_font_size_override",
		"add_theme_color_override", "add_theme_constant_override",
		"remove_theme_stylebox_override", "remove_theme_font_override",
		"remove_theme_font_size_override", "remove_theme_color_override",
		"remove_theme_constant_override", "has_theme_stylebox_override",
		"has_theme_font_override", "has_theme_font_size_override",
		"has_theme_color_override", "has_theme_constant_override",
		"get_theme_stylebox", "get_theme_font", "get_theme_font_size",
		"get_theme_color", "get_theme_constant", "get_theme_default_font_size",
		"get_parent_control", "accept_event", "set_focus_mode", "get_focus_mode",
		"has_focus", "grab_focus", "release_focus", "find_prev_valid_focus",
		"find_next_valid_focus", "set_focus_neighbor", "get_focus_neighbor",
		"set_focus_next", "get_focus_next", "set_focus_previous",
		"get_focus_previous", "set_mouse_filter", "get_mouse_filter",
	]


func _canvas_item_method_supported(method: String) -> bool:
	return method in [
		"show", "hide", "is_visible", "is_visible_in_tree", "set_visible",
		"get_modulate", "set_modulate", "get_self_modulate", "set_self_modulate",
		"is_draw_behind_parent_enabled", "set_draw_behind_parent",
		"is_set_as_top_level", "set_as_top_level", "get_clip_children_mode",
		"set_clip_children_mode", "get_oversampling_with_scale",
		"set_oversampling_with_scale", "get_light_mask", "set_light_mask",
		"get_visibility_layer", "set_visibility_layer", "get_visibility_layer_bit",
		"set_visibility_layer_bit", "get_z_index", "set_z_index", "is_z_relative",
		"set_z_as_relative", "is_y_sort_enabled", "set_y_sort_enabled",
		"get_texture_filter", "set_texture_filter", "get_texture_repeat",
		"set_texture_repeat", "get_use_parent_material", "set_use_parent_material",
		"get_material", "set_material",
	]


func _ui_class_method_supported(cls_name: String, method: String) -> bool:
	if not _is_control_cls(cls_name):
		if cls_name == "Theme":
			return method in [
				"set_stylebox", "get_stylebox", "has_stylebox", "clear_stylebox",
				"set_font", "get_font", "has_font", "clear_font",
				"set_font_size", "get_font_size", "has_font_size", "clear_font_size",
				"set_color", "get_color", "has_color", "clear_color",
				"set_constant", "get_constant", "has_constant", "clear_constant",
				"set_default_font", "get_default_font", "has_default_font",
				"set_default_font_size", "get_default_font_size", "has_default_font_size",
				"set_type_variation", "is_type_variation", "clear_type_variation",
				"get_type_variation_base",
			]
		if cls_name == "StyleBox":
			return method in ["get_minimum_size", "set_content_margin",
				"set_content_margin_all", "get_content_margin", "get_margin"]
		if cls_name == "StyleBoxFlat":
			return _ui_class_method_supported("StyleBox", method) or method in [
				"set_bg_color", "get_bg_color", "set_border_color", "get_border_color",
				"set_border_width_all", "get_border_width_min", "set_border_width",
				"get_border_width", "set_draw_center", "is_draw_center_enabled",
			]
		return false
	if _control_core_method_supported(method) or _canvas_item_method_supported(method):
		return true
	if cls_name in ["BoxContainer", "HBoxContainer", "VBoxContainer"]:
		return method in ["get_alignment", "set_alignment"]
	if cls_name == "GridContainer":
		return method in ["get_columns", "set_columns"]
	if cls_name == "Label":
		return method in [
			"get_text", "set_text", "get_horizontal_alignment", "set_horizontal_alignment",
			"get_vertical_alignment", "set_vertical_alignment", "get_autowrap_mode",
			"set_autowrap_mode", "is_clipping_text", "set_clip_text",
			"get_text_overrun_behavior", "set_text_overrun_behavior",
		]
	if cls_name in ["BaseButton", "Button"]:
		if method in ["is_disabled", "set_disabled", "is_toggle_mode",
				"set_toggle_mode", "is_pressed", "set_pressed", "set_pressed_no_signal",
				"is_hovered", "set_action_mode", "get_action_mode", "press"]:
			return true
	if cls_name == "Button":
		return method in ["get_text", "set_text", "get_text_alignment",
			"set_text_alignment", "get_clip_text", "set_clip_text"]
	if cls_name == "LineEdit":
		return method in [
			"get_text", "set_text", "clear", "insert_text_at_caret",
			"delete_char_at_caret", "delete_text", "get_caret_column",
			"set_caret_column", "get_placeholder", "set_placeholder",
			"is_editable", "set_editable", "get_max_length", "set_max_length",
			"get_horizontal_alignment", "set_horizontal_alignment",
			"edit", "unedit", "is_editing",
		]
	return false


func _node3d_method_supported(cls_name: String, method: String) -> bool:
	if cls_name == "Node3D":
		return method in [
			"set_transform", "get_transform", "set_position", "get_position",
			"set_rotation", "get_rotation", "set_rotation_degrees",
			"get_rotation_degrees", "set_rotation_order", "get_rotation_order",
			"set_scale", "get_scale", "set_quaternion", "get_quaternion",
			"set_basis", "get_basis", "set_global_transform",
			"get_global_transform", "set_global_position", "get_global_position",
			"set_global_basis", "get_global_basis", "set_global_rotation",
			"get_global_rotation", "set_global_rotation_degrees",
			"get_global_rotation_degrees", "set_as_top_level", "is_set_as_top_level",
			"translate", "global_translate", "rotate", "rotate_object_local",
			"to_local", "to_global", "get_world_3d", "get_parent_node_3d",
			"show", "hide", "is_visible", "is_visible_in_tree",
		]
	if cls_name == "Camera3D":
		return _node3d_method_supported("Node3D", method) or method in [
			"project_ray_normal", "project_ray_origin", "unproject_position",
			"is_position_behind", "project_position", "set_perspective",
			"set_orthogonal", "make_current", "clear_current", "set_current",
			"is_current", "get_camera_transform", "get_camera_projection",
			"get_fov", "get_frustum_offset", "get_size", "get_far", "get_near",
			"set_fov", "set_frustum_offset", "set_size", "set_far", "set_near",
			"get_projection", "set_projection", "set_h_offset", "get_h_offset",
			"set_v_offset", "get_v_offset", "set_cull_mask", "get_cull_mask",
			"set_keep_aspect_mode", "get_keep_aspect_mode",
		]
	if cls_name == "MeshInstance3D":
		return _node3d_method_supported("Node3D", method) or method in [
			"set_layer_mask", "get_layer_mask", "set_layer_mask_value",
			"get_layer_mask_value", "set_material_override",
			"get_material_override", "set_mesh", "get_mesh",
		]
	if cls_name in ["DirectionalLight3D", "OmniLight3D", "SpotLight3D"]:
		return _node3d_method_supported("Node3D", method) or method in [
			"set_color", "get_color", "set_shadow", "has_shadow",
			"set_cull_mask", "get_cull_mask", "set_param", "get_param",
		]
	if cls_name in ["StaticBody3D", "RigidBody3D", "CharacterBody3D", "Area3D", "CollisionShape3D", "Joint3D", "PinJoint3D", "HingeJoint3D", "SliderJoint3D", "ConeTwistJoint3D"]:
		if _node3d_method_supported("Node3D", method):
			return true
	if method in [
		"get_collision_layer", "set_collision_layer", "get_collision_mask",
		"set_collision_mask", "get_collision_layer_value",
		"set_collision_layer_value", "get_collision_mask_value",
		"set_collision_mask_value",
	]:
		return cls_name in ["StaticBody3D", "RigidBody3D", "CharacterBody3D", "Area3D", "CollisionShape3D"]
	if cls_name in ["StaticBody3D", "RigidBody3D", "CharacterBody3D"] \
			and method in ["move_and_collide", "get_gravity"]:
		return true
	if cls_name == "StaticBody3D":
		return method in [
			"get_constant_linear_velocity", "set_constant_linear_velocity",
			"get_constant_angular_velocity", "set_constant_angular_velocity",
		]
	if cls_name == "RigidBody3D":
		return method in [
			"get_mass", "set_mass", "get_gravity_scale", "set_gravity_scale",
			"get_linear_velocity", "set_linear_velocity", "get_linear_damp",
			"set_linear_damp", "get_linear_damp_mode", "set_linear_damp_mode",
			"get_angular_velocity", "set_angular_velocity", "get_angular_damp",
			"set_angular_damp", "get_angular_damp_mode", "set_angular_damp_mode",
			"is_lock_rotation_enabled", "set_lock_rotation_enabled",
			"is_freeze_enabled", "set_freeze_enabled", "get_freeze_mode",
			"set_freeze_mode", "is_contact_monitor_enabled",
			"set_contact_monitor", "get_max_contacts_reported",
			"set_max_contacts_reported", "get_constant_force",
			"set_constant_force", "get_constant_torque", "set_constant_torque",
			"get_contact_count", "get_colliding_bodies",
		]
	if cls_name == "CharacterBody3D":
		return method in [
			"move_and_slide", "apply_floor_snap", "is_on_floor", "is_on_wall",
			"is_on_ceiling", "get_floor_normal", "get_wall_normal",
			"get_ceiling_normal", "get_last_motion", "get_position_delta",
			"get_real_velocity", "get_platform_velocity",
			"get_slide_collision_count", "get_slide_collision",
			"get_last_slide_collision", "get_velocity", "set_velocity",
			"get_safe_margin", "set_safe_margin", "get_max_slides",
			"set_max_slides", "get_floor_max_angle", "set_floor_max_angle",
			"get_floor_snap_length", "set_floor_snap_length",
			"get_wall_min_slide_angle", "set_wall_min_slide_angle",
			"get_up_direction", "set_up_direction", "get_motion_mode",
			"set_motion_mode", "get_platform_on_leave", "set_platform_on_leave",
			"get_platform_floor_layers", "set_platform_floor_layers",
			"get_platform_wall_layers", "set_platform_wall_layers",
			"is_floor_stop_on_slope_enabled", "set_floor_stop_on_slope_enabled",
			"is_floor_constant_speed_enabled",
			"set_floor_constant_speed_enabled", "is_floor_block_on_wall_enabled",
			"set_floor_block_on_wall_enabled", "is_slide_on_ceiling_enabled",
			"set_slide_on_ceiling_enabled",
		]
	if cls_name == "Area3D":
		return method in [
			"is_monitoring", "set_monitoring", "is_monitorable",
			"set_monitorable", "get_priority", "set_priority", "get_gravity",
			"set_gravity", "is_gravity_a_point", "set_gravity_is_point",
			"get_gravity_point_unit_distance",
			"set_gravity_point_unit_distance", "get_gravity_point_center",
			"set_gravity_point_center", "get_gravity_direction",
			"set_gravity_direction", "get_gravity_space_override_mode",
			"set_gravity_space_override_mode", "get_overlapping_bodies",
			"get_overlapping_areas", "has_overlapping_bodies",
			"has_overlapping_areas", "overlaps_body", "overlaps_area",
		]
	if cls_name == "CollisionShape3D":
		return method in ["get_shape", "set_shape", "is_disabled", "set_disabled"]
	if cls_name in ["Joint3D", "PinJoint3D", "HingeJoint3D", "SliderJoint3D", "ConeTwistJoint3D"]:
		return method in [
			"get_node_a", "set_node_a", "get_node_b", "set_node_b",
			"get_solver_priority", "set_solver_priority",
			"get_exclude_nodes_from_collision", "set_exclude_nodes_from_collision",
			"set_param", "get_param", "set_flag", "get_flag",
			"get_applied_force", "get_applied_torque",
		]
	return false

func _node3d_method_error(cls_name: String, method: String, args: Array):
	var zero_args := [
		"get_transform", "get_position", "get_rotation", "get_rotation_degrees",
		"get_rotation_order", "get_quaternion", "get_basis", "get_scale",
		"get_global_transform", "get_global_position", "get_global_basis",
		"get_global_rotation", "get_global_rotation_degrees",
		"is_set_as_top_level",
		"make_current", "clear_current", "is_current", "get_camera_transform",
		"get_camera_projection", "get_fov", "get_frustum_offset", "get_size",
		"get_far", "get_near", "get_projection", "get_h_offset", "get_v_offset",
		"get_cull_mask", "get_keep_aspect_mode",
		"get_layer_mask", "get_material_override", "get_mesh",
		"get_color", "has_shadow", "get_cull_mask",
	]
	if method in zero_args:
		if args.size() != 0:
			return _err("scenario.argument_invalid", "method '" + method + "' takes no arguments")
		return null
	if method == "set_as_top_level" or method == "set_current":
		if args.size() != 1 or typeof(args[0]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one bool argument")
		return null
	if method == "set_shadow":
		if args.size() != 1 or typeof(args[0]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "method 'set_shadow' requires one bool argument")
		return null
	if method == "set_color":
		if args.size() != 1 or typeof(args[0]) != TYPE_COLOR:
			return _err("scenario.argument_invalid", "method 'set_color' requires one Color argument")
		return null
	if method == "get_param":
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", "method 'get_param' requires one integer argument")
		return null
	if method == "set_param":
		if args.size() != 2 or typeof(args[0]) != TYPE_INT or (typeof(args[1]) != TYPE_INT and typeof(args[1]) != TYPE_FLOAT):
			return _err("scenario.argument_invalid", "method 'set_param' requires an integer parameter and a number")
		return null
	if method in ["set_rotation_order", "set_projection", "set_cull_mask", "set_keep_aspect_mode", "set_layer_mask", "get_layer_mask_value"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one integer argument")
		return null
	if method in ["set_fov", "set_far", "set_near", "set_size", "set_h_offset", "set_v_offset"]:
		if args.size() != 1 or (typeof(args[0]) != TYPE_INT and typeof(args[0]) != TYPE_FLOAT):
			return _err("scenario.argument_invalid", "method '" + method + "' requires one number argument")
		return null
	if method in ["set_transform", "set_global_transform"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_TRANSFORM3D:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one Transform3D argument")
		return null
	if method in ["set_basis", "set_global_basis"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_BASIS:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one Basis argument")
		return null
	if method == "set_quaternion":
		if args.size() != 1 or typeof(args[0]) != TYPE_QUATERNION:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one Quaternion argument")
		return null
	if method in [
		"set_position", "set_rotation", "set_rotation_degrees", "set_scale",
		"set_global_position", "set_global_rotation", "set_global_rotation_degrees",
		"translate", "global_translate", "to_local", "to_global",
		"unproject_position", "is_position_behind",
	]:
		if args.size() != 1 or typeof(args[0]) != TYPE_VECTOR3:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one Vector3 argument")
		return null
	if method in ["set_frustum_offset", "project_ray_normal", "project_ray_origin"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_VECTOR2:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one Vector2 argument")
		return null
	if method == "rotate" or method == "rotate_object_local":
		if args.size() != 2 or typeof(args[0]) != TYPE_VECTOR3 or (typeof(args[1]) != TYPE_INT and typeof(args[1]) != TYPE_FLOAT):
			return _err("scenario.argument_invalid", "method '" + method + "' requires a Vector3 axis and a number angle")
		return null
	if method == "project_position":
		if args.size() != 2 or typeof(args[0]) != TYPE_VECTOR2 or (typeof(args[1]) != TYPE_INT and typeof(args[1]) != TYPE_FLOAT):
			return _err("scenario.argument_invalid", "Camera3D.project_position requires a Vector2 and a number")
		return null
	if method == "set_perspective" or method == "set_orthogonal":
		if args.size() != 3 or (typeof(args[0]) != TYPE_INT and typeof(args[0]) != TYPE_FLOAT) \
				or (typeof(args[1]) != TYPE_INT and typeof(args[1]) != TYPE_FLOAT) \
				or (typeof(args[2]) != TYPE_INT and typeof(args[2]) != TYPE_FLOAT):
			return _err("scenario.argument_invalid", "method '" + method + "' requires three number arguments")
		return null
	if method == "set_layer_mask_value":
		if args.size() != 2 or typeof(args[0]) != TYPE_INT or typeof(args[1]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "set_layer_mask_value requires an integer layer and a bool value")
		return null
	if method == "set_mesh":
		if args.size() != 1 or (args[0] != null and not (args[0] is Mesh)):
			return _err("scenario.argument_invalid", "MeshInstance3D.set_mesh requires a Mesh or null")
		return null
	if method == "set_material_override":
		if args.size() != 1 or (args[0] != null and not (args[0] is Material)):
			return _err("scenario.argument_invalid", "set_material_override requires a Material or null")
		return null
	return null


func _node_class_method_supported(cls_name: String, method: String) -> bool:
	if _helper_node_class(cls_name):
		if _helper_node_method_supported(cls_name, method):
			return true
		if _is_node3d_cls(cls_name):
			return _node3d_method_supported("Node3D", method)
		return _node_class_method_supported("Node2D", method)
	if _is_node3d_cls(cls_name):
		return _node3d_method_supported(cls_name, method)
	if _particle_node_method_supported(cls_name, method):
		return true
	if _ui_class_method_supported(cls_name, method):
		return true
	if cls_name == "AnimationPlayer" or cls_name == "AnimationMixer":
		return _animation_method_supported(method)
	if cls_name == "AnimationTree":
		return _animation_method_supported(method) or method in [
			"set_tree_root", "get_tree_root", "set_advance_expression_base_node",
			"get_advance_expression_base_node", "set_animation_player", "get_animation_player",
		]
	if _nav_class_method_supported(cls_name, method):
		return true
	if cls_name in ["StaticBody2D", "RigidBody2D", "CharacterBody2D", "Area2D", "CollisionShape2D"]:
		return _node_class_method_supported("Node2D", method) \
			or _physics_node_method_supported(cls_name, method)
	if cls_name in ["Window", "Viewport", "SubViewport"]:
		if method in ["gui_release_focus", "gui_get_focus_owner", "gui_get_hovered_control"]:
			return true
	if cls_name == "SubViewport":
		return method in [
			"get_texture", "has_transparent_background", "set_transparent_background",
			"get_size", "set_size", "get_update_mode", "set_update_mode",
		]
	if cls_name == "AudioStreamPlayer":
		return _audio_player_method_supported(method)
	if cls_name == "Sprite2D":
		return _node_class_method_supported("Node2D", method) or method in [
			"set_texture", "get_texture", "set_centered", "is_centered",
			"set_offset", "get_offset", "set_flip_h", "is_flipped_h",
			"set_flip_v", "is_flipped_v", "set_frame", "get_frame",
			"set_frame_coords", "get_frame_coords", "set_hframes", "get_hframes",
			"set_vframes", "get_vframes", "set_region_enabled", "is_region_enabled",
			"set_region_rect", "get_region_rect", "set_region_filter_clip_enabled",
			"is_region_filter_clip_enabled", "get_rect", "is_pixel_opaque",
		]
	if cls_name == "Camera2D":
		return _node_class_method_supported("Node2D", method) or method in [
			"set_enabled", "is_enabled", "make_current", "is_current",
			"set_zoom", "get_zoom", "set_offset", "get_offset",
			"set_anchor_mode", "get_anchor_mode", "set_ignore_rotation",
			"is_ignoring_rotation",
		]
	if cls_name == "CanvasLayer":
		return method in [
			"set_layer", "get_layer", "set_visible", "is_visible", "show", "hide",
			"set_offset", "get_offset", "set_rotation", "get_rotation",
			"set_scale", "get_scale", "set_transform", "get_transform",
			"get_final_transform", "set_follow_viewport",
			"is_following_viewport", "set_follow_viewport_scale",
			"get_follow_viewport_scale",
		]
	if cls_name == "Node2D":
		return method in [
			"show", "hide", "is_visible", "is_visible_in_tree", "set_visible",
			"get_modulate", "set_modulate", "get_self_modulate", "set_self_modulate",
			"is_draw_behind_parent_enabled", "set_draw_behind_parent",
			"is_set_as_top_level", "set_as_top_level", "get_clip_children_mode",
			"set_clip_children_mode", "get_oversampling_with_scale",
			"set_oversampling_with_scale", "get_light_mask", "set_light_mask",
			"get_visibility_layer", "set_visibility_layer", "get_visibility_layer_bit",
			"set_visibility_layer_bit", "get_z_index", "set_z_index", "is_z_relative",
			"set_z_as_relative", "is_y_sort_enabled", "set_y_sort_enabled",
			"get_texture_filter", "set_texture_filter", "get_texture_repeat",
			"set_texture_repeat", "get_use_parent_material", "set_use_parent_material",
			"get_material", "set_material",
			"set_position", "get_position", "set_rotation", "get_rotation",
			"set_rotation_degrees", "get_rotation_degrees", "set_scale", "get_scale",
			"set_skew", "get_skew", "set_global_position", "get_global_position",
			"set_global_rotation", "get_global_rotation", "set_global_rotation_degrees",
			"get_global_rotation_degrees", "set_global_scale", "get_global_scale",
			"set_global_skew", "get_global_skew", "translate", "global_translate",
			"rotate", "apply_scale", "move_local_x", "move_local_y", "to_local",
			"to_global", "get_world_2d",
		]
	if cls_name == "Timer":
		return method in [
			"start", "stop", "get_wait_time", "set_wait_time", "is_one_shot",
			"set_one_shot", "has_autostart", "set_autostart", "is_paused",
			"set_paused", "is_ignoring_time_scale", "set_ignore_time_scale",
			"is_stopped", "get_time_left", "get_timer_process_callback",
			"set_timer_process_callback",
		]
	if cls_name == "WorldEnvironment":
		return method in ["get_environment", "set_environment"]
	return false


func _node_class_call(node, method: String, args: Array):
	var cls_name := str(node.get_class())
	if not _node_class_method_supported(cls_name, method):
		return null
	if _helper_node_class(cls_name) and _helper_node_method_supported(cls_name, method):
		return _helper_node_call(node, method, args)
	var arg_error = _node_class_method_error(cls_name, method, args)
	if arg_error != null:
		return {"error": arg_error}
	if _particle_node_method_supported(cls_name, method):
		var particle_args := _particle_node_call_args(cls_name, method, args)
		return {"value": node.callv(method, particle_args)}
	if cls_name == "AnimationPlayer" or cls_name == "AnimationMixer" or cls_name == "AnimationTree":
		return _animation_node_call(node, method, args)
	var call_args := args.duplicate()
	if _is_node3d_cls(cls_name):
		if cls_name == "Camera3D" and method in ["set_fov", "set_far", "set_near", "set_size", "set_h_offset", "set_v_offset"]:
			call_args[0] = float(args[0])
		elif cls_name == "Camera3D" and (method == "set_perspective" or method == "set_orthogonal"):
			call_args[0] = float(args[0])
			call_args[1] = float(args[1])
			call_args[2] = float(args[2])
		elif method == "project_position" or method == "rotate" or method == "rotate_object_local":
			call_args[1] = float(args[1])
		elif method == "set_shadow":
			call_args[0] = bool(args[0])
		elif method == "set_cull_mask" or method == "get_param":
			call_args[0] = int(args[0])
		elif method == "set_param":
			call_args[0] = int(args[0])
			call_args[1] = float(args[1])
		return {"value": node.callv(method, call_args)}
	if method in [
		"set_rotation", "set_rotation_degrees", "set_skew", "set_global_rotation",
		"set_global_rotation_degrees", "set_global_skew", "rotate", "set_wait_time",
		"set_follow_viewport_scale",
	]:
		call_args[0] = float(args[0])
	elif method == "start" and call_args.size() == 1:
		call_args[0] = float(args[0])
	elif method == "move_local_x" or method == "move_local_y":
		call_args[0] = float(args[0])
	elif method in ["play", "seek", "set_volume_db", "set_volume_linear", "set_pitch_scale"] and call_args.size() == 1:
		call_args[0] = float(args[0])
	elif method == "set_bus" and call_args.size() == 1:
		call_args[0] = StringName(str(args[0]))
	elif method == "set_theme_type_variation" and call_args.size() == 1:
		call_args[0] = StringName(str(args[0]))
	elif method == "set_focus_neighbor" and call_args.size() == 2:
		call_args[0] = int(args[0])
		call_args[1] = NodePath(str(args[1]))
	elif method in ["set_focus_next", "set_focus_previous"] and call_args.size() == 1:
		call_args[0] = NodePath(str(args[0]))
	elif method in ["add_theme_stylebox_override", "add_theme_font_override",
			"add_theme_font_size_override", "add_theme_color_override",
			"add_theme_constant_override", "remove_theme_stylebox_override",
			"remove_theme_font_override", "remove_theme_font_size_override",
			"remove_theme_color_override", "remove_theme_constant_override",
			"has_theme_stylebox_override", "has_theme_font_override",
			"has_theme_font_size_override", "has_theme_color_override",
			"has_theme_constant_override", "get_theme_stylebox", "get_theme_font",
			"get_theme_font_size", "get_theme_color", "get_theme_constant"]:
		if call_args.size() >= 1:
			call_args[0] = StringName(str(args[0]))
		if call_args.size() >= 2 and method.begins_with("get_theme_"):
			call_args[1] = StringName(str(args[1]))
	elif method in [
		"set_mass", "set_gravity_scale", "set_linear_damp", "set_angular_damp",
		"set_angular_velocity", "set_constant_angular_velocity",
		"set_constant_torque", "set_floor_max_angle", "set_floor_snap_length",
		"set_wall_min_slide_angle", "set_safe_margin", "set_gravity",
		"set_gravity_point_unit_distance",
	]:
		call_args[0] = float(args[0])
	elif method in [
		"set_linear_damp_mode", "set_angular_damp_mode",
		"set_max_contacts_reported", "set_freeze_mode", "set_collision_layer",
		"set_collision_mask", "set_max_slides", "set_motion_mode",
		"set_platform_on_leave", "set_platform_floor_layers",
		"set_platform_wall_layers", "set_priority",
		"set_gravity_space_override_mode", "get_collision_layer_value",
		"get_collision_mask_value", "get_slide_collision",
	]:
		call_args[0] = int(args[0])
	elif method in [
		"set_contact_monitor", "set_lock_rotation_enabled", "set_freeze_enabled",
		"set_monitoring", "set_monitorable", "set_gravity_is_point",
		"set_disabled", "set_slide_on_ceiling_enabled",
		"set_floor_stop_on_slope_enabled", "set_floor_constant_speed_enabled",
		"set_floor_block_on_wall_enabled",
	]:
		call_args[0] = bool(args[0])
	elif method == "set_collision_layer_value" or method == "set_collision_mask_value":
		call_args[0] = int(args[0])
		call_args[1] = bool(args[1])
	elif method == "move_and_collide" and call_args.size() >= 3:
		call_args[2] = float(args[2])
	return {"value": node.callv(method, call_args)}


func _node_call(node, method: String, args: Array):
	if method == "get_path" or method == "get_name" or method == "get_class":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "method '" + method + "' takes no arguments")}
		return {"value": node.call(method)}
	if method == "get_meta" or method == "has_meta":
		if args.size() != 1 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", method + " requires one argument")}
		if method == "get_meta":
			return {"value": node.get_meta(str(args[0]))}
		return {"value": node.has_meta(str(args[0]))}
	if method == "get_meta_list":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node.get_meta_list takes no arguments")}
		return {"value": node.get_meta_list()}
	if method == "is_class":
		if args.size() != 1 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "Object.is_class requires one argument")}
		return {"value": node.is_class(str(args[0]))}
	if method == "has_method":
		if args.size() != 1 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "Object.has_method requires one argument")}
		return {"value": node.has_method(str(args[0]))}
	if method == "get":
		if args.size() != 1 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "Object.get requires one argument")}
		var read = _node_property_read(node, str(args[0]))
		if read.has("error"):
			return read
		return {"value": read["value"]}
	if method == "set":
		if args.size() != 2 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "Object.set requires two arguments")}
		var written = _node_property_write(node, str(args[0]), args[1])
		if written.has("error"):
			return written
		return {"value": null}
	if method == "set_name":
		if args.size() != 1 or (typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME):
			return {"error": _err("scenario.argument_invalid", "Node.set_name requires one argument")}
		if str(args[0]) == "":
			return {"error": _err("scenario.argument_invalid", "property 'name' must not be empty")}
		node.set_name(StringName(str(args[0])))
		return {"value": null}
	if method == "get_scene_file_path":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node.get_scene_file_path takes no arguments")}
		return {"value": node.get_scene_file_path()}
	if method == "set_meta":
		if args.size() != 2 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "Node.set_meta requires two arguments")}
		if str(args[0]) == "":
			return {"error": _err("scenario.argument_invalid", "metadata key must not be empty")}
		node.set_meta(str(args[0]), args[1])
		return {"value": null}
	if method == "add_user_signal":
		if args.size() != 1 and args.size() != 2:
			return {"error": _err("scenario.argument_invalid", "Object.add_user_signal requires one or two arguments")}
		if typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME:
			return {"error": _err("scenario.argument_invalid", "Object.add_user_signal requires one or two arguments")}
		if args.size() == 2 and typeof(args[1]) != TYPE_ARRAY:
			return {"error": _err("scenario.argument_invalid", "Object.add_user_signal arguments must be an Array")}
		if args.size() == 2:
			node.add_user_signal(StringName(str(args[0])), args[1])
		else:
			node.add_user_signal(StringName(str(args[0])))
		return {"value": null}
	if method == "remove_user_signal":
		if args.size() != 1 or (typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME):
			return {"error": _err("scenario.argument_invalid", "Object.remove_user_signal requires one argument")}
		node.remove_user_signal(StringName(str(args[0])))
		return {"value": null}
	if method == "has_user_signal":
		if args.size() != 1 or (typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME):
			return {"error": _err("scenario.argument_invalid", "Object.has_user_signal requires one argument")}
		return {"value": node.has_user_signal(StringName(str(args[0])))}
	if method == "has_signal":
		if args.size() != 1 or (typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME):
			return {"error": _err("scenario.argument_invalid", "Object.has_signal requires one argument")}
		return {"value": node.has_signal(StringName(str(args[0])))}
	if method == "has_connections":
		if args.size() != 1 or (typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME):
			return {"error": _err("scenario.argument_invalid", "Object.has_connections requires one argument")}
		return {"value": node.has_connections(StringName(str(args[0])))}
	if method == "connect":
		if args.size() != 2 and args.size() != 3:
			return {"error": _err("scenario.argument_invalid", "Object.connect requires two or three arguments")}
		if typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME:
			return {"error": _err("scenario.argument_invalid", "Object.connect requires a signal name")}
		if typeof(args[1]) != TYPE_CALLABLE:
			return {"error": _err("scenario.argument_invalid", "Object.connect requires a Callable argument")}
		var flags := 0
		if args.size() == 3:
			if typeof(args[2]) != TYPE_INT:
				return {"error": _err("scenario.argument_invalid", "Object.connect flags must be an integer")}
			flags = int(args[2])
		return {"value": int(node.connect(StringName(str(args[0])), args[1], flags))}
	if method == "disconnect":
		if args.size() != 2 or (typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME):
			return {"error": _err("scenario.argument_invalid", "Object.disconnect requires two arguments")}
		if typeof(args[1]) != TYPE_CALLABLE:
			return {"error": _err("scenario.argument_invalid", "Object.disconnect requires a Callable argument")}
		node.disconnect(StringName(str(args[0])), args[1])
		return {"value": null}
	if method == "is_connected":
		if args.size() != 2 or (typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME):
			return {"error": _err("scenario.argument_invalid", "Object.is_connected requires two arguments")}
		if typeof(args[1]) != TYPE_CALLABLE:
			return {"error": _err("scenario.argument_invalid", "Object.is_connected requires a Callable argument")}
		return {"value": node.is_connected(StringName(str(args[0])), args[1])}
	if method == "emit_signal":
		if args.size() < 1 or (typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME):
			return {"error": _err("scenario.argument_invalid", "Object.emit_signal requires a signal name")}
		return _emit_signal_dynamic(node, args)
	if method == "call_deferred":
		if args.size() < 1 or typeof(args[0]) != TYPE_STRING or str(args[0]) == "":
			return {"error": _err("scenario.argument_invalid", "Object.call_deferred requires a method name")}
		Callable(node, str(args[0])).bindv(args.slice(1)).call_deferred()
		return {"value": null}
	if method == "is_queued_for_deletion":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Object.is_queued_for_deletion takes no arguments")}
		return {"value": node.is_queued_for_deletion()}
	if method == "queue_free":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node.queue_free takes no arguments")}
		node.queue_free()
		return {"value": null}
	if method == "free":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Object.free takes no arguments")}
		node.free()
		return {"value": null}
	if method == "get_tree":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node.get_tree takes no arguments")}
		return {"value": node.get_tree()}
	if method == "get_viewport":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node.get_viewport takes no arguments")}
		return {"value": node.get_viewport()}
	if method in ["is_processing_input", "is_processing_shortcut_input",
			"is_processing_unhandled_input", "is_processing_unhandled_key_input"]:
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node." + method + " takes no arguments")}
		return {"value": node.call(method)}
	if method in ["set_process_input", "set_process_shortcut_input",
			"set_process_unhandled_input", "set_process_unhandled_key_input"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_BOOL:
			return {"error": _err("scenario.argument_invalid", "Node." + method + " requires one bool argument")}
		node.call(method, bool(args[0]))
		return {"value": null}
	if method == "is_inside_tree":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node.is_inside_tree takes no arguments")}
		return {"value": node.is_inside_tree()}
	if method == "is_node_ready":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node.is_node_ready takes no arguments")}
		return {"value": node.is_node_ready()}
	if method == "can_process":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node.can_process takes no arguments")}
		return {"value": node.can_process()}
	if method == "set_process":
		if args.size() != 1 or typeof(args[0]) != TYPE_BOOL:
			return {"error": _err("scenario.argument_invalid", "Node.set_process requires one argument")}
		node.set_process(bool(args[0]))
		return {"value": null}
	if method == "is_processing":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node.is_processing takes no arguments")}
		return {"value": node.is_processing()}
	if method == "set_physics_process":
		if args.size() != 1 or typeof(args[0]) != TYPE_BOOL:
			return {"error": _err("scenario.argument_invalid", "Node.set_physics_process requires one argument")}
		node.set_physics_process(bool(args[0]))
		return {"value": null}
	if method == "is_physics_processing":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node.is_physics_processing takes no arguments")}
		return {"value": node.is_physics_processing()}
	if method == "set_process_mode":
		if args.size() != 1 or not _is_integer(args[0]):
			return {"error": _err("scenario.argument_invalid", "Node.set_process_mode requires one argument")}
		var mode := int(args[0])
		if mode < 0 or mode > 4:
			return {"error": _err("scenario.argument_invalid", "process mode must be between 0 and 4")}
		node.set_process_mode(mode)
		return {"value": null}
	if method == "get_process_mode":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node.get_process_mode takes no arguments")}
		return {"value": int(node.get_process_mode())}
	if method == "set_process_priority":
		if args.size() != 1 or not _is_integer(args[0]):
			return {"error": _err("scenario.argument_invalid", "Node.set_process_priority requires one argument")}
		node.set_process_priority(int(args[0]))
		return {"value": null}
	if method == "get_process_priority":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node.get_process_priority takes no arguments")}
		return {"value": int(node.get_process_priority())}
	if method == "set_physics_process_priority":
		if args.size() != 1 or not _is_integer(args[0]):
			return {"error": _err("scenario.argument_invalid", "Node.set_physics_process_priority requires one argument")}
		node.set_physics_process_priority(int(args[0]))
		return {"value": null}
	if method == "get_physics_process_priority":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node.get_physics_process_priority takes no arguments")}
		return {"value": int(node.get_physics_process_priority())}
	if method == "add_child":
		if args.size() != 1 and args.size() != 2:
			return {"error": _err("scenario.argument_invalid", "Node.add_child requires one or two arguments")}
		if typeof(args[0]) != TYPE_OBJECT or not (args[0] is Node) or not is_instance_valid(args[0]):
			return {"error": _err("scenario.argument_invalid", "Node.add_child argument 0 must be a Node")}
		if args.size() == 2 and typeof(args[1]) != TYPE_BOOL:
			return {"error": _err("scenario.argument_invalid", "Node.add_child argument 1 must be a bool")}
		var child = args[0]
		if not node.is_inside_tree():
			return {"error": _err("scenario.tree_invalid", "parent is not in the scene tree")}
		if child == node:
			return {"error": _err("scenario.tree_invalid", "a node cannot be added as its own child")}
		if child.get_parent() != null:
			return {"error": _err("scenario.tree_invalid", "node already has a parent")}
		if args.size() == 2:
			node.add_child(child, bool(args[1]))
		else:
			node.add_child(child)
		return {"value": null}
	if method == "remove_child":
		if args.size() != 1:
			return {"error": _err("scenario.argument_invalid", "Node.remove_child requires one argument")}
		if typeof(args[0]) != TYPE_OBJECT or not (args[0] is Node) or not is_instance_valid(args[0]):
			return {"error": _err("scenario.argument_invalid", "Node.remove_child argument 0 must be a Node")}
		var child = args[0]
		if child.get_parent() != node:
			return {"error": _err("scenario.tree_invalid", "node is not a child of this parent")}
		node.remove_child(child)
		return {"value": null}
	if method == "reparent":
		if args.size() != 1 and args.size() != 2:
			return {"error": _err("scenario.argument_invalid", "Node.reparent requires one or two arguments")}
		if typeof(args[0]) != TYPE_OBJECT or not (args[0] is Node) or not is_instance_valid(args[0]):
			return {"error": _err("scenario.argument_invalid", "Node.reparent argument 0 must be a Node")}
		if args.size() == 2 and typeof(args[1]) != TYPE_BOOL:
			return {"error": _err("scenario.argument_invalid", "Node.reparent argument 1 must be a bool")}
		var new_parent = args[0]
		if not node.is_inside_tree():
			return {"error": _err("scenario.tree_invalid", "node is not in the scene tree")}
		if node == new_parent:
			return {"error": _err("scenario.tree_invalid", "a node cannot be reparented to itself")}
		if node == _root_node:
			return {"error": _err("scenario.tree_invalid", "the scene tree root cannot be reparented")}
		if not new_parent.is_inside_tree():
			return {"error": _err("scenario.tree_invalid", "new parent is not in the scene tree")}
		if node.is_ancestor_of(new_parent):
			return {"error": _err("scenario.tree_invalid", "a node cannot be reparented below its own descendant")}
		if args.size() == 2:
			node.reparent(new_parent, bool(args[1]))
		else:
			node.reparent(new_parent)
		return {"value": null}
	if method == "get_node" or method == "get_node_or_null" or method == "has_node":
		if args.size() != 1 or (typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME and typeof(args[0]) != TYPE_NODE_PATH):
			return {"error": _err("scenario.argument_invalid", "Node." + method + " requires one argument")}
		var raw_path := str(args[0])
		var np := NodePath(raw_path)
		if method == "has_node":
			return {"value": node.has_node(np)}
		if method == "get_node_or_null":
			return {"value": node.get_node_or_null(np)}
		if not node.has_node(np):
			return {"error": _err("scenario.target_not_found", "node path '" + raw_path + "' was not found")}
		return {"value": node.get_node(np)}
	if method == "get_parent":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node.get_parent takes no arguments")}
		return {"value": node.get_parent()}
	if method == "get_owner":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node.get_owner takes no arguments")}
		return {"value": node.get_owner()}
	if method == "set_owner":
		if args.size() != 1 or (args[0] != null and not (args[0] is Node)):
			return {"error": _err("scenario.argument_invalid", "Node.set_owner argument must be a Node or null")}
		if args[0] != null and not is_instance_valid(args[0]):
			return {"error": _err("scenario.target_invalid", "scenario object is no longer valid")}
		if args[0] != null:
			node.set_owner(args[0])
		else:
			node.set_owner(null)
		return {"value": null}
	if method == "get_child_count":
		if args.size() > 1 or (args.size() == 1 and typeof(args[0]) != TYPE_BOOL):
			return {"error": _err("scenario.argument_invalid", "Node.get_child_count accepts at most one argument")}
		var include_internal := bool(args[0]) if args.size() == 1 else false
		return {"value": node.get_child_count(include_internal)}
	if method == "get_child":
		if args.size() != 1 or (typeof(args[0]) != TYPE_INT and typeof(args[0]) != TYPE_FLOAT):
			return {"error": _err("scenario.argument_invalid", "Node.get_child requires one argument")}
		var child_index: int = int(args[0])
		var child_count: int = int(node.get_child_count())
		var normalized: int = child_count + child_index if child_index < 0 else child_index
		if normalized < 0 or normalized >= child_count:
			return {"error": _err("scenario.argument_invalid", "child index " + str(child_index) + " is out of range")}
		return {"value": node.get_child(child_index)}
	if method == "get_children":
		if args.size() > 1 or (args.size() == 1 and typeof(args[0]) != TYPE_BOOL):
			return {"error": _err("scenario.argument_invalid", "Node.get_children accepts at most one argument")}
		var include_internal := bool(args[0]) if args.size() == 1 else false
		return {"value": node.get_children(include_internal)}
	if method == "get_index":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node.get_index takes no arguments")}
		return {"value": node.get_index()}
	if method == "get_groups":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Node.get_groups takes no arguments")}
		return {"value": node.get_groups()}
	if method == "is_in_group":
		if args.size() != 1 or (typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME):
			return {"error": _err("scenario.argument_invalid", "Node.is_in_group requires one argument")}
		return {"value": node.is_in_group(StringName(str(args[0])))}
	if method == "add_to_group":
		if args.size() != 1 and args.size() != 2:
			return {"error": _err("scenario.argument_invalid", "Node.add_to_group requires one or two arguments")}
		if typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME:
			return {"error": _err("scenario.argument_invalid", "Node.add_to_group requires one or two arguments")}
		if str(args[0]) == "":
			return {"error": _err("scenario.argument_invalid", "group name must not be empty")}
		var persistent := false
		if args.size() == 2:
			if typeof(args[1]) != TYPE_BOOL:
				return {"error": _err("scenario.argument_invalid", "Node.add_to_group argument 1 must be a bool")}
			persistent = bool(args[1])
		node.add_to_group(StringName(str(args[0])), persistent)
		return {"value": null}
	if method == "remove_from_group":
		if args.size() != 1 or (typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME):
			return {"error": _err("scenario.argument_invalid", "Node.remove_from_group requires one argument")}
		node.remove_from_group(StringName(str(args[0])))
		return {"value": null}
	if method == "call":
		if args.size() < 1 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "Node.call requires a method name")}
		return _node_call(node, str(args[0]), args.slice(1))
	if method == "callv":
		if args.size() != 2 or typeof(args[0]) != TYPE_STRING or typeof(args[1]) != TYPE_ARRAY:
			return {"error": _err("scenario.argument_invalid", "Node.callv requires two arguments")}
		return _node_call(node, str(args[0]), args[1])
	var class_call = _node_class_call(node, method, args)
	if class_call != null:
		return class_call
	var tilemap_call = _tilemap_node_call(node, method, args)
	if tilemap_call != null:
		return tilemap_call
	return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on Node")}


func _emit_signal_dynamic(target, args: Array):
	var sig := StringName(str(args[0]))
	var rest := args.slice(1)
	match rest.size():
		0:
			return {"value": int(target.emit_signal(sig))}
		1:
			return {"value": int(target.emit_signal(sig, rest[0]))}
		2:
			return {"value": int(target.emit_signal(sig, rest[0], rest[1]))}
		3:
			return {"value": int(target.emit_signal(sig, rest[0], rest[1], rest[2]))}
		_:
			return {"error": _err("scenario.argument_invalid", "emit_signal supports at most three arguments")}


func _emit_method_event(display_target: String, method: String, args: Array, result) -> void:
	_trace_lines.append(
		'{"v":1,"event":"method_called","target":'
		+ _js(display_target)
		+ ',"method":'
		+ _js(method)
		+ ',"args":'
		+ _js(_norm(args))
		+ ',"value":'
		+ _js(_norm(result))
		+ "}"
	)


func _parse_from_or_value_expr(step: Dictionary, action: String):
	if step.has("from") or step.has("from_var"):
		return _parse_named_expr(step, "from", action)
	return _parse_named_expr(step, "value", action)


func _object_var_call(name: String, method: String, args: Array):
	var target = _vars[name]
	_vars.erase(name)
	if not is_instance_valid(target):
		_vars[name] = target
		return {"error": _err("scenario.target_invalid", "scenario object is no longer valid")}
	if target is Window:
		var arg_error = _object_method_args_ok(target, method, args)
		if arg_error != null:
			_vars[name] = target
			return arg_error
		var window_result = target.callv(method, args)
		_vars[name] = target
		return {"value": window_result}
	if target is Node:
		var node_call = _node_call(target, method, args)
		_vars[name] = target
		return node_call
	var tilemap_object_call = _tilemap_object_call(target, method, args)
	if tilemap_object_call != null:
		_vars[name] = target
		return tilemap_object_call
	var arg_error = _object_method_args_ok(target, method, args)
	if arg_error != null:
		_vars[name] = target
		return arg_error
	if method == "emit_signal":
		var emit_result = _emit_signal_dynamic(target, args)
		_vars[name] = target
		return emit_result
	var result
	if target is ConfigFile and not _object_generic_method(method):
		var config_call = _call_config_file(target, method, args)
		_vars[name] = target
		return config_call
	if method == "duplicate" and args.size() == 1 and bool(args[0]):
		_vars[name] = target
		return {"error": _err("scenario.method_unsupported", "deep duplicate is not supported in this stage")}
	if method == "duplicate" and args.size() == 0:
		result = target.call("duplicate")
	elif target is ParticleProcessMaterial or target is GradientTexture1D:
		result = target.callv(method, _particle_resource_call_args(target, method, args))
	elif _animation_tree_resource_class(str(target.get_class())):
		result = target.callv(method, _animation_tree_resource_call_args(target, method, args))
	elif target is BaseMaterial3D:
		result = target.callv(method, _material3d_call_args(method, args))
	elif target is Environment:
		result = target.callv(method, _environment_call_args(method, args))
	elif target is ProceduralSkyMaterial:
		result = target.callv(method, _procedural_sky_call_args(method, args))
	else:
		result = target.callv(method, args)
	_vars[name] = target
	return {"value": result}


func _object_generic_method(method: String) -> bool:
	return method == "get_class" or method == "get_meta" or method == "set_meta" \
		or method == "has_meta" or method == "get_meta_list" \
		or method == "get_reference_count" or method == "reference" \
		or method == "unreference" or method == "init_ref" \
		or method == "is_class" or method == "has_method" \
		or method == "get" or method == "set" \
		or method == "call" or method == "callv" \
		or method == "add_user_signal" or method == "remove_user_signal" \
		or method == "has_signal" or method == "has_user_signal" \
		or method == "has_connections" or method == "connect" \
		or method == "disconnect" or method == "is_connected" \
		or method == "emit_signal" or method == "call_deferred" \
		or method == "is_queued_for_deletion" or method == "free"


func _window_property_allowed(prop: String) -> bool:
	return prop == "size" or prop == "position" or prop == "mode" \
		or prop == "title" or prop == "visible" or prop == "borderless" \
		or prop == "always_on_top" or prop == "unresizable" or prop == "current_screen"
	return false


func _window_method_allowed(method: String) -> bool:
	return method == "get_size" or method == "set_size" \
		or method == "get_position" or method == "set_position" \
		or method == "get_mode" or method == "set_mode" \
		or method == "get_title" or method == "set_title" \
		or method == "get_current_screen" or method == "is_visible" \
		or method == "show" or method == "hide" \
		or method == "has_focus" or method == "grab_focus" \
		or method == "move_to_center" or method == "request_attention" \
		or method == "get_window_id" or method == "get_mouse_position" \
		or method == "gui_release_focus" or method == "gui_get_focus_owner" \
		or method == "gui_get_hovered_control"


func _input_method_allowed(method: String) -> bool:
	return method == "is_key_pressed" or method == "is_physical_key_pressed" \
		or method == "is_key_label_pressed" or method == "is_mouse_button_pressed" \
		or method == "is_action_pressed" or method == "is_action_just_pressed" \
		or method == "is_action_just_released" or method == "get_action_strength" \
		or method == "get_action_raw_strength" or method == "get_axis" \
		or method == "get_vector" or method == "get_mouse_button_mask" \
		or method == "get_last_mouse_velocity" \
		or method == "get_last_mouse_screen_velocity" or method == "is_anything_pressed" \
		or method == "action_press" or method == "action_release"


func _input_map_method_allowed(method: String) -> bool:
	return method == "get_actions" or method == "has_action" \
		or method == "action_get_events" or method == "action_erase_events" \
		or method == "action_add_event" or method == "action_get_deadzone" \
		or method == "action_set_deadzone"


func _input_strict_string(value) -> bool:
	return typeof(value) == TYPE_STRING


func _input_strict_bool(value) -> bool:
	return typeof(value) == TYPE_BOOL


func _input_args_error(method: String, args: Array):
	if method == "is_anything_pressed" or method == "get_mouse_button_mask" \
			or method == "get_last_mouse_velocity" \
			or method == "get_last_mouse_screen_velocity":
		if args.size() != 0:
			return _err("scenario.argument_invalid", "Input." + method + " takes no arguments")
		return null
	if method == "is_key_pressed" or method == "is_physical_key_pressed" \
			or method == "is_key_label_pressed" or method == "is_mouse_button_pressed":
		if args.size() != 1 or not _is_integer(args[0]):
			return _err("scenario.argument_invalid", "Input." + method + " requires one integer argument")
		return null
	if method == "is_action_pressed" or method == "is_action_just_pressed" \
			or method == "is_action_just_released" or method == "get_action_strength" \
			or method == "get_action_raw_strength":
		if args.size() < 1 or args.size() > 2:
			return _err("scenario.argument_invalid", "Input." + method + " requires an action name and optional exact_match bool")
		if not _input_strict_string(args[0]):
			return _err("scenario.argument_invalid", "Input." + method + " argument 0 must be a string")
		if args.size() == 2 and not _input_strict_bool(args[1]):
			return _err("scenario.argument_invalid", "Input." + method + " argument 1 must be a bool")
		return null
	if method == "get_axis":
		if args.size() != 2 or not _input_strict_string(args[0]) or not _input_strict_string(args[1]):
			return _err("scenario.argument_invalid", "Input.get_axis requires two action names")
		return null
	if method == "get_vector":
		if args.size() < 4 or args.size() > 5:
			return _err("scenario.argument_invalid", "Input.get_vector requires four action names and an optional deadzone number")
		for i in range(0, 4):
			if not _input_strict_string(args[i]):
				return _err("scenario.argument_invalid", "Input.get_vector argument " + str(i) + " must be a string")
		if args.size() == 5:
			if not _is_number(args[4]):
				return _err("scenario.argument_invalid", "Input.get_vector argument 4 must be a number")
			if not is_finite(float(args[4])):
				return _err("scenario.argument_invalid", "Input.get_vector deadzone must be a finite number")
		return null
	if method == "action_press":
		if args.size() < 1 or args.size() > 2:
			return _err("scenario.argument_invalid", "Input.action_press requires an action name and optional strength number")
		if not _input_strict_string(args[0]):
			return _err("scenario.argument_invalid", "Input.action_press argument 0 must be a string")
		if args.size() == 2:
			if not _is_number(args[1]):
				return _err("scenario.argument_invalid", "Input.action_press argument 1 must be a number")
			if not is_finite(float(args[1])):
				return _err("scenario.argument_invalid", "Input.action_press strength must be a finite number")
		return null
	if method == "action_release":
		if args.size() != 1 or not _input_strict_string(args[0]):
			return _err("scenario.argument_invalid", "Input.action_release requires one string argument")
		return null
	return null


func _input_map_args_error(method: String, args: Array):
	if method == "get_actions":
		if args.size() != 0:
			return _err("scenario.argument_invalid", "InputMap.get_actions takes no arguments")
		return null
	if method == "has_action" or method == "action_get_deadzone" \
		or method == "action_get_events" or method == "action_erase_events":
		if args.size() != 1 or not _input_strict_string(args[0]):
			return _err("scenario.argument_invalid", "InputMap." + method + " requires one string argument")
		return null
	if method == "action_add_event":
		if args.size() != 2 or not _input_strict_string(args[0]) or not (args[1] is InputEvent):
			return _err("scenario.argument_invalid", "InputMap.action_add_event requires an action name and an InputEvent")
		return null
	if method == "action_set_deadzone":
		if args.size() != 2 or not _input_strict_string(args[0]) or not _is_number(args[1]):
			return _err("scenario.argument_invalid", "InputMap.action_set_deadzone requires an action name and a number")
		if not is_finite(float(args[1])):
			return _err("scenario.argument_invalid", "InputMap.action_set_deadzone deadzone must be a finite number")
		return null
	return null


func _audio_server_method_allowed(method: String) -> bool:
	return method == "get_bus_count" or method == "get_bus_index" \
		or method == "get_bus_name" or method == "get_bus_send" \
		or method == "set_bus_name" or method == "set_bus_count" \
		or method == "set_bus_send" or method == "get_bus_volume_db" \
		or method == "set_bus_volume_db" or method == "get_bus_volume_linear" \
		or method == "set_bus_volume_linear" or method == "set_bus_mute" \
		or method == "is_bus_mute" or method == "set_bus_solo" \
		or method == "is_bus_solo" or method == "set_bus_bypass_effects" \
		or method == "is_bus_bypassing_effects" or method == "add_bus" \
		or method == "remove_bus" or method == "move_bus" \
		or method == "set_bus_layout" or method == "generate_bus_layout"


func _is_boolish(value) -> bool:
	return typeof(value) == TYPE_BOOL or typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT


func _is_stringish(value) -> bool:
	return typeof(value) == TYPE_STRING or typeof(value) == TYPE_STRING_NAME or typeof(value) == TYPE_NODE_PATH


func _audio_server_args_error(method: String, args: Array):
	if method == "get_bus_count" or method == "generate_bus_layout":
		if args.size() != 0:
			return _err("scenario.argument_invalid", "AudioServer." + method + " takes no arguments")
		return null
	if method == "get_bus_index":
		if args.size() != 1 or not _is_stringish(args[0]):
			return _err("scenario.argument_invalid", "AudioServer.get_bus_index requires one string argument")
		return null
	if method == "set_bus_count":
		if args.size() != 1 or not _is_integer(args[0]):
			return _err("scenario.argument_invalid", "AudioServer.set_bus_count requires one integer argument")
		return null
	if method == "add_bus":
		if args.size() > 1 or (args.size() == 1 and not _is_integer(args[0])):
			return _err("scenario.argument_invalid", "AudioServer.add_bus accepts one integer argument")
		return null
	if method == "set_bus_layout":
		if args.size() != 1:
			return _err("scenario.argument_invalid", "AudioServer.set_bus_layout requires one argument")
		if args[0] != null and not (args[0] is AudioBusLayout):
			return _err("scenario.argument_invalid", "AudioServer.set_bus_layout requires an AudioBusLayout resource")
		return null
	if method == "set_bus_name" or method == "set_bus_send":
		if args.size() != 2 or not _is_integer(args[0]) or not _is_stringish(args[1]):
			return _err("scenario.argument_invalid", "AudioServer." + method + " requires an integer bus index and a string")
		return null
	if method == "set_bus_volume_db" or method == "set_bus_volume_linear":
		if args.size() != 2 or not _is_integer(args[0]) or not _is_number(args[1]):
			return _err("scenario.argument_invalid", "AudioServer." + method + " requires an integer bus index and a number")
		return null
	if method == "set_bus_mute" or method == "set_bus_solo" or method == "set_bus_bypass_effects":
		if args.size() != 2 or not _is_integer(args[0]) or not _is_boolish(args[1]):
			return _err("scenario.argument_invalid", "AudioServer." + method + " requires an integer bus index and a bool")
		return null
	if method == "move_bus":
		if args.size() != 2 or not _is_integer(args[0]) or not _is_integer(args[1]):
			return _err("scenario.argument_invalid", "AudioServer.move_bus requires two integer arguments")
		return null
	# One integer bus-index getter/remover.
	if args.size() != 1 or not _is_integer(args[0]):
		return _err("scenario.argument_invalid", "AudioServer." + method + " requires one integer argument")
	return null


func _display_server_method_allowed(method: String) -> bool:
	return method == "get_name" or method == "has_feature" \
		or method == "get_primary_screen" or method == "get_screen_count" \
		or method == "screen_get_size" or method == "screen_get_position" \
		or method == "screen_get_scale" or method == "window_get_size" \
		or method == "window_set_size" or method == "window_get_position" \
		or method == "window_set_position" or method == "window_get_mode" \
		or method == "window_set_mode" or method == "window_set_title" \
		or method == "window_get_current_screen" or method == "window_is_focused" \
		or method == "window_can_draw" or method == "window_request_attention"


func _reflection_property_allowed(target, prop: String) -> bool:
	if prop.begins_with("metadata/"):
		return prop.length() > 9
	if target is SceneTree:
		return prop == "paused"
	if target is Window:
		return _window_property_allowed(prop)
	if str(target.get_class()) == "DisplayServer":
		return false
	if str(target.get_class()) == "AudioServer":
		return prop == "bus_count"
	if str(target.get_class()) == "Input":
		return prop == "mouse_mode"
	if target is Node:
		return prop == "script" or _script_property_allowed(target, prop)
	if not (target is Resource):
		return false
	var cls_name := str(target.get_class())
	if not _resource_class_supported(cls_name):
		return false
	return _resource_property_allowed(cls_name, prop) or _script_property_allowed(target, prop)


func _gradient_only_method(method: String) -> bool:
	return method == "get_offsets" or method == "set_offsets" \
		or method == "get_colors" or method == "set_colors" \
		or method == "get_interpolation_mode" or method == "set_interpolation_mode" \
		or method == "get_interpolation_color_space" or method == "set_interpolation_color_space"


func _particle_material_method_supported(method: String) -> bool:
	return method in [
		"get_direction", "set_direction", "get_spread", "set_spread",
		"get_flatness", "set_flatness", "get_param_min", "set_param_min",
		"get_param_max", "set_param_max", "get_param_texture",
		"set_param_texture", "get_color", "set_color", "get_color_ramp",
		"set_color_ramp", "get_color_initial_ramp", "set_color_initial_ramp",
		"get_alpha_curve", "set_alpha_curve", "get_emission_curve",
		"set_emission_curve", "get_particle_flag", "set_particle_flag",
		"get_lifetime_randomness", "set_lifetime_randomness", "get_gravity",
		"set_gravity", "get_emission_shape", "set_emission_shape",
		"get_emission_sphere_radius", "set_emission_sphere_radius",
		"get_emission_box_extents", "set_emission_box_extents",
		"get_emission_shape_offset", "set_emission_shape_offset",
		"get_emission_shape_scale", "set_emission_shape_scale",
		"get_emission_ring_radius", "set_emission_ring_radius",
		"get_emission_ring_inner_radius", "set_emission_ring_inner_radius",
	]


func _particle_material_method_error(method: String, args: Array):
	var no_args := [
		"get_direction", "get_spread", "get_flatness", "get_color",
		"get_color_ramp", "get_color_initial_ramp", "get_alpha_curve",
		"get_emission_curve", "get_lifetime_randomness", "get_gravity",
		"get_emission_shape", "get_emission_sphere_radius",
		"get_emission_box_extents", "get_emission_shape_offset",
		"get_emission_shape_scale", "get_emission_ring_radius",
		"get_emission_ring_inner_radius",
	]
	if method in no_args:
		if args.size() != 0:
			return _err("scenario.argument_invalid", "method '" + method + "' takes no arguments")
		return null
	if method in ["get_param_min", "get_param_max", "get_param_texture",
			"get_particle_flag"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one integer argument")
		return null
	if method in ["set_direction", "set_gravity", "set_emission_box_extents",
			"set_emission_shape_offset", "set_emission_shape_scale"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_VECTOR3:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one Vector3 argument")
		return null
	if method in ["set_spread", "set_flatness", "set_lifetime_randomness",
			"set_emission_sphere_radius", "set_emission_ring_radius",
			"set_emission_ring_inner_radius"]:
		if args.size() != 1 or (typeof(args[0]) != TYPE_INT and typeof(args[0]) != TYPE_FLOAT):
			return _err("scenario.argument_invalid", "method '" + method + "' requires one number argument")
		return null
	if method in ["set_param_min", "set_param_max"]:
		if args.size() != 2 or typeof(args[0]) != TYPE_INT or (typeof(args[1]) != TYPE_INT and typeof(args[1]) != TYPE_FLOAT):
			return _err("scenario.argument_invalid", "method '" + method + "' requires an integer parameter and a number")
		return null
	if method == "set_param_texture":
		if args.size() != 2 or typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", "set_param_texture requires an integer parameter and a Texture2D")
		if args[1] != null and not (args[1] is Texture2D):
			return _err("scenario.argument_invalid", "set_param_texture argument 1 must be a Texture2D or null")
		return null
	if method == "set_color":
		if args.size() != 1 or typeof(args[0]) != TYPE_COLOR:
			return _err("scenario.argument_invalid", "set_color requires one Color argument")
		return null
	if method in ["set_color_ramp", "set_color_initial_ramp", "set_alpha_curve",
			"set_emission_curve"]:
		if args.size() != 1:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one argument")
		if args[0] != null and not (args[0] is Texture2D):
			return _err("scenario.argument_invalid", method + " requires a Texture2D or null")
		return null
	if method == "set_emission_shape":
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", "set_emission_shape requires one integer argument")
		return null
	if method == "set_particle_flag":
		if args.size() != 2 or typeof(args[0]) != TYPE_INT or typeof(args[1]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "set_particle_flag requires an integer flag and a bool")
		return null
	return _err("scenario.method_unsupported", "method '" + method + "' is not supported on ParticleProcessMaterial")


func _gradient_texture_method_supported(method: String) -> bool:
	return method in ["get_gradient", "set_gradient", "set_width", "set_use_hdr", "is_using_hdr"]


func _gradient_texture_method_error(method: String, args: Array):
	if method == "get_gradient" or method == "is_using_hdr":
		if args.size() != 0:
			return _err("scenario.argument_invalid", "method '" + method + "' takes no arguments")
		return null
	if method == "set_gradient":
		if args.size() != 1 or (args[0] != null and not (args[0] is Gradient)):
			return _err("scenario.argument_invalid", "set_gradient requires a Gradient or null")
		return null
	if method == "set_width":
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", "set_width requires one integer argument")
		return null
	if method == "set_use_hdr":
		if args.size() != 1 or typeof(args[0]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "set_use_hdr requires one bool argument")
		return null
	return null


func _particle_resource_call_args(target, method: String, args: Array) -> Array:
	var call_args := args.duplicate()
	if target is ParticleProcessMaterial:
		if method in ["get_param_min", "get_param_max", "get_param_texture",
				"get_particle_flag", "set_emission_shape"] and call_args.size() >= 1:
			call_args[0] = int(args[0])
		elif method in ["set_param_min", "set_param_max"] and call_args.size() == 2:
			call_args[0] = int(args[0])
			call_args[1] = float(args[1])
		elif method == "set_param_texture" and call_args.size() == 2:
			call_args[0] = int(args[0])
		elif method in ["set_spread", "set_flatness", "set_lifetime_randomness",
				"set_emission_sphere_radius", "set_emission_ring_radius",
				"set_emission_ring_inner_radius"] and call_args.size() == 1:
			call_args[0] = float(args[0])
		elif method == "set_particle_flag" and call_args.size() == 2:
			call_args[0] = int(args[0])
			call_args[1] = bool(args[1])
	elif target is GradientTexture1D and method == "set_width" and call_args.size() == 1:
		call_args[0] = int(args[0])
	return call_args


func _curve_method_supported(cls_name: String, method: String) -> bool:
	if cls_name == "Curve":
		return method == "add_point" or method == "remove_point" or method == "clear_points" \
			or method == "get_point_count" or method == "set_point_count" \
			or method == "get_point_position" or method == "set_point_value" \
			or method == "set_point_offset" or method == "sample" or method == "sample_baked" \
			or method == "get_point_left_tangent" or method == "get_point_right_tangent" \
			or method == "get_point_left_mode" or method == "get_point_right_mode" \
			or method == "set_point_left_tangent" or method == "set_point_right_tangent" \
			or method == "set_point_left_mode" or method == "set_point_right_mode" \
			or method == "get_min_value" or method == "set_min_value" \
			or method == "get_max_value" or method == "set_max_value" \
			or method == "get_value_range" or method == "get_min_domain" \
			or method == "set_min_domain" or method == "get_max_domain" \
			or method == "set_max_domain" or method == "get_domain_range" \
			or method == "clean_dupes" or method == "bake" \
			or method == "get_bake_resolution" or method == "set_bake_resolution" \
			or method == "_get_data" or method == "_set_data"
	if cls_name == "Curve2D":
		return method == "add_point" or method == "remove_point" or method == "clear_points" \
			or method == "get_point_count" or method == "set_point_count" \
			or method == "get_point_position" or method == "set_point_position" \
			or method == "get_point_in" or method == "set_point_in" \
			or method == "get_point_out" or method == "set_point_out" \
			or method == "sample" or method == "samplef" or method == "sample_baked" \
			or method == "sample_baked_with_rotation" or method == "get_baked_length" \
			or method == "get_baked_points" or method == "get_closest_point" \
			or method == "get_closest_offset" or method == "tessellate" \
			or method == "tessellate_even_length" or method == "get_bake_interval" \
			or method == "set_bake_interval" or method == "_get_data" or method == "_set_data"
	if cls_name == "Curve3D":
		return method == "add_point" or method == "remove_point" or method == "clear_points" \
			or method == "get_point_count" or method == "set_point_count" \
			or method == "get_point_position" or method == "set_point_position" \
			or method == "get_point_in" or method == "set_point_in" \
			or method == "get_point_out" or method == "set_point_out" \
			or method == "get_point_tilt" or method == "set_point_tilt" \
			or method == "sample" or method == "samplef" or method == "sample_baked" \
			or method == "sample_baked_with_rotation" or method == "get_baked_length" \
			or method == "get_baked_points" or method == "get_baked_tilts" \
			or method == "get_baked_up_vectors" or method == "get_closest_point" \
			or method == "get_closest_offset" or method == "tessellate" \
			or method == "tessellate_even_length" or method == "get_bake_interval" \
			or method == "set_bake_interval" or method == "set_closed" or method == "is_closed" \
			or method == "set_up_vector_enabled" or method == "is_up_vector_enabled" \
			or method == "_get_data" or method == "_set_data"
	if cls_name == "CurveTexture":
		return method == "set_width" or method == "set_texture_mode" or method == "get_texture_mode" \
			or method == "set_curve" or method == "get_curve"
	if cls_name == "CurveXYZTexture":
		return method == "set_width" or method == "set_curve_x" or method == "get_curve_x" \
			or method == "set_curve_y" or method == "get_curve_y" \
			or method == "set_curve_z" or method == "get_curve_z"
	return false


func _scene_tree_only_method(method: String) -> bool:
	return method == "set_pause" or method == "is_paused" \
		or method == "get_frame" or method == "get_node_count" \
		or method == "get_root"


func _nav_node_property_kind(cls_name: String, prop: String) -> String:
	if cls_name == "Node3D":
		if prop in ["position", "rotation", "rotation_degrees", "scale", "transform", "global_position", "global_transform", "rotation_order"]:
			return "any"
	elif cls_name == "NavigationRegion3D":
		if prop in ["enabled", "use_edge_connections", "navigation_layers", "enter_cost", "travel_cost", "navigation_mesh"]:
			return "any"
	elif cls_name == "NavigationAgent3D":
		if prop in ["target_position", "path_desired_distance", "target_desired_distance", "path_height_offset", "path_max_distance", "navigation_layers", "pathfinding_algorithm", "path_postprocessing", "path_metadata_flags", "simplify_path", "simplify_epsilon", "path_return_max_length", "path_return_max_radius", "path_search_max_polygons", "path_search_max_distance", "avoidance_enabled", "velocity", "height", "radius", "neighbor_distance", "max_neighbors", "time_horizon_agents", "time_horizon_obstacles", "max_speed", "use_3d_avoidance", "keep_y_velocity", "avoidance_layers", "avoidance_mask", "avoidance_priority"]:
			return "any"
	elif cls_name == "NavigationObstacle3D":
		if prop in ["radius", "height", "vertices", "affect_navigation_mesh", "carve_navigation_mesh", "avoidance_enabled", "velocity", "avoidance_layers", "use_3d_avoidance"]:
			return "any"
	elif cls_name == "NavigationLink3D":
		if prop in ["enabled", "bidirectional", "navigation_layers", "start_position", "end_position", "enter_cost", "travel_cost"]:
			return "any"
	elif cls_name == "NavigationRegion2D":
		if prop in ["enabled", "use_edge_connections", "navigation_layers", "enter_cost", "travel_cost", "navigation_polygon"]:
			return "any"
	elif cls_name == "NavigationAgent2D":
		if prop in ["target_position", "path_desired_distance", "target_desired_distance", "path_max_distance", "navigation_layers", "pathfinding_algorithm", "path_postprocessing", "path_metadata_flags", "simplify_path", "simplify_epsilon", "path_return_max_length", "path_return_max_radius", "path_search_max_polygons", "path_search_max_distance", "avoidance_enabled", "velocity", "radius", "neighbor_distance", "max_neighbors", "time_horizon_agents", "time_horizon_obstacles", "max_speed", "avoidance_layers", "avoidance_mask", "avoidance_priority"]:
			return "any"
	elif cls_name == "NavigationObstacle2D":
		if prop in ["radius", "vertices", "affect_navigation_mesh", "carve_navigation_mesh", "avoidance_enabled", "velocity", "avoidance_layers"]:
			return "any"
	elif cls_name == "NavigationLink2D":
		if prop in ["enabled", "bidirectional", "navigation_layers", "start_position", "end_position", "enter_cost", "travel_cost"]:
			return "any"
	return ""


func _nav_class_method_supported(cls_name: String, method: String) -> bool:
	if cls_name == "Node3D":
		return method in ["get_position", "set_position", "get_rotation", "set_rotation", "get_rotation_degrees", "set_rotation_degrees", "get_scale", "set_scale", "get_transform", "set_transform", "get_global_position", "set_global_position", "get_global_transform", "set_global_transform", "get_rotation_order", "to_global", "to_local"]
	if cls_name == "NavigationRegion3D":
		return method in ["get_rid", "get_region_rid", "get_navigation_mesh", "is_enabled", "get_use_edge_connections", "get_navigation_layers", "get_enter_cost", "get_travel_cost", "get_navigation_map", "get_navigation_layer_value", "set_enabled", "set_use_edge_connections", "set_navigation_layers", "set_navigation_layer_value", "set_enter_cost", "set_travel_cost", "set_navigation_map", "set_navigation_mesh", "get_bounds", "is_baking"]
	if cls_name == "NavigationAgent3D":
		return method in ["get_rid", "get_target_position", "get_path_desired_distance", "get_target_desired_distance", "get_path_height_offset", "get_path_max_distance", "get_navigation_layers", "get_pathfinding_algorithm", "get_path_postprocessing", "get_path_metadata_flags", "get_simplify_path", "get_simplify_epsilon", "get_path_return_max_length", "get_path_return_max_radius", "get_path_search_max_polygons", "get_path_search_max_distance", "get_avoidance_enabled", "get_velocity", "get_height", "get_radius", "get_neighbor_distance", "get_max_neighbors", "get_time_horizon_agents", "get_time_horizon_obstacles", "get_max_speed", "get_use_3d_avoidance", "get_keep_y_velocity", "get_avoidance_layers", "get_avoidance_mask", "get_avoidance_priority", "get_navigation_map", "get_navigation_layer_value", "get_avoidance_layer_value", "get_avoidance_mask_value", "get_current_navigation_path", "get_current_navigation_path_index", "get_current_navigation_result", "get_final_position", "get_next_path_position", "distance_to_target", "is_target_reached", "get_path_length", "set_avoidance_enabled", "set_path_desired_distance", "set_target_desired_distance", "set_height", "set_path_height_offset", "set_use_3d_avoidance", "set_keep_y_velocity", "set_neighbor_distance", "set_max_neighbors", "set_time_horizon_agents", "set_time_horizon_obstacles", "set_max_speed", "set_path_max_distance", "set_navigation_layers", "set_navigation_layer_value", "set_target_position", "set_avoidance_layers", "set_avoidance_layer_value", "set_avoidance_mask", "set_avoidance_mask_value", "set_avoidance_priority", "set_navigation_map", "set_pathfinding_algorithm", "set_path_postprocessing", "set_path_metadata_flags", "set_simplify_path", "set_simplify_epsilon", "set_path_return_max_length", "set_path_return_max_radius", "set_path_search_max_polygons", "set_path_search_max_distance"]
	if cls_name == "NavigationObstacle3D":
		return method in ["get_rid", "get_radius", "get_height", "get_vertices", "get_affect_navigation_mesh", "get_carve_navigation_mesh", "get_avoidance_enabled", "get_velocity", "get_avoidance_layers", "get_use_3d_avoidance", "get_navigation_map", "get_avoidance_layer_value", "set_navigation_map", "set_radius", "set_height", "set_vertices", "set_affect_navigation_mesh", "set_carve_navigation_mesh", "set_avoidance_enabled", "set_velocity", "set_avoidance_layers", "set_avoidance_layer_value", "set_use_3d_avoidance"]
	if cls_name == "NavigationLink3D":
		return method in ["get_rid", "is_enabled", "is_bidirectional", "get_navigation_layers", "get_start_position", "get_end_position", "get_global_start_position", "get_global_end_position", "get_enter_cost", "get_travel_cost", "get_navigation_map", "get_navigation_layer_value", "set_navigation_map", "set_enabled", "set_bidirectional", "set_navigation_layers", "set_navigation_layer_value", "set_start_position", "set_end_position", "set_global_start_position", "set_global_end_position", "set_enter_cost", "set_travel_cost"]
	if cls_name == "NavigationRegion2D":
		return method in ["get_rid", "get_region_rid", "get_navigation_polygon", "is_enabled", "get_use_edge_connections", "get_navigation_layers", "get_enter_cost", "get_travel_cost", "get_navigation_map", "get_navigation_layer_value", "set_enabled", "set_use_edge_connections", "set_navigation_layers", "set_navigation_layer_value", "set_enter_cost", "set_travel_cost", "set_navigation_map", "set_navigation_polygon"]
	if cls_name == "NavigationAgent2D":
		return method in ["get_rid", "get_target_position", "get_path_desired_distance", "get_target_desired_distance", "get_path_max_distance", "get_navigation_layers", "get_pathfinding_algorithm", "get_path_postprocessing", "get_path_metadata_flags", "get_simplify_path", "get_simplify_epsilon", "get_path_return_max_length", "get_path_return_max_radius", "get_path_search_max_polygons", "get_path_search_max_distance", "get_avoidance_enabled", "get_velocity", "get_radius", "get_neighbor_distance", "get_max_neighbors", "get_time_horizon_agents", "get_time_horizon_obstacles", "get_max_speed", "get_avoidance_layers", "get_avoidance_mask", "get_avoidance_priority", "get_navigation_map", "get_navigation_layer_value", "get_avoidance_layer_value", "get_avoidance_mask_value", "set_target_position", "set_navigation_map"]
	if cls_name == "NavigationObstacle2D":
		return method in ["get_rid", "get_radius", "get_vertices", "get_affect_navigation_mesh", "get_carve_navigation_mesh", "get_avoidance_enabled", "get_velocity", "get_avoidance_layers", "get_navigation_map", "get_avoidance_layer_value", "set_navigation_map"]
	if cls_name == "NavigationLink2D":
		return method in ["get_rid", "is_enabled", "is_bidirectional", "get_navigation_layers", "get_start_position", "get_end_position", "get_global_start_position", "get_global_end_position", "get_enter_cost", "get_travel_cost", "get_navigation_map", "get_navigation_layer_value", "set_navigation_map"]
	return false


func _nav_object_method_supported(target, method: String) -> bool:
	var cls_name := str(target.get_class())
	if cls_name == "NavigationServer3D" or target == NavigationServer3D:
		return method in ["get_maps", "map_create", "free_rid", "map_set_active", "map_is_active", "map_set_up", "map_get_up", "map_set_cell_size", "map_get_cell_size", "map_set_cell_height", "map_get_cell_height", "map_set_use_edge_connections", "map_get_use_edge_connections", "map_set_edge_connection_margin", "map_get_edge_connection_margin", "map_set_link_connection_radius", "map_get_link_connection_radius", "map_set_use_async_iterations", "map_get_use_async_iterations", "map_force_update", "map_get_iteration_id", "map_get_path", "map_get_closest_point", "map_get_closest_point_normal", "map_get_closest_point_owner", "map_get_closest_point_to_segment", "map_get_regions", "map_get_links", "map_get_agents", "map_get_obstacles", "query_path", "bake_from_source_geometry_data"]
	if cls_name == "NavigationMesh":
		return method in ["get_vertices", "set_vertices", "get_polygons", "set_polygons", "get_polygon_count", "get_polygon", "add_polygon", "clear_polygons", "clear", "_get_polygons", "_set_polygons", "get_cell_size", "set_cell_size", "get_agent_max_slope", "set_agent_max_slope"]
	if cls_name == "NavigationMeshSourceGeometryData3D":
		return method in ["get_vertices", "set_vertices", "get_indices", "set_indices", "append_arrays", "clear", "has_data", "add_faces", "merge", "get_bounds"]
	if cls_name == "NavigationPathQueryParameters3D":
		return method.begins_with("get_") or method.begins_with("set_")
	if cls_name == "NavigationPathQueryResult3D":
		return method in ["get_path", "set_path", "get_path_types", "set_path_types", "get_path_rids", "set_path_rids", "get_path_owner_ids", "set_path_owner_ids", "get_path_length", "set_path_length", "reset"]
	if cls_name == "NavigationServer2D" or target == NavigationServer2D:
		return method in ["get_maps", "map_create", "free_rid", "map_set_active", "map_is_active", "map_set_cell_size", "map_get_cell_size", "map_set_use_edge_connections", "map_get_use_edge_connections", "map_set_edge_connection_margin", "map_get_edge_connection_margin", "map_set_link_connection_radius", "map_get_link_connection_radius", "map_set_use_async_iterations", "map_get_use_async_iterations", "map_force_update", "map_get_iteration_id", "map_get_path", "map_get_closest_point", "map_get_closest_point_owner", "map_get_regions", "map_get_links", "map_get_agents", "map_get_obstacles", "query_path"]
	if cls_name == "NavigationPolygon":
		return method in ["get_vertices", "set_vertices", "get_polygon_count", "get_polygon", "add_polygon", "clear_polygons", "clear", "_get_polygons", "_set_polygons"]
	if cls_name == "NavigationPathQueryParameters2D":
		return method.begins_with("get_") or method.begins_with("set_")
	if cls_name == "NavigationPathQueryResult2D":
		return method in ["get_path", "set_path", "get_path_types", "set_path_types", "get_path_rids", "set_path_rids", "get_path_owner_ids", "set_path_owner_ids", "get_path_length", "set_path_length", "reset"]
	return false


func _physics3d_object_method_allowed(target, method: String) -> bool:
	if target is World3D:
		return method == "get_direct_space_state"
	if target is PhysicsDirectSpaceState3D:
		return method in ["intersect_ray", "intersect_point", "intersect_shape", "collide_shape", "get_rest_info"]
	if target is PhysicsRayQueryParameters3D:
		return method in ["set_from", "get_from", "set_to", "get_to", "set_collision_mask", "get_collision_mask", "set_exclude", "get_exclude", "set_collide_with_bodies", "is_collide_with_bodies_enabled", "set_collide_with_areas", "is_collide_with_areas_enabled", "set_hit_from_inside", "is_hit_from_inside_enabled", "set_hit_back_faces", "is_hit_back_faces_enabled"]
	if target is PhysicsShapeQueryParameters3D:
		return method in ["set_shape", "get_shape", "set_transform", "get_transform", "set_motion", "get_motion", "set_margin", "get_margin", "set_collision_mask", "get_collision_mask", "set_exclude", "get_exclude", "set_collide_with_bodies", "is_collide_with_bodies_enabled", "set_collide_with_areas", "is_collide_with_areas_enabled"]
	if target is PhysicsPointQueryParameters3D:
		return method in ["set_position", "get_position", "set_collision_mask", "get_collision_mask", "set_exclude", "get_exclude", "set_collide_with_bodies", "is_collide_with_bodies_enabled", "set_collide_with_areas", "is_collide_with_areas_enabled"]
	if target is KinematicCollision3D:
		return method in ["get_travel", "get_remainder", "get_depth", "get_collision_count", "get_position", "get_normal", "get_angle", "get_local_shape", "get_collider", "get_collider_id", "get_collider_shape", "get_collider_shape_index", "get_collider_velocity"]
	return false




func _mesh3d_method_supported(cls_name: String, method: String) -> bool:
	if method in ["get_surface_count", "get_aabb", "surface_get_arrays", "surface_set_material", "surface_get_material"]:
		return true
	if cls_name == "ArrayMesh":
		return method in ["add_surface_from_arrays", "clear_surfaces", "surface_get_array_len", "surface_get_array_index_len", "surface_get_primitive_type"]
	if cls_name == "BoxMesh":
		return method in ["set_material", "get_material", "get_mesh_arrays", "set_custom_aabb", "get_custom_aabb", "set_flip_faces", "get_flip_faces", "set_size", "get_size", "set_subdivide_width", "get_subdivide_width", "set_subdivide_height", "get_subdivide_height", "set_subdivide_depth", "get_subdivide_depth"]
	if cls_name == "SphereMesh":
		return method in ["set_material", "get_material", "get_mesh_arrays", "set_custom_aabb", "get_custom_aabb", "set_flip_faces", "get_flip_faces", "set_radius", "get_radius", "set_height", "get_height", "set_radial_segments", "get_radial_segments", "set_rings", "get_rings", "set_is_hemisphere", "get_is_hemisphere"]
	if cls_name == "PlaneMesh" or cls_name == "QuadMesh":
		return method in ["set_material", "get_material", "get_mesh_arrays", "set_custom_aabb", "get_custom_aabb", "set_flip_faces", "get_flip_faces", "set_size", "get_size", "set_subdivide_width", "get_subdivide_width", "set_subdivide_depth", "get_subdivide_depth", "set_center_offset", "get_center_offset", "set_orientation", "get_orientation"]
	if cls_name == "CapsuleMesh":
		return method in ["set_material", "get_material", "get_mesh_arrays", "set_custom_aabb", "get_custom_aabb", "set_flip_faces", "get_flip_faces", "set_radius", "get_radius", "set_height", "get_height", "set_radial_segments", "get_radial_segments", "set_rings", "get_rings"]
	if cls_name == "CylinderMesh":
		return method in ["set_material", "get_material", "get_mesh_arrays", "set_custom_aabb", "get_custom_aabb", "set_flip_faces", "get_flip_faces", "set_top_radius", "get_top_radius", "set_bottom_radius", "get_bottom_radius", "set_height", "get_height", "set_radial_segments", "get_radial_segments", "set_rings", "get_rings", "set_cap_top", "is_cap_top", "set_cap_bottom", "is_cap_bottom"]
	return false


func _mesh3d_method_args_error(cls_name: String, method: String, args: Array):
	if method in ["get_surface_count", "get_aabb", "clear_surfaces", "get_material", "get_mesh_arrays", "get_custom_aabb", "get_flip_faces", "get_size", "get_subdivide_width", "get_subdivide_height", "get_subdivide_depth", "get_radius", "get_height", "get_radial_segments", "get_rings", "get_is_hemisphere", "get_center_offset", "get_orientation", "get_top_radius", "get_bottom_radius", "is_cap_top", "is_cap_bottom"]:
		if args.size() != 0:
			return _err("scenario.argument_invalid", "method '" + method + "' takes no arguments")
		return null
	if method == "set_size":
		if cls_name == "BoxMesh":
			if args.size() != 1 or typeof(args[0]) != TYPE_VECTOR3:
				return _err("scenario.argument_invalid", "BoxMesh.set_size requires one Vector3 argument")
			return null
		if args.size() != 1 or typeof(args[0]) != TYPE_VECTOR2:
			return _err("scenario.argument_invalid", "PlaneMesh.set_size requires one Vector2 argument")
		return null
	if method in ["set_subdivide_width", "set_subdivide_height", "set_subdivide_depth", "set_radial_segments", "set_rings", "set_orientation"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one integer argument")
		return null
	if method in ["set_radius", "set_height", "set_top_radius", "set_bottom_radius"]:
		if args.size() != 1 or (typeof(args[0]) != TYPE_INT and typeof(args[0]) != TYPE_FLOAT):
			return _err("scenario.argument_invalid", "method '" + method + "' requires one number argument")
		return null
	if method in ["set_is_hemisphere", "set_cap_top", "set_cap_bottom"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one bool argument")
		return null
	if method == "set_center_offset":
		if args.size() != 1 or typeof(args[0]) != TYPE_VECTOR3:
			return _err("scenario.argument_invalid", "set_center_offset requires one Vector3 argument")
		return null
	if method in ["surface_get_arrays", "surface_get_material", "surface_get_array_len", "surface_get_array_index_len", "surface_get_primitive_type"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", "method '" + method + "' requires one integer surface argument")
		return null
	if method == "surface_set_material":
		if args.size() != 2 or typeof(args[0]) != TYPE_INT or (args[1] != null and not (args[1] is Material)):
			return _err("scenario.argument_invalid", "surface_set_material requires an integer surface and a Material or null")
		return null
	if method == "set_material":
		if args.size() != 1 or (args[0] != null and not (args[0] is Material)):
			return _err("scenario.argument_invalid", "set_material requires a Material or null")
		return null
	if method == "set_flip_faces":
		if args.size() != 1 or typeof(args[0]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "set_flip_faces requires one bool argument")
		return null
	if method == "set_custom_aabb":
		if args.size() != 1 or typeof(args[0]) != TYPE_AABB:
			return _err("scenario.argument_invalid", "set_custom_aabb requires one AABB argument")
		return null
	if method == "add_surface_from_arrays":
		if args.size() != 2 or typeof(args[0]) != TYPE_INT or typeof(args[1]) != TYPE_ARRAY:
			return _err("scenario.argument_invalid", "add_surface_from_arrays requires a primitive integer and an arrays Array")
		return null
	return null


func _material3d_method_allowed(method: String) -> bool:
	return method in [
		"get_albedo", "set_albedo", "get_transparency", "set_transparency",
		"get_shading_mode", "set_shading_mode", "get_cull_mode", "set_cull_mode",
		"get_metallic", "set_metallic", "get_roughness", "set_roughness",
		"get_emission", "set_emission", "get_emission_energy_multiplier",
		"set_emission_energy_multiplier", "get_emission_intensity",
		"set_emission_intensity", "get_texture", "set_texture",
		"get_feature", "set_feature",
	]


func _is_number_arg(value) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT


func _material3d_method_args_error(method: String, args: Array):
	if method in ["get_albedo", "get_transparency", "get_shading_mode", "get_cull_mode", "get_metallic", "get_roughness", "get_emission", "get_emission_energy_multiplier", "get_emission_intensity"]:
		if args.size() != 0:
			return _err("scenario.argument_invalid", method + " takes no arguments")
		return null
	if method in ["get_texture", "get_feature"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", method + " requires one integer argument")
		return null
	if method == "set_texture":
		if args.size() != 2 or typeof(args[0]) != TYPE_INT or (args[1] != null and not (args[1] is Texture2D)):
			return _err("scenario.argument_invalid", "set_texture requires an integer parameter and a Texture2D or null")
		return null
	if method == "set_feature":
		if args.size() != 2 or typeof(args[0]) != TYPE_INT or typeof(args[1]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "set_feature requires an integer feature and a bool")
		return null
	if method in ["set_albedo", "set_emission"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_COLOR:
			return _err("scenario.argument_invalid", method + " requires one Color argument")
		return null
	if method in ["set_transparency", "set_shading_mode", "set_cull_mode"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", method + " requires one integer argument")
		return null
	if method in ["set_metallic", "set_roughness", "set_emission_energy_multiplier", "set_emission_intensity"]:
		if args.size() != 1 or not _is_number_arg(args[0]):
			return _err("scenario.argument_invalid", method + " requires one number argument")
		return null
	return _err("scenario.method_unsupported", "method '" + method + "' is not supported on BaseMaterial3D")


func _material3d_call_args(method: String, args: Array) -> Array:
	var call_args := args.duplicate()
	if method in ["set_metallic", "set_roughness", "set_emission_energy_multiplier", "set_emission_intensity"]:
		call_args[0] = float(args[0])
	elif method in ["set_transparency", "set_shading_mode", "set_cull_mode", "get_texture", "get_feature"]:
		call_args[0] = int(args[0])
	elif method == "set_texture":
		call_args[0] = int(args[0])
	elif method == "set_feature":
		call_args[0] = int(args[0])
		call_args[1] = bool(args[1])
	return call_args


func _environment_method_allowed(method: String) -> bool:
	return method in [
		"set_background", "get_background", "set_sky", "get_sky",
		"set_bg_color", "get_bg_color", "set_bg_energy_multiplier",
		"get_bg_energy_multiplier", "set_ambient_light_color",
		"get_ambient_light_color", "set_ambient_source", "get_ambient_source",
		"set_ambient_light_energy", "get_ambient_light_energy",
		"set_ambient_light_sky_contribution",
		"get_ambient_light_sky_contribution", "set_tonemapper",
		"get_tonemapper", "set_tonemap_exposure", "get_tonemap_exposure",
		"set_tonemap_white", "get_tonemap_white", "set_fog_enabled",
		"is_fog_enabled", "set_fog_mode", "get_fog_mode",
		"set_fog_light_color", "get_fog_light_color", "set_fog_light_energy",
		"get_fog_light_energy", "set_fog_density", "get_fog_density",
		"set_fog_depth_curve", "get_fog_depth_curve", "set_fog_depth_begin",
		"get_fog_depth_begin", "set_fog_depth_end", "get_fog_depth_end",
	]


func _environment_method_args_error(method: String, args: Array):
	if method in ["get_background", "get_sky", "get_bg_color", "get_bg_energy_multiplier", "get_ambient_light_color", "get_ambient_source", "get_ambient_light_energy", "get_ambient_light_sky_contribution", "get_tonemapper", "get_tonemap_exposure", "get_tonemap_white", "is_fog_enabled", "get_fog_mode", "get_fog_light_color", "get_fog_light_energy", "get_fog_density", "get_fog_depth_curve", "get_fog_depth_begin", "get_fog_depth_end"]:
		if args.size() != 0:
			return _err("scenario.argument_invalid", method + " takes no arguments")
		return null
	if method == "set_sky":
		if args.size() != 1 or (args[0] != null and not (args[0] is Sky)):
			return _err("scenario.argument_invalid", "set_sky requires a Sky or null")
		return null
	if method in ["set_bg_color", "set_ambient_light_color", "set_fog_light_color"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_COLOR:
			return _err("scenario.argument_invalid", method + " requires one Color argument")
		return null
	if method in ["set_background", "set_ambient_source", "set_tonemapper", "set_fog_mode"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return _err("scenario.argument_invalid", method + " requires one integer argument")
		return null
	if method == "set_fog_enabled":
		if args.size() != 1 or typeof(args[0]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "set_fog_enabled requires one bool argument")
		return null
	if method in ["set_bg_energy_multiplier", "set_ambient_light_energy", "set_ambient_light_sky_contribution", "set_tonemap_exposure", "set_tonemap_white", "set_fog_light_energy", "set_fog_density", "set_fog_depth_curve", "set_fog_depth_begin", "set_fog_depth_end"]:
		if args.size() != 1 or not _is_number_arg(args[0]):
			return _err("scenario.argument_invalid", method + " requires one number argument")
		return null
	return _err("scenario.method_unsupported", "method '" + method + "' is not supported on Environment")


func _environment_call_args(method: String, args: Array) -> Array:
	var call_args := args.duplicate()
	if method in ["set_background", "set_ambient_source", "set_tonemapper", "set_fog_mode"]:
		call_args[0] = int(args[0])
	elif method == "set_fog_enabled":
		call_args[0] = bool(args[0])
	elif method in ["set_bg_energy_multiplier", "set_ambient_light_energy", "set_ambient_light_sky_contribution", "set_tonemap_exposure", "set_tonemap_white", "set_fog_light_energy", "set_fog_density", "set_fog_depth_curve", "set_fog_depth_begin", "set_fog_depth_end"]:
		call_args[0] = float(args[0])
	return call_args


func _procedural_sky_method_allowed(method: String) -> bool:
	return method in [
		"get_sky_top_color", "set_sky_top_color", "get_sky_horizon_color",
		"set_sky_horizon_color", "get_sky_curve", "set_sky_curve",
		"get_sky_energy_multiplier", "set_sky_energy_multiplier",
		"get_ground_bottom_color", "set_ground_bottom_color",
		"get_ground_horizon_color", "set_ground_horizon_color",
		"get_ground_curve", "set_ground_curve",
		"get_ground_energy_multiplier", "set_ground_energy_multiplier",
		"get_energy_multiplier", "set_energy_multiplier",
	]


func _procedural_sky_method_args_error(method: String, args: Array):
	if method in ["get_sky_top_color", "get_sky_horizon_color", "get_sky_curve", "get_sky_energy_multiplier", "get_ground_bottom_color", "get_ground_horizon_color", "get_ground_curve", "get_ground_energy_multiplier", "get_energy_multiplier"]:
		if args.size() != 0:
			return _err("scenario.argument_invalid", method + " takes no arguments")
		return null
	if method in ["set_sky_top_color", "set_sky_horizon_color", "set_ground_bottom_color", "set_ground_horizon_color"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_COLOR:
			return _err("scenario.argument_invalid", method + " requires one Color argument")
		return null
	if args.size() != 1 or not _is_number_arg(args[0]):
		return _err("scenario.argument_invalid", method + " requires one number argument")
	return null


func _procedural_sky_call_args(method: String, args: Array) -> Array:
	var call_args := args.duplicate()
	if method in ["set_sky_curve", "set_sky_energy_multiplier", "set_ground_curve", "set_ground_energy_multiplier", "set_energy_multiplier"]:
		call_args[0] = float(args[0])
	return call_args


func _stream_peer_buffer_method_allowed(method: String) -> bool:
	return method in [
		"seek", "get_size", "get_position", "resize", "set_data_array",
		"get_data_array", "clear", "duplicate", "put_data", "put_partial_data",
		"get_data", "get_partial_data", "get_available_bytes", "set_big_endian",
		"is_big_endian_enabled", "put_8", "put_u8", "put_16", "put_u16",
		"put_32", "put_u32", "put_64", "put_u64", "put_half", "put_float",
		"put_double", "put_string", "put_utf8_string", "put_var", "get_8",
		"get_u8", "get_16", "get_u16", "get_32", "get_u32", "get_64",
		"get_u64", "get_half", "get_float", "get_double", "get_string",
		"get_utf8_string", "get_var",
	]


func _stream_peer_buffer_args_error(method: String, args: Array):
	if not _stream_peer_buffer_method_allowed(method):
		return _err("scenario.method_unsupported", "method '" + method + "' is not supported on StreamPeerBuffer")
	if method in [
		"get_size", "get_position", "get_data_array", "clear", "duplicate",
		"get_available_bytes", "is_big_endian_enabled", "get_8", "get_u8",
		"get_16", "get_u16", "get_32", "get_u32", "get_64", "get_u64",
		"get_half", "get_float", "get_double",
	]:
		if args.size() != 0:
			return _err("scenario.argument_invalid", "StreamPeerBuffer." + method + " takes no arguments")
		return null
	if method in ["put_8", "put_u8", "put_16", "put_u16", "put_32", "put_u32", "put_64", "put_u64"]:
		if args.size() != 1 or not _is_number_arg(args[0]):
			return _err("scenario.argument_invalid", "StreamPeerBuffer." + method + " requires one numeric argument")
		return null
	if method in ["put_half", "put_float", "put_double"]:
		if args.size() != 1 or not _is_number_arg(args[0]):
			return _err("scenario.argument_invalid", "StreamPeerBuffer." + method + " requires one numeric argument")
		return null
	if method in ["seek", "resize", "get_data", "get_partial_data"]:
		if args.size() != 1 or not _is_number_arg(args[0]):
			return _err("scenario.argument_invalid", "StreamPeerBuffer." + method + " requires one integer argument")
		return null
	if method == "set_big_endian":
		if args.size() != 1 or typeof(args[0]) != TYPE_BOOL:
			return _err("scenario.argument_invalid", "StreamPeerBuffer.set_big_endian requires one bool argument")
		return null
	if method in ["put_data", "put_partial_data", "set_data_array"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_PACKED_BYTE_ARRAY:
			return _err("scenario.argument_invalid", "StreamPeerBuffer." + method + " requires one PackedByteArray argument")
		return null
	if method in ["put_string", "put_utf8_string"]:
		if args.size() != 1 or typeof(args[0]) != TYPE_STRING:
			return _err("scenario.argument_invalid", "StreamPeerBuffer." + method + " requires one string argument")
		return null
	if method in ["get_string", "get_utf8_string"]:
		if args.size() > 1 or (args.size() == 1 and not _is_number_arg(args[0])):
			return _err("scenario.argument_invalid", "StreamPeerBuffer." + method + " accepts at most one integer argument")
		return null
	if method == "put_var":
		if args.size() < 1 or args.size() > 2 or (args.size() == 2 and typeof(args[1]) != TYPE_BOOL):
			return _err("scenario.argument_invalid", "StreamPeerBuffer.put_var requires a value and optional bool")
		return null
	if method == "get_var":
		if args.size() > 1 or (args.size() == 1 and typeof(args[0]) != TYPE_BOOL):
			return _err("scenario.argument_invalid", "StreamPeerBuffer.get_var accepts at most one bool argument")
		return null
	return null


func _object_method_args_ok(target, method: String, args: Array):
	var generic := _object_generic_method(method)
	var resource_only := method == "get_path" or method == "get_name" \
		or method == "is_built_in" or method == "is_local_to_scene" \
		or method == "get_scene_unique_id" or method == "duplicate" \
		or method == "emit_changed" or method == "set_name" \
		or method == "set_path" or method == "set_local_to_scene"
	var gradient_only := _gradient_only_method(method)
	var weak_only := method == "get_ref"
	if generic:
		pass
	elif _animation_tree_resource_class(str(target.get_class())):
		if not target.has_method(method):
			return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on this object")}
		return null
	elif target is SceneTree and _scene_tree_only_method(method):
		pass
	elif gradient_only:
		if not (target is Gradient):
			return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on this object")}
	elif target is ConfigFile:
		pass
	elif str(target.get_class()) == "PCKPacker":
		if method in ["pck_start", "add_file", "add_file_from_buffer", "add_file_removal", "flush"]:
			pass
		else:
			return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on PCKPacker")}
	elif target is WeakRef and weak_only:
		pass
	elif target is Window and _window_method_allowed(method):
		pass
	elif str(target.get_class()) == "Input":
		if not _input_method_allowed(method):
			return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on Input")}
		var input_error = _input_args_error(method, args)
		if input_error != null:
			return {"error": input_error}
	elif str(target.get_class()) == "InputMap":
		if not _input_map_method_allowed(method):
			return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on InputMap")}
		var map_error = _input_map_args_error(method, args)
		if map_error != null:
			return {"error": map_error}
	elif str(target.get_class()) == "AudioServer" and _audio_server_method_allowed(method):
		var audio_error = _audio_server_args_error(method, args)
		if audio_error != null:
			return {"error": audio_error}
	elif target is AudioBusLayout and (method == "set_server_bus_layout" or method == "generate_from_server_bus_layout"):
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "AudioBusLayout." + method + " takes no arguments")}
	elif str(target.get_class()) == "DisplayServer" and _display_server_method_allowed(method):
		pass
	elif target is ViewportTexture and (method == "get_width" or method == "get_height" or method == "get_size" or method == "get_viewport_path_in_scene"):
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "ViewportTexture." + method + " takes no arguments")}
	elif target is ViewportTexture and method == "set_viewport_path_in_scene":
		if args.size() != 1 or (typeof(args[0]) != TYPE_NODE_PATH and typeof(args[0]) != TYPE_STRING):
			return {"error": _err("scenario.argument_invalid", "ViewportTexture.set_viewport_path_in_scene requires a NodePath argument")}
	elif _physics3d_object_method_allowed(target, method):
		pass
	elif target is Resource and resource_only:
		pass
	elif (target is Curve or target is Curve2D or target is Curve3D) \
			and _curve_method_supported(str(target.get_class()), method):
		pass
	elif (target is CurveTexture or target is CurveXYZTexture) \
			and _curve_method_supported(str(target.get_class()), method):
		pass
	elif target is Shader and method in ["get_mode", "get_code", "get_shader_uniform_list"]:
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Shader." + method + " takes no arguments")}
	elif target is Shader and method == "set_code":
		if args.size() != 1 or (typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME):
			return {"error": _err("scenario.argument_invalid", "Shader.set_code requires one string argument")}
	elif target is Shader and method == "set_default_texture_parameter":
		if args.size() < 2 or args.size() > 3:
			return {"error": _err("scenario.argument_invalid", "Shader.set_default_texture_parameter requires 2 or 3 arguments")}
		if typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME:
			return {"error": _err("scenario.argument_invalid", "Shader.set_default_texture_parameter name must be a string")}
		if args[1] != null and not (args[1] is Texture2D):
			return {"error": _err("scenario.argument_invalid", "Shader.set_default_texture_parameter requires a Texture2D or null")}
		if args.size() == 3 and typeof(args[2]) != TYPE_INT:
			return {"error": _err("scenario.argument_invalid", "Shader.set_default_texture_parameter index must be an integer")}
	elif target is Shader and method == "get_default_texture_parameter":
		if args.size() < 1 or args.size() > 2:
			return {"error": _err("scenario.argument_invalid", "Shader.get_default_texture_parameter requires 1 or 2 arguments")}
		if typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME:
			return {"error": _err("scenario.argument_invalid", "Shader.get_default_texture_parameter name must be a string")}
	elif target is ShaderMaterial and method == "get_shader":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "ShaderMaterial.get_shader takes no arguments")}
	elif target is ShaderMaterial and method == "set_shader":
		if args.size() != 1 or (args[0] != null and not (args[0] is Shader)):
			return {"error": _err("scenario.argument_invalid", "ShaderMaterial.set_shader requires a Shader or null")}
	elif target is ShaderMaterial and method == "set_shader_parameter":
		if args.size() != 2 or (typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME):
			return {"error": _err("scenario.argument_invalid", "ShaderMaterial.set_shader_parameter requires a name and a value")}
	elif target is ShaderMaterial and method == "get_shader_parameter":
		if args.size() != 1 or (typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME):
			return {"error": _err("scenario.argument_invalid", "ShaderMaterial.get_shader_parameter requires one name argument")}
	elif target is OccluderPolygon2D:
		if method in ["get_polygon", "is_closed", "get_cull_mode"]:
			if args.size() != 0:
				return {"error": _err("scenario.argument_invalid", "OccluderPolygon2D." + method + " takes no arguments")}
		elif method == "set_closed":
			if args.size() != 1 or typeof(args[0]) != TYPE_BOOL:
				return {"error": _err("scenario.argument_invalid", "OccluderPolygon2D.set_closed requires one bool argument")}
		elif method == "set_cull_mode":
			if args.size() != 1 or typeof(args[0]) != TYPE_INT:
				return {"error": _err("scenario.argument_invalid", "OccluderPolygon2D.set_cull_mode requires one int argument")}
		elif method == "set_polygon":
			if args.size() != 1 or typeof(args[0]) != TYPE_PACKED_VECTOR2_ARRAY:
				return {"error": _err("scenario.argument_invalid", "OccluderPolygon2D.set_polygon requires one PackedVector2Array argument")}
		else:
			return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on OccluderPolygon2D")}
	elif target is ParticleProcessMaterial and _particle_material_method_supported(method):
		var particle_error = _particle_material_method_error(method, args)
		if particle_error != null:
			return {"error": particle_error}
	elif target is GradientTexture1D and _gradient_texture_method_supported(method):
		var gradient_error = _gradient_texture_method_error(method, args)
		if gradient_error != null:
			return {"error": gradient_error}
	elif target is BaseMaterial3D and _material3d_method_allowed(method):
		var material_error = _material3d_method_args_error(method, args)
		if material_error != null:
			return {"error": material_error}
	elif target is Environment and _environment_method_allowed(method):
		var environment_error = _environment_method_args_error(method, args)
		if environment_error != null:
			return {"error": environment_error}
	elif target is Sky and method in ["get_material", "set_material"]:
		if method == "get_material":
			if args.size() != 0:
				return {"error": _err("scenario.argument_invalid", "Sky.get_material takes no arguments")}
		elif args.size() != 1 or (args[0] != null and not (args[0] is Material)):
			return {"error": _err("scenario.argument_invalid", "Sky.set_material requires a Material or null")}
	elif target is ProceduralSkyMaterial and _procedural_sky_method_allowed(method):
		var sky_error = _procedural_sky_method_args_error(method, args)
		if sky_error != null:
			return {"error": sky_error}
	elif target is Material and method == "get_render_priority":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Material.get_render_priority takes no arguments")}
	elif target is Material and method == "set_render_priority":
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return {"error": _err("scenario.argument_invalid", "Material.set_render_priority requires one integer argument")}
	elif target is Mesh and _mesh3d_method_supported(str(target.get_class()), method):
		var mesh_error = _mesh3d_method_args_error(str(target.get_class()), method, args)
		if mesh_error != null:
			return {"error": mesh_error}
	elif target is AudioStream and _audio_stream_method_supported(method):
		pass
	elif _nav_object_method_supported(target, method):
		pass
	elif target is Image and method in [
			"get_width", "get_height", "get_size", "get_format", "get_data",
			"get_data_size", "is_empty", "has_mipmaps", "get_mipmap_count",
			"get_mipmap_offset", "convert", "get_pixel", "get_pixelv",
			"set_pixel", "set_pixelv", "fill", "copy_from", "clear_mipmaps",
			"generate_mipmaps", "compute_image_metrics", "load_png_from_buffer",
			"save_png_to_buffer", "create", "create_empty", "create_from_data",
			"set_data"]:
		pass
	elif target is Texture2D and method in [
			"get_width", "get_height", "get_size", "get_format", "get_image",
			"has_alpha", "has_mipmaps", "get_mipmap_count"]:
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Texture2D." + method + " takes no arguments")}
	elif target is ImageTexture and method in ["create_from_image", "set_image", "update"]:
		if args.size() != 1:
			return {"error": _err("scenario.argument_invalid", "ImageTexture." + method + " requires one image argument")}
	elif target is Theme and _ui_class_method_supported("Theme", method):
		pass
	elif target is StyleBox and _ui_class_method_supported(str(target.get_class()), method):
		pass
	elif target is StreamPeerBuffer:
		var stream_error = _stream_peer_buffer_args_error(method, args)
		if stream_error != null:
			return {"error": stream_error}
	else:
		return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on this object")}
	if generic and method == "get":
		if args.size() != 1 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "Object.get requires one argument")}
		if not _reflection_property_allowed(target, str(args[0])):
			return {"error": _err("scenario.property_unsupported", "property '" + str(args[0]) + "' is not supported on this object")}
	elif generic and method == "set":
		if args.size() != 2 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "Object.set requires two arguments")}
		if not _reflection_property_allowed(target, str(args[0])):
			return {"error": _err("scenario.property_unsupported", "property '" + str(args[0]) + "' is not supported on this object")}
	elif generic and method == "is_class":
		if args.size() != 1 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "Object.is_class requires one argument")}
	elif generic and method == "has_method":
		if args.size() != 1 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "Object.has_method requires one argument")}
	elif generic and method == "call":
		if args.size() < 1 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "Object.call requires a method name")}
		var nested_error = _object_method_args_ok(target, str(args[0]), args.slice(1))
		if nested_error != null:
			return nested_error
	elif generic and method == "callv":
		if args.size() != 2 or typeof(args[0]) != TYPE_STRING or typeof(args[1]) != TYPE_ARRAY:
			return {"error": _err("scenario.argument_invalid", "Object.callv requires two arguments")}
		var nested_error = _object_method_args_ok(target, str(args[0]), args[1])
		if nested_error != null:
			return nested_error
	if method == "get_meta" or method == "has_meta":
		if args.size() != 1 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", method + " requires one string argument")}
		if method == "get_meta" and str(args[0]) == "":
			return {"error": _err("scenario.argument_invalid", "metadata key must not be empty")}
	elif method == "set_meta":
		if args.size() != 2 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "set_meta requires a string key and a value")}
		if str(args[0]) == "":
			return {"error": _err("scenario.argument_invalid", "metadata key must not be empty")}
	elif method == "get_class" or method == "get_meta_list" \
			or method == "get_reference_count" or method == "reference" \
			or method == "unreference" or method == "init_ref" \
			or method == "get_ref" or method == "get_path" \
			or method == "get_name" or method == "is_built_in" \
			or method == "is_local_to_scene" or method == "get_scene_unique_id" \
			or method == "emit_changed":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", method + " takes no arguments")}
	elif method == "duplicate":
		if args.size() > 1:
			return {"error": _err("scenario.argument_invalid", "duplicate accepts at most one argument")}
		if args.size() == 1 and typeof(args[0]) != TYPE_BOOL:
			return {"error": _err("scenario.argument_invalid", "duplicate argument must be a bool")}
	elif target is AudioStream and _audio_stream_method_supported(method):
		if method == "get_length" or method == "get_data" or method == "get_format" \
				or method == "get_loop_begin" or method == "get_loop_end" \
				or method == "get_loop_mode" or method == "get_mix_rate" or method == "is_stereo":
			if args.size() != 0:
				return {"error": _err("scenario.argument_invalid", "AudioStream." + method + " takes no arguments")}
		else:
			if args.size() != 1:
				return {"error": _err("scenario.argument_invalid", "AudioStream." + method + " requires one argument")}
	elif gradient_only:
		if method == "get_offsets" or method == "get_colors" \
				or method == "get_interpolation_mode" or method == "get_interpolation_color_space":
			if args.size() != 0:
				return {"error": _err("scenario.argument_invalid", method + " takes no arguments")}
		else:
			if args.size() != 1:
				return {"error": _err("scenario.argument_invalid", method + " requires one argument")}
	elif method == "set_name" or method == "set_path" or method == "set_local_to_scene":
		if args.size() != 1:
			return {"error": _err("scenario.argument_invalid", method + " requires one argument")}
	elif method == "add_user_signal":
		if args.size() != 1 and args.size() != 2:
			return {"error": _err("scenario.argument_invalid", "Object.add_user_signal requires one or two arguments")}
		if typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME:
			return {"error": _err("scenario.argument_invalid", "Object.add_user_signal requires a signal name")}
		if args.size() == 2 and typeof(args[1]) != TYPE_ARRAY:
			return {"error": _err("scenario.argument_invalid", "Object.add_user_signal arguments must be an Array")}
	elif method == "remove_user_signal" or method == "has_user_signal" \
			or method == "has_signal" or method == "has_connections":
		if args.size() != 1 or (typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME):
			return {"error": _err("scenario.argument_invalid", method + " requires one argument")}
	elif method == "connect":
		if args.size() != 2 and args.size() != 3:
			return {"error": _err("scenario.argument_invalid", "Object.connect requires two or three arguments")}
		if typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME:
			return {"error": _err("scenario.argument_invalid", "Object.connect requires a signal name")}
		if typeof(args[1]) != TYPE_CALLABLE:
			return {"error": _err("scenario.argument_invalid", "Object.connect requires a Callable argument")}
		if args.size() == 3 and typeof(args[2]) != TYPE_INT:
			return {"error": _err("scenario.argument_invalid", "Object.connect flags must be an integer")}
	elif method == "disconnect" or method == "is_connected":
		if args.size() != 2 or (typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME):
			return {"error": _err("scenario.argument_invalid", method + " requires two arguments")}
		if typeof(args[1]) != TYPE_CALLABLE:
			return {"error": _err("scenario.argument_invalid", method + " requires a Callable argument")}
	elif method == "emit_signal":
		if args.size() < 1 or (typeof(args[0]) != TYPE_STRING and typeof(args[0]) != TYPE_STRING_NAME):
			return {"error": _err("scenario.argument_invalid", "Object.emit_signal requires a signal name")}
	elif method == "call_deferred":
		if args.size() < 1 or typeof(args[0]) != TYPE_STRING or str(args[0]) == "":
			return {"error": _err("scenario.argument_invalid", "Object.call_deferred requires a method name")}
	elif method == "is_queued_for_deletion" or method == "free":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", method + " takes no arguments")}
	return null


func _call_callable(target: Callable, method: String, args: Array):
	if method == "is_valid":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Callable.is_valid takes no arguments")}
		return {"value": target.is_valid()}
	if method == "get_method":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Callable.get_method takes no arguments")}
		return {"value": target.get_method()}
	if method == "get_object":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Callable.get_object takes no arguments")}
		return {"value": target.get_object()}
	if method == "bind":
		return {"value": target.bindv(args)}
	if method == "bindv":
		if args.size() != 1 or typeof(args[0]) != TYPE_ARRAY:
			return {"error": _err("scenario.argument_invalid", "Callable.bindv requires an Array argument")}
		return {"value": target.bindv(args[0])}
	if method == "unbind":
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return {"error": _err("scenario.argument_invalid", "Callable.unbind requires one argument")}
		if int(args[0]) <= 0:
			return {"error": _err("scenario.argument_invalid", "Callable.unbind argcount must be positive")}
		return {"value": target.unbind(int(args[0]))}
	if method == "get_bound_arguments":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Callable.get_bound_arguments takes no arguments")}
		return {"value": target.get_bound_arguments()}
	if method == "get_bound_arguments_count":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Callable.get_bound_arguments_count takes no arguments")}
		return {"value": target.get_bound_arguments_count()}
	if method == "get_unbound_arguments_count":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Callable.get_unbound_arguments_count takes no arguments")}
		return {"value": target.get_unbound_arguments_count()}
	if method == "is_null":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Callable.is_null takes no arguments")}
		return {"value": target.is_null()}
	if method == "is_custom":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Callable.is_custom takes no arguments")}
		return {"value": target.is_custom()}
	if method == "is_standard":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Callable.is_standard takes no arguments")}
		return {"value": target.is_standard()}
	if method == "call_deferred":
		target.bindv(args).call_deferred()
		return {"value": null}
	if method == "call":
		return _invoke_callable(target, args)
	if method == "callv":
		if args.size() != 1 or typeof(args[0]) != TYPE_ARRAY:
			return {"error": _err("scenario.argument_invalid", "Callable.callv requires an Array argument")}
		return _invoke_callable(target, args[0])
	return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on Callable")}


func _invoke_callable(target: Callable, args: Array):
	var obj = target.get_object()
	if not is_instance_valid(obj):
		return {"error": _err("scenario.target_invalid", "scenario callable target is no longer valid")}
	var bound: Array = target.get_bound_arguments()
	var unbound: int = target.get_unbound_arguments_count()
	if args.size() < unbound:
		return {"error": _err("scenario.argument_invalid", "callable has too few arguments for its unbind count")}
	var combined := []
	combined.append_array(args.slice(0, args.size() - unbound))
	combined.append_array(bound)
	var underlying := str(target.get_method())
	if obj is Node:
		return _node_call(obj, underlying, combined)
	var arg_error = _object_method_args_ok(obj, underlying, combined)
	if arg_error != null:
		return arg_error
	if underlying == "emit_signal":
		return _emit_signal_dynamic(obj, combined)
	if obj is ParticleProcessMaterial or obj is GradientTexture1D:
		return {"value": target.callv(_particle_resource_call_args(obj, underlying, combined))}
	return {"value": target.callv(combined)}


func _step_load_resource(path: String, into):
	if not _valid_res_path(path):
		return _err("scenario.malformed", "resource '" + path + "' must name a file under res://")
	if path.ends_with(".wav"):
		if not FileAccess.file_exists(path):
			return _err("resource.file_missing", "resource '" + path + "' was not found or could not be read")
		var stream: AudioStreamWAV = null
		if _audio_resources.has(path):
			stream = _audio_resources[path]
		else:
			stream = AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(path))
			if stream != null:
				stream.resource_path = path
				_audio_resources[path] = stream
		if stream == null:
			return _err("resource.malformed", "resource '" + path + "' could not be loaded")
		if into != null:
			_vars[str(into)] = stream
		return null
	if path.ends_with(".fnt"):
		if not FileAccess.file_exists(path):
			return _err("resource.file_missing", "resource '" + path + "' was not found or could not be read")
		var font := FontFile.new()
		var font_error: int = font.load_bitmap_font(path)
		if font_error != OK:
			return _err("resource.malformed", "resource '" + path + "' could not be loaded")
		font.resource_path = path
		if into != null:
			_vars[str(into)] = font
		return null
	if path.ends_with(".gd"):
		if not FileAccess.file_exists(path):
			return _err("script.file_missing", "script '" + path + "' was not found or could not be read")
		var script_resource = load(path)
		if script_resource == null or not (script_resource is Script):
			return _err("resource.malformed", "resource '" + path + "' could not be loaded")
		if into != null:
			_vars[str(into)] = script_resource
		return null
	if not path.ends_with(".tres") and not path.ends_with(".tscn") and not path.ends_with(".res") and not path.ends_with(".scn"):
		return _err("resource.type_unsupported", "resource '" + path + "' does not name a supported resource file")
	if not FileAccess.file_exists(path):
		return _err("resource.file_missing", "resource '" + path + "' was not found or could not be read")
	var preflight_error := _binary_preflight(path)
	if preflight_error != "":
		return _err(preflight_error, "binary resource '" + path + "' failed validation")
	var resource = load(path)
	if resource == null or not (resource is Resource):
		return _err("resource.malformed", "resource '" + path + "' could not be loaded")
	if into != null:
		_vars[str(into)] = resource
	return null


func _container_call(target_value, method: String, args: Array):
	var target_type = typeof(target_value)
	if target_type == TYPE_OBJECT and target_value is ConfigFile:
		return _call_config_file(target_value, method, args)
	if target_type == TYPE_CALLABLE:
		return _call_callable(target_value, method, args)
	if target_type == TYPE_STRING:
		return _call_string(target_value, method, args)
	if target_type == TYPE_STRING_NAME:
		return _call_string_name(target_value, method, args)
	if target_type == TYPE_NODE_PATH:
		return _call_node_path(target_value, method, args)
	if target_type == TYPE_ARRAY:
		return _call_array(target_value, method, args)
	if target_type == TYPE_DICTIONARY:
		return _call_dictionary(target_value, method, args)
	if target_type == TYPE_PACKED_BYTE_ARRAY or target_type == TYPE_PACKED_INT32_ARRAY \
			or target_type == TYPE_PACKED_INT64_ARRAY or target_type == TYPE_PACKED_FLOAT32_ARRAY \
			or target_type == TYPE_PACKED_FLOAT64_ARRAY or target_type == TYPE_PACKED_STRING_ARRAY \
			or target_type == TYPE_PACKED_VECTOR2_ARRAY or target_type == TYPE_PACKED_VECTOR3_ARRAY \
			or target_type == TYPE_PACKED_VECTOR4_ARRAY or target_type == TYPE_PACKED_COLOR_ARRAY:
		return _call_packed(target_value, target_type, method, args)
	if target_type == TYPE_BASIS or target_type == TYPE_QUATERNION \
			or target_type == TYPE_PROJECTION or target_type == TYPE_TRANSFORM3D \
			or target_type == TYPE_PLANE or target_type == TYPE_AABB \
			or target_type == TYPE_VECTOR3:
		return _call_math_value(target_value, method, args)
	return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on this scenario value")}


func _call_math_value(target_value, method: String, args: Array):
	var t := typeof(target_value)
	if t == TYPE_BASIS:
		if method == "get_euler" and (args.size() == 0 or args.size() == 1):
			return {"value": target_value.get_euler() if args.size() == 0 else target_value.get_euler(int(args[0]))}
		if method == "scaled" and args.size() == 1:
			return {"value": target_value.scaled(args[0])}
		if method == "scaled_local" and args.size() == 1:
			return {"value": target_value.scaled_local(args[0])}
		if method == "get_rotation_quaternion" and args.size() == 0:
			return {"value": target_value.get_rotation_quaternion()}
		if method == "xform" and args.size() == 1:
			return {"value": target_value.xform(args[0])}
		if method == "determinant" and args.size() == 0:
			return {"value": target_value.determinant()}
		if method == "inverse" and args.size() == 0:
			return {"value": target_value.inverse()}
		if method == "transposed" and args.size() == 0:
			return {"value": target_value.transposed()}
		if method == "orthonormalized" and args.size() == 0:
			return {"value": target_value.orthonormalized()}
	if t == TYPE_QUATERNION:
		if method == "get_euler" and (args.size() == 0 or args.size() == 1):
			return {"value": target_value.get_euler() if args.size() == 0 else target_value.get_euler(int(args[0]))}
		if method == "get_axis" and args.size() == 0:
			return {"value": target_value.get_axis()}
		if method == "get_angle" and args.size() == 0:
			return {"value": target_value.get_angle()}
		if method == "slerp" and args.size() == 2:
			return {"value": target_value.slerp(args[0], float(args[1]))}
		if method == "slerpni" and args.size() == 2:
			return {"value": target_value.slerpni(args[0], float(args[1]))}
		if method == "angle_to" and args.size() == 1:
			return {"value": target_value.angle_to(args[0])}
		if method == "normalized" and args.size() == 0:
			return {"value": target_value.normalized()}
		if method == "inverse" and args.size() == 0:
			return {"value": target_value.inverse()}
		if method == "dot" and args.size() == 1:
			return {"value": target_value.dot(args[0])}
	if t == TYPE_PROJECTION:
		if method == "get_viewport_half_extents" and args.size() == 0:
			return {"value": target_value.get_viewport_half_extents()}
		if method == "get_far_plane_half_extents" and args.size() == 0:
			return {"value": target_value.get_far_plane_half_extents()}
		if method == "get_aspect" and args.size() == 0:
			return {"value": target_value.get_aspect()}
		if method == "get_z_near" and args.size() == 0:
			return {"value": target_value.get_z_near()}
		if method == "get_z_far" and args.size() == 0:
			return {"value": target_value.get_z_far()}
		if method == "get_fovy" and args.size() == 2:
			return {"value": target_value.get_fovy(float(args[0]), float(args[1]))}
		if method == "determinant" and args.size() == 0:
			return {"value": target_value.determinant()}
		if method == "inverse" and args.size() == 0:
			return {"value": target_value.inverse()}
	if t == TYPE_AABB:
		if method == "intersects_plane" and args.size() == 1:
			return {"value": target_value.intersects_plane(args[0])}
		if method == "get_center" and args.size() == 0:
			return {"value": target_value.get_center()}
		if method == "has_point" and args.size() == 1:
			return {"value": target_value.has_point(args[0])}
	if t == TYPE_PLANE:
		if method == "distance_to" and args.size() == 1:
			return {"value": target_value.distance_to(args[0])}
		if method == "project" and args.size() == 1:
			return {"value": target_value.project(args[0])}
		if method == "get_center" and args.size() == 0:
			return {"value": target_value.get_center()}
	if t == TYPE_VECTOR3:
		if method == "dot" and args.size() == 1:
			return {"value": target_value.dot(args[0])}
		if method == "cross" and args.size() == 1:
			return {"value": target_value.cross(args[0])}
		if method == "normalized" and args.size() == 0:
			return {"value": target_value.normalized()}
		if method == "length" and args.size() == 0:
			return {"value": target_value.length()}
	return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on this scenario value")}


func _strict_accepts(value, builtin_type: int, class_type_name: String) -> bool:
	if builtin_type == TYPE_NIL:
		return true
	var vt = typeof(value)
	if builtin_type == TYPE_OBJECT:
		if value == null:
			return true
		if vt != TYPE_OBJECT:
			return false
		if class_type_name == "":
			return true
		return value.is_class(class_type_name)
	if vt == builtin_type:
		return true
	if builtin_type == TYPE_BOOL:
		return vt == TYPE_INT or vt == TYPE_FLOAT
	if builtin_type == TYPE_INT:
		return vt == TYPE_BOOL or vt == TYPE_FLOAT
	if builtin_type == TYPE_FLOAT:
		return vt == TYPE_BOOL or vt == TYPE_INT
	if builtin_type == TYPE_STRING:
		return vt == TYPE_STRING_NAME or vt == TYPE_NODE_PATH
	if builtin_type == TYPE_STRING_NAME or builtin_type == TYPE_NODE_PATH:
		return vt == TYPE_STRING
	if builtin_type == TYPE_COLOR:
		return vt == TYPE_STRING or vt == TYPE_INT
	return false


func _array_accepts(target_value: Array, value) -> bool:
	if not target_value.is_typed():
		return true
	return _strict_accepts(value, target_value.get_typed_builtin(), str(target_value.get_typed_class_name()))


func _dictionary_accepts(target_value: Dictionary, key, value) -> bool:
	if target_value.is_typed_key():
		if not _strict_accepts(key, target_value.get_typed_key_builtin(), str(target_value.get_typed_key_class_name())):
			return false
	if target_value.is_typed_value():
		if not _strict_accepts(value, target_value.get_typed_value_builtin(), str(target_value.get_typed_value_class_name())):
			return false
	return true


func _call_array(target_value: Array, method: String, args: Array):
	if method == "append":
		if args.size() != 1:
			return {"error": _err("scenario.argument_invalid", "Array.append requires one argument")}
		if not _array_accepts(target_value, args[0]):
			return {"error": _err("container.type_mismatch", "cannot convert value into typed Array")}
		target_value.append(args[0])
		return {"value": null}
	if method == "set":
		if args.size() != 2:
			return {"error": _err("scenario.argument_invalid", "Array.set requires two arguments")}
		if not _is_integer(args[0]):
			return {"error": _err("scenario.argument_invalid", "Array.set argument 0 must be an integer")}
		var index := int(args[0])
		if index < 0 or index >= target_value.size():
			return {"error": _err("container.index_out_of_range", "Array index is out of range")}
		if not _array_accepts(target_value, args[1]):
			return {"error": _err("container.type_mismatch", "cannot convert value into typed Array")}
		target_value.set(index, args[1])
		return {"value": null}
	if method == "get":
		if args.size() != 1:
			return {"error": _err("scenario.argument_invalid", "Array.get requires one argument")}
		if not _is_integer(args[0]):
			return {"error": _err("scenario.argument_invalid", "Array.get argument 0 must be an integer")}
		var index := int(args[0])
		if index < 0 or index >= target_value.size():
			return {"error": _err("container.index_out_of_range", "Array index is out of range")}
		return {"value": target_value.get(index)}
	if method == "size":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Array.size takes no arguments")}
		return {"value": target_value.size()}
	if method == "is_empty":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Array.is_empty takes no arguments")}
		return {"value": target_value.is_empty()}
	if method == "duplicate":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Array.duplicate takes no arguments")}
		return {"value": target_value.duplicate()}
	if method == "clear":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Array.clear takes no arguments")}
		target_value.clear()
		return {"value": null}
	if method == "is_typed":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Array.is_typed takes no arguments")}
		return {"value": target_value.is_typed()}
	if method == "is_same_typed":
		if args.size() != 1 or typeof(args[0]) != TYPE_ARRAY:
			return {"error": _err("scenario.argument_invalid", "Array.is_same_typed argument must be an Array")}
		return {"value": target_value.is_same_typed(args[0])}
	if method == "get_typed_builtin":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Array.get_typed_builtin takes no arguments")}
		return {"value": target_value.get_typed_builtin()}
	if method == "get_typed_class_name":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Array.get_typed_class_name takes no arguments")}
		return {"value": target_value.get_typed_class_name()}
	return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on Array")}


func _call_dictionary(target_value: Dictionary, method: String, args: Array):
	if method == "get":
		if args.size() != 1 and args.size() != 2:
			return {"error": _err("scenario.argument_invalid", "Dictionary.get requires one or two arguments")}
		if args.size() == 2:
			return {"value": target_value.get(args[0], args[1])}
		return {"value": target_value.get(args[0])}
	if method == "has":
		if args.size() != 1:
			return {"error": _err("scenario.argument_invalid", "Dictionary.has requires one argument")}
		return {"value": target_value.has(args[0])}
	if method == "set":
		if args.size() != 2:
			return {"error": _err("scenario.argument_invalid", "Dictionary.set requires two arguments")}
		if not _dictionary_accepts(target_value, args[0], args[1]):
			return {"error": _err("container.type_mismatch", "cannot convert value into typed Dictionary")}
		target_value[args[0]] = args[1]
		return {"value": null}
	if method == "size":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Dictionary.size takes no arguments")}
		return {"value": target_value.size()}
	if method == "is_empty":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Dictionary.is_empty takes no arguments")}
		return {"value": target_value.is_empty()}
	if method == "duplicate":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Dictionary.duplicate takes no arguments")}
		return {"value": target_value.duplicate()}
	if method == "clear":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Dictionary.clear takes no arguments")}
		target_value.clear()
		return {"value": null}
	if method == "is_typed":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Dictionary.is_typed takes no arguments")}
		return {"value": target_value.is_typed()}
	if method == "is_typed_key":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Dictionary.is_typed_key takes no arguments")}
		return {"value": target_value.is_typed_key()}
	if method == "is_typed_value":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Dictionary.is_typed_value takes no arguments")}
		return {"value": target_value.is_typed_value()}
	if method == "get_typed_key_builtin":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Dictionary.get_typed_key_builtin takes no arguments")}
		return {"value": target_value.get_typed_key_builtin()}
	if method == "get_typed_value_builtin":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Dictionary.get_typed_value_builtin takes no arguments")}
		return {"value": target_value.get_typed_value_builtin()}
	if method == "get_typed_key_class_name":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Dictionary.get_typed_key_class_name takes no arguments")}
		return {"value": target_value.get_typed_key_class_name()}
	if method == "get_typed_value_class_name":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Dictionary.get_typed_value_class_name takes no arguments")}
		return {"value": target_value.get_typed_value_class_name()}
	if method == "is_same_typed":
		if args.size() != 1 or typeof(args[0]) != TYPE_DICTIONARY:
			return {"error": _err("scenario.argument_invalid", "Dictionary.is_same_typed argument must be a Dictionary")}
		return {"value": target_value.is_same_typed(args[0])}
	if method == "is_same_typed_key":
		if args.size() != 1 or typeof(args[0]) != TYPE_DICTIONARY:
			return {"error": _err("scenario.argument_invalid", "Dictionary.is_same_typed_key argument must be a Dictionary")}
		return {"value": target_value.is_same_typed_key(args[0])}
	if method == "is_same_typed_value":
		if args.size() != 1 or typeof(args[0]) != TYPE_DICTIONARY:
			return {"error": _err("scenario.argument_invalid", "Dictionary.is_same_typed_value argument must be a Dictionary")}
		return {"value": target_value.is_same_typed_value(args[0])}
	return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on Dictionary")}


func _call_packed(target_value, target_type: int, method: String, args: Array):
	if method == "size":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Packed array size takes no arguments")}
		return {"value": target_value.size()}
	if method == "is_empty":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Packed array is_empty takes no arguments")}
		return {"value": target_value.is_empty()}
	if method == "get":
		if args.size() != 1:
			return {"error": _err("scenario.argument_invalid", "Packed array get requires one argument")}
		if not _is_integer(args[0]):
			return {"error": _err("scenario.argument_invalid", "Packed array get argument must be an integer")}
		var index := int(args[0])
		if index < 0 or index >= target_value.size():
			return {"error": _err("container.index_out_of_range", "Packed array index is out of range")}
		return {"value": target_value[index]}
	if method == "set":
		if args.size() != 2:
			return {"error": _err("scenario.argument_invalid", "Packed array set requires two arguments")}
		if not _is_integer(args[0]):
			return {"error": _err("scenario.argument_invalid", "Packed array set index must be an integer")}
		var index := int(args[0])
		if index < 0 or index >= target_value.size():
			return {"error": _err("container.index_out_of_range", "Packed array index is out of range")}
		target_value[index] = args[1]
		return {"value": null}
	if method == "append":
		if args.size() != 1:
			return {"error": _err("scenario.argument_invalid", "Packed array append requires one argument")}
		target_value.append(args[0])
		return {"value": null}
	if method == "duplicate":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Packed array duplicate takes no arguments")}
		return {"value": target_value.duplicate()}
	if method == "clear":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "Packed array clear takes no arguments")}
		target_value.clear()
		return {"value": null}
	if method == "get_string_from_utf8" and target_type == TYPE_PACKED_BYTE_ARRAY:
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "PackedByteArray.get_string_from_utf8 takes no arguments")}
		return {"value": target_value.get_string_from_utf8()}
	return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on this packed array")}


func _call_config_file(cfg: ConfigFile, method: String, args: Array):
	if method == "parse":
		if args.size() != 1 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "ConfigFile.parse requires one string argument")}
		var err := cfg.parse(str(args[0]))
		if err != OK:
			return {"error": _err("config.malformed", "ConfigFile.parse failed")}
		return {"value": 0}
	if method == "get_value":
		if args.size() != 2 and args.size() != 3:
			return {"error": _err("scenario.argument_invalid", "ConfigFile.get_value requires two or three arguments")}
		if typeof(args[0]) != TYPE_STRING or typeof(args[1]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "ConfigFile.get_value arguments must be strings")}
		if args.size() == 3:
			return {"value": cfg.get_value(str(args[0]), str(args[1]), args[2])}
		return {"value": cfg.get_value(str(args[0]), str(args[1]))}
	if method == "get_sections":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "ConfigFile.get_sections takes no arguments")}
		return {"value": cfg.get_sections()}
	if method == "has_section":
		if args.size() != 1 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "ConfigFile.has_section requires one string argument")}
		return {"value": cfg.has_section(str(args[0]))}
	if method == "has_section_key":
		if args.size() != 2 or typeof(args[0]) != TYPE_STRING or typeof(args[1]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "ConfigFile.has_section_key requires two string arguments")}
		return {"value": cfg.has_section_key(str(args[0]), str(args[1]))}
	if method == "get_section_keys":
		if args.size() != 1 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "ConfigFile.get_section_keys requires one string argument")}
		return {"value": cfg.get_section_keys(str(args[0]))}
	return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on ConfigFile")}


func _call_string(value: String, method: String, args: Array):
	if method == "length":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "String.length takes no arguments")}
		return {"value": value.length()}
	if method == "is_empty":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "String.is_empty takes no arguments")}
		return {"value": value.is_empty()}
	if method == "unicode_at":
		if args.size() != 1 or not _is_integer(args[0]):
			return {"error": _err("scenario.argument_invalid", "String.unicode_at requires one integer argument")}
		var index := int(args[0])
		if index < 0 or index >= value.length():
			return {"value": 0}
		return {"value": value.unicode_at(index)}
	if method == "char_at":
		if args.size() != 1 or not _is_integer(args[0]):
			return {"error": _err("scenario.argument_invalid", "String.char_at requires one integer argument")}
		var index := int(args[0])
		var length := value.length()
		if index < 0:
			index = length + index
		if index < 0 or index >= length:
			return {"error": _err("container.index_out_of_range", "String index is out of range")}
		return {"value": value[index]}
	if method == "substr":
		if args.size() != 2 or not _is_integer(args[0]) or not _is_integer(args[1]):
			return {"error": _err("scenario.argument_invalid", "String.substr requires two integer arguments")}
		return {"value": value.substr(int(args[0]), int(args[1]))}
	if method == "to_int":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "String.to_int takes no arguments")}
		return {"value": value.to_int()}
	if method == "to_float":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "String.to_float takes no arguments")}
		return {"value": value.to_float()}
	if method == "to_utf8_buffer":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "String.to_utf8_buffer takes no arguments")}
		return {"value": value.to_utf8_buffer()}
	if method == "begins_with" or method == "ends_with" or method == "contains":
		if args.size() != 1 or typeof(args[0]) != TYPE_STRING:
			return {"error": _err("scenario.argument_invalid", "String." + method + " requires one string argument")}
		if method == "begins_with":
			return {"value": value.begins_with(str(args[0]))}
		if method == "ends_with":
			return {"value": value.ends_with(str(args[0]))}
		return {"value": value.contains(str(args[0]))}
	return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on String")}


func _call_string_name(value: StringName, method: String, args: Array):
	if method == "is_empty":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "StringName.is_empty takes no arguments")}
		return {"value": value.is_empty()}
	if method == "length":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "StringName.length takes no arguments")}
		return {"value": value.length()}
	return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on StringName")}


func _call_node_path(value: NodePath, method: String, args: Array):
	if method == "get_name_count":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "NodePath.get_name_count takes no arguments")}
		return {"value": value.get_name_count()}
	if method == "get_subname_count":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "NodePath.get_subname_count takes no arguments")}
		return {"value": value.get_subname_count()}
	if method == "get_name":
		if args.size() != 1 or not _is_integer(args[0]):
			return {"error": _err("scenario.argument_invalid", "NodePath.get_name requires one integer argument")}
		var index := int(args[0])
		if index < 0 or index >= value.get_name_count():
			return {"value": &""}
		return {"value": value.get_name(index)}
	if method == "get_subname":
		if args.size() != 1 or not _is_integer(args[0]):
			return {"error": _err("scenario.argument_invalid", "NodePath.get_subname requires one integer argument")}
		var index := int(args[0])
		if index < 0 or index >= value.get_subname_count():
			return {"value": &""}
		return {"value": value.get_subname(index)}
	if method == "is_absolute":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "NodePath.is_absolute takes no arguments")}
		return {"value": value.is_absolute()}
	if method == "is_empty":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "NodePath.is_empty takes no arguments")}
		return {"value": value.is_empty()}
	if method == "get_concatenated_names":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "NodePath.get_concatenated_names takes no arguments")}
		if value.is_empty():
			return {"value": &""}
		return {"value": value.get_concatenated_names()}
	if method == "get_concatenated_subnames":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "NodePath.get_concatenated_subnames takes no arguments")}
		if value.is_empty():
			return {"value": &""}
		return {"value": value.get_concatenated_subnames()}
	if method == "get_as_property_path":
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "NodePath.get_as_property_path takes no arguments")}
		return {"value": value.get_as_property_path()}
	return {"error": _err("scenario.method_unsupported", "method '" + method + "' is not supported on NodePath")}


func _inject_read_bool(step: Dictionary, key: String, required: bool, default_value: bool):
	if not step.has(key):
		if required:
			return {"error": _err("scenario.malformed", "inject_input requires field '" + key + "'")}
		return {"value": default_value}
	var value = step.get(key)
	if typeof(value) != TYPE_BOOL:
		return {"error": _err("scenario.malformed", "inject_input field '" + key + "' must be a bool")}
	return {"value": bool(value)}


func _inject_read_int(step: Dictionary, key: String, required: bool, default_value: int):
	if not step.has(key):
		if required:
			return {"error": _err("scenario.malformed", "inject_input requires field '" + key + "'")}
		return {"value": default_value}
	var value = step.get(key)
	if not _is_integer(value):
		return {"error": _err("scenario.malformed", "inject_input field '" + key + "' must be an integer")}
	return {"value": int(value)}


func _inject_read_number(step: Dictionary, key: String, required: bool, default_value: float):
	if not step.has(key):
		if required:
			return {"error": _err("scenario.malformed", "inject_input requires field '" + key + "'")}
		return {"value": default_value}
	var value = step.get(key)
	if not _is_number(value):
		return {"error": _err("scenario.malformed", "inject_input field '" + key + "' must be a number")}
	if not is_finite(float(value)):
		return {"error": _err("scenario.argument_invalid", "inject_input field '" + key + "' must be a finite number")}
	return {"value": float(value)}


func _inject_read_modifiers(step: Dictionary):
	var mask := 0
	var shift = _inject_read_bool(step, "shift", false, false)
	if shift.has("error"):
		return shift
	if bool(shift["value"]):
		mask |= 1 << 25
	var ctrl = _inject_read_bool(step, "ctrl", false, false)
	if ctrl.has("error"):
		return ctrl
	if bool(ctrl["value"]):
		mask |= 1 << 28
	var alt = _inject_read_bool(step, "alt", false, false)
	if alt.has("error"):
		return alt
	if bool(alt["value"]):
		mask |= 1 << 26
	var meta = _inject_read_bool(step, "meta", false, false)
	if meta.has("error"):
		return meta
	if bool(meta["value"]):
		mask |= 1 << 27
	return {"value": mask}


func _inject_read_device(step: Dictionary, default_device: int):
	var read = _inject_read_int(step, "device", false, default_device)
	if read.has("error"):
		return read
	var device = int(read["value"])
	if device < -2147483648 or device > 2147483647:
		return {"error": _err("scenario.argument_invalid", "inject_input field 'device' is outside the 32-bit device id range")}
	return {"value": device}


func _step_inject_input(step: Dictionary):
	var kind_value = step.get("kind")
	if typeof(kind_value) != TYPE_STRING or str(kind_value) == "":
		return _err("scenario.malformed", "inject_input requires field 'kind'")
	var kind := str(kind_value)
	if kind == "key":
		var pressed = _inject_read_bool(step, "pressed", true, false)
		if pressed.has("error"):
			return pressed["error"]
		var echo = _inject_read_bool(step, "echo", false, false)
		if echo.has("error"):
			return echo["error"]
		var keycode = _inject_read_int(step, "keycode", false, 0)
		if keycode.has("error"):
			return keycode["error"]
		var physical = _inject_read_int(step, "physical_keycode", false, 0)
		if physical.has("error"):
			return physical["error"]
		var label = _inject_read_int(step, "key_label", false, 0)
		if label.has("error"):
			return label["error"]
		for pair in [["keycode", int(keycode["value"])], ["physical_keycode", int(physical["value"])], ["key_label", int(label["value"])]]:
			if int(pair[1]) < 0 or int(pair[1]) > 2147483647:
				return _err("scenario.argument_invalid", "inject_input field '" + str(pair[0]) + "' must be a non-negative 32-bit integer")
		if int(keycode["value"]) == 0 and int(physical["value"]) == 0 and int(label["value"]) == 0:
			return _err("scenario.argument_invalid", "inject_input key event requires keycode, physical_keycode, or key_label")
		var location = _inject_read_int(step, "location", false, 0)
		if location.has("error"):
			return location["error"]
		if int(location["value"]) < 0 or int(location["value"]) > 2:
			return _err("scenario.argument_invalid", "inject_input field 'location' must be between 0 and 2")
		var unicode = _inject_read_int(step, "unicode", false, 0)
		if unicode.has("error"):
			return unicode["error"]
		if int(unicode["value"]) < 0 or int(unicode["value"]) > 1114111:
			return _err("scenario.argument_invalid", "inject_input field 'unicode' must be a Unicode code point between 0 and 1114111")
		var device = _inject_read_device(step, 16)
		if device.has("error"):
			return device["error"]
		var modifiers = _inject_read_modifiers(step)
		if modifiers.has("error"):
			return modifiers["error"]
		_pending_inputs.append({
			"type": "key",
			"device": int(device["value"]),
			"keycode": int(keycode["value"]),
			"physical_keycode": int(physical["value"]),
			"key_label": int(label["value"]),
			"location": int(location["value"]),
			"pressed": bool(pressed["value"]),
			"echo": bool(echo["value"]),
			"modifiers": int(modifiers["value"]),
			"unicode": int(unicode["value"]),
		})
		return null
	if kind == "mouse_button":
		var pressed = _inject_read_bool(step, "pressed", true, false)
		if pressed.has("error"):
			return pressed["error"]
		var button = _inject_read_int(step, "button", true, 0)
		if button.has("error"):
			return button["error"]
		if int(button["value"]) < 1 or int(button["value"]) > 9:
			return _err("scenario.argument_invalid", "inject_input field 'button' must be between 1 and 9")
		var double_click = _inject_read_bool(step, "double_click", false, false)
		if double_click.has("error"):
			return double_click["error"]
		var x = _inject_read_number(step, "x", true, 0.0)
		if x.has("error"):
			return x["error"]
		var y = _inject_read_number(step, "y", true, 0.0)
		if y.has("error"):
			return y["error"]
		var device = _inject_read_device(step, 32)
		if device.has("error"):
			return device["error"]
		var modifiers = _inject_read_modifiers(step)
		if modifiers.has("error"):
			return modifiers["error"]
		_pending_inputs.append({
			"type": "mouse_button",
			"device": int(device["value"]),
			"button": int(button["value"]),
			"pressed": bool(pressed["value"]),
			"double_click": bool(double_click["value"]),
			"modifiers": int(modifiers["value"]),
			"x": float(x["value"]),
			"y": float(y["value"]),
		})
		return null
	if kind == "mouse_motion":
		var x = _inject_read_number(step, "x", true, 0.0)
		if x.has("error"):
			return x["error"]
		var y = _inject_read_number(step, "y", true, 0.0)
		if y.has("error"):
			return y["error"]
		var relative_x = _inject_read_number(step, "relative_x", false, 0.0)
		if relative_x.has("error"):
			return relative_x["error"]
		var relative_y = _inject_read_number(step, "relative_y", false, 0.0)
		if relative_y.has("error"):
			return relative_y["error"]
		var device = _inject_read_device(step, 32)
		if device.has("error"):
			return device["error"]
		var modifiers = _inject_read_modifiers(step)
		if modifiers.has("error"):
			return modifiers["error"]
		_pending_inputs.append({
			"type": "mouse_motion",
			"device": int(device["value"]),
			"modifiers": int(modifiers["value"]),
			"x": float(x["value"]),
			"y": float(y["value"]),
			"relative_x": float(relative_x["value"]),
			"relative_y": float(relative_y["value"]),
		})
		return null
	if kind == "focus":
		var focused = _inject_read_bool(step, "focused", true, false)
		if focused.has("error"):
			return focused["error"]
		_pending_inputs.append({
			"type": "focus",
			"focused": bool(focused["value"]),
		})
		return null
	return _err("scenario.argument_invalid", "unsupported inject_input kind '" + kind + "'")


func _apply_event_modifiers(ev: InputEvent, mask: int) -> void:
	if (mask & (1 << 25)) != 0:
		ev.shift_pressed = true
	if (mask & (1 << 28)) != 0:
		ev.ctrl_pressed = true
	if (mask & (1 << 26)) != 0:
		ev.alt_pressed = true
	if (mask & (1 << 27)) != 0:
		ev.meta_pressed = true


func _trace_vec_json(v: Vector2) -> String:
	return "[" + _js(v.x) + "," + _js(v.y) + "]"


func _flush_pending_inputs() -> void:
	if _pending_inputs.is_empty():
		return
	var pending = _pending_inputs
	_pending_inputs = []
	for item in pending:
		var kind := str(item["type"])
		if kind == "key":
			var ev := InputEventKey.new()
			ev.device = int(item["device"])
			ev.keycode = int(item["keycode"])
			ev.physical_keycode = int(item["physical_keycode"])
			ev.key_label = int(item["key_label"])
			ev.location = int(item["location"])
			ev.pressed = bool(item["pressed"])
			ev.echo = bool(item["echo"])
			ev.unicode = int(item["unicode"])
			_apply_event_modifiers(ev, int(item["modifiers"]))
			Input.parse_input_event(ev)
			Input.flush_buffered_events()
			_trace_lines.append(
				'{"v":1,"event":"input_event","kind":"key","frame":' + str(_frames)
				+ ',"pressed":' + _js(bool(item["pressed"]))
				+ ',"keycode":' + str(int(item["keycode"]))
				+ ',"physical_keycode":' + str(int(item["physical_keycode"]))
				+ ',"key_label":' + str(int(item["key_label"]))
				+ ',"echo":' + _js(bool(item["echo"]))
				+ ',"modifiers":' + str(int(item["modifiers"]))
				+ "}"
			)
		elif kind == "mouse_button":
			var ev := InputEventMouseButton.new()
			ev.device = int(item["device"])
			ev.button_index = int(item["button"])
			ev.pressed = bool(item["pressed"])
			ev.double_click = bool(item["double_click"])
			ev.position = Vector2(float(item["x"]), float(item["y"]))
			ev.global_position = ev.position
			_apply_event_modifiers(ev, int(item["modifiers"]))
			Input.parse_input_event(ev)
			Input.flush_buffered_events()
			var mapped := root.get_mouse_position()
			_trace_lines.append(
				'{"v":1,"event":"input_event","kind":"mouse_button","frame":' + str(_frames)
				+ ',"pressed":' + _js(bool(item["pressed"]))
				+ ',"button":' + str(int(item["button"]))
				+ ',"double_click":' + _js(bool(item["double_click"]))
				+ ',"modifiers":' + str(int(item["modifiers"]))
				+ ',"window_position":' + _trace_vec_json(ev.position)
				+ ',"position":' + _trace_vec_json(mapped)
				+ "}"
			)
		elif kind == "mouse_motion":
			var ev := InputEventMouseMotion.new()
			ev.device = int(item["device"])
			ev.position = Vector2(float(item["x"]), float(item["y"]))
			ev.global_position = ev.position
			var relative := Vector2(float(item["relative_x"]), float(item["relative_y"]))
			ev.relative = relative
			ev.screen_relative = relative
			_apply_event_modifiers(ev, int(item["modifiers"]))
			Input.parse_input_event(ev)
			Input.flush_buffered_events()
			var mapped := root.get_mouse_position()
			var viewport_relative := root.get_final_transform().affine_inverse().basis_xform(ev.relative)
			_trace_lines.append(
				'{"v":1,"event":"input_event","kind":"mouse_motion","frame":' + str(_frames)
				+ ',"modifiers":' + str(int(item["modifiers"]))
				+ ',"window_position":' + _trace_vec_json(ev.position)
				+ ',"position":' + _trace_vec_json(mapped)
				+ ',"relative":' + _trace_vec_json(ev.relative)
				+ ',"viewport_relative":' + _trace_vec_json(viewport_relative)
				+ "}"
			)
		elif kind == "focus":
			var focused := bool(item["focused"])
			if focused:
				notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			else:
				notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			_trace_lines.append(
				'{"v":1,"event":"input_event","kind":"focus","frame":' + str(_frames)
				+ ',"focused":' + _js(focused)
				+ "}"
			)


func _step_ui_state(name: String):
	var focus_path := ""
	var hover_path := ""
	var focus_control = root.gui_get_focus_owner()
	if focus_control != null:
		focus_path = str(focus_control.get_path())
	var hover_control = root.gui_get_hovered_control()
	if hover_control != null:
		hover_path = str(hover_control.get_path())
	_trace_lines.append(
		'{"v":1,"event":"ui_state","name":' + _js(name)
		+ ',"focus":' + _js(focus_path)
		+ ',"hover":' + _js(hover_path)
		+ "}"
	)
	return null


func _step_snapshot(name: String, step: Dictionary):
	var has_from = step.has("from_var")
	var has_target = step.has("target")
	if has_from == has_target:
		return _err("scenario.malformed", "snapshot requires exactly one of 'from_var' or 'target'")
	var value
	if has_from:
		if typeof(step.get("from_var")) != TYPE_STRING or str(step.get("from_var")) == "":
			return _err("scenario.malformed", "snapshot field 'from_var' must be a string")
		var var_name = str(step.get("from_var"))
		if not _vars.has(var_name):
			return _err("scenario.variable_missing", "scenario variable '" + var_name + "' is not defined")
		value = _norm(_vars[var_name])
	else:
		if typeof(step.get("target")) != TYPE_STRING or str(step.get("target")) == "":
			return _err("scenario.malformed", "snapshot field 'target' must be a string")
		var path = str(step.get("target"))
		var node = _find_node(path)
		if node == null:
			return _err("scenario.target_not_found", "node target '" + path + "' was not found")
		value = {"ref": str(node.get_path())}
	_trace_lines.append(
		'{"v":1,"event":"snapshot","name":' + _js(name) + ',"value":' + _js(value) + "}"
	)
	return null


func _parse_target(step: Dictionary, action: String):
	var has_target = step.has("target")
	var has_var = step.has("target_var")
	if has_target == has_var:
		return null
	if has_target:
		if typeof(step.get("target")) != TYPE_STRING or str(step.get("target")) == "":
			return null
		return {"kind": "node", "path": str(step.get("target"))}
	if typeof(step.get("target_var")) != TYPE_STRING or str(step.get("target_var")) == "":
		return null
	return {"kind": "var", "name": str(step.get("target_var"))}


func _parse_expr_value(raw):
	if typeof(raw) == TYPE_DICTIONARY and raw.size() == 1 and raw.has("$$var"):
		if typeof(raw["$$var"]) != TYPE_STRING or str(raw["$$var"]) == "":
			return null
		return {"kind": "variable", "name": str(raw["$$var"])}
	return {"kind": "literal", "raw": raw}


func _parse_value_expr(step: Dictionary, _action: String):
	var has_value = step.has("value")
	var has_var = step.has("value_var")
	if has_value == has_var:
		return null
	if has_value:
		return _parse_expr_value(step.get("value"))
	if typeof(step.get("value_var")) != TYPE_STRING or str(step.get("value_var")) == "":
		return null
	return {"kind": "variable", "name": str(step.get("value_var"))}


func _parse_named_expr(step: Dictionary, field: String, _action: String):
	var var_field: String = field + "_var"
	var has_value = step.has(field)
	var has_var = step.has(var_field)
	if has_value == has_var:
		return null
	if has_value:
		return _parse_expr_value(step.get(field))
	if typeof(step.get(var_field)) != TYPE_STRING or str(step.get(var_field)) == "":
		return null
	return {"kind": "variable", "name": str(step.get(var_field))}


func _parse_args(step: Dictionary, _action: String):
	if not step.has("args"):
		return []
	var raw = step.get("args")
	if typeof(raw) != TYPE_ARRAY:
		return null
	var args := []
	for item in raw:
		if typeof(item) == TYPE_DICTIONARY and item.size() == 1 and item.has("$$var"):
			if typeof(item["$$var"]) != TYPE_STRING or str(item["$$var"]) == "":
				return null
			args.append({"kind": "variable", "name": str(item["$$var"])})
		elif typeof(item) == TYPE_DICTIONARY and item.size() == 1 and item.has("$var"):
			if typeof(item["$var"]) != TYPE_STRING or str(item["$var"]) == "":
				return null
			args.append({"kind": "variable", "name": str(item["$var"])})
		else:
			var expr = _parse_expr_value(item)
			if expr == null:
				return null
			args.append(expr)
	return args


func _eval_expr(expr: Dictionary):
	if expr["kind"] == "literal":
		return {"value": _norm_tree(expr["raw"])}
	var name = expr["name"]
	if not _vars.has(name):
		return null
	return {"value": _vars[name]}


func _eval_exprs(exprs: Array):
	var values := []
	for expr in exprs:
		var evaluated = _eval_expr(expr)
		if evaluated == null:
			return null
		values.append(evaluated["value"])
	return values


func _find_node(path: String):
	if not path.begins_with("/"):
		return null
	return root.get_node_or_null(NodePath(path))


func _norm_tree(value):
	var t = typeof(value)
	if t == TYPE_ARRAY:
		var out := []
		for item in value:
			out.append(_norm_tree(item))
		return out
	if t == TYPE_DICTIONARY:
		var out := {}
		for key in value.keys():
			out[key] = _norm_tree(value[key])
		return out
	return _norm(value)


func _norm_float(value: float):
	if is_nan(value):
		return {"float": "nan"}
	if is_inf(value):
		return {"float": "inf" if value > 0.0 else "-inf"}
	if value == floor(value) and value >= -9007199254740991.0 and value <= 9007199254740991.0:
		return int(value)
	return value


func _container_type_name(builtin: int, class_type_name: String) -> String:
	if builtin == TYPE_OBJECT and class_type_name != "":
		return "Object:" + class_type_name
	return type_string(builtin)


func _norm_packed(value, key: String):
	var items := []
	for item in value:
		items.append(_norm(item))
	return {key: items}


func _norm(value):
	if value == null:
		return null
	var t = typeof(value)
	if t == TYPE_FLOAT:
		return _norm_float(value)
	if t == TYPE_STRING_NAME:
		return {"string_name": str(value)}
	if t == TYPE_NODE_PATH:
		return {"node_path": str(value)}
	if t == TYPE_RID:
		if not value.is_valid():
			return {"rid": 0}
		var rid_key := str(value)
		if not _rid_ids.has(rid_key):
			_rid_ids[rid_key] = _rid_ids.size() + 1
		return {"rid": int(_rid_ids[rid_key])}
	if t == TYPE_ARRAY:
		if value.is_typed():
			var items := []
			for item in value:
				items.append(_norm(item))
			return {
				"typed_array": {
					"type": _container_type_name(value.get_typed_builtin(), str(value.get_typed_class_name())),
					"value": items,
				}
			}
		var out := []
		for item in value:
			out.append(_norm(item))
		return out
	if t == TYPE_DICTIONARY:
		if value.is_typed():
			var entries := []
			for key in value.keys():
				entries.append([_norm(key), _norm(value[key])])
			return {
				"typed_dictionary": {
					"key_type": _container_type_name(value.get_typed_key_builtin(), str(value.get_typed_key_class_name())),
					"value_type": _container_type_name(value.get_typed_value_builtin(), str(value.get_typed_value_class_name())),
					"entries": entries,
				}
			}
		var all_string_keys := true
		for key in value.keys():
			var kt = typeof(key)
			if kt != TYPE_STRING and kt != TYPE_STRING_NAME:
				all_string_keys = false
		if all_string_keys:
			var out := {}
			for key in value.keys():
				out[str(key)] = _norm(value[key])
			return out
		var entries := []
		for key in value.keys():
			entries.append([_norm(key), _norm(value[key])])
		return {"dictionary": entries}
	if t == TYPE_PACKED_BYTE_ARRAY:
		return _norm_packed(value, "packed_byte_array")
	if t == TYPE_PACKED_INT32_ARRAY:
		return _norm_packed(value, "packed_int32_array")
	if t == TYPE_PACKED_INT64_ARRAY:
		return _norm_packed(value, "packed_int64_array")
	if t == TYPE_PACKED_FLOAT32_ARRAY:
		return _norm_packed(value, "packed_float32_array")
	if t == TYPE_PACKED_FLOAT64_ARRAY:
		return _norm_packed(value, "packed_float64_array")
	if t == TYPE_PACKED_STRING_ARRAY:
		return _norm_packed(value, "packed_string_array")
	if t == TYPE_PACKED_VECTOR2_ARRAY:
		return _norm_packed(value, "packed_vector2_array")
	if t == TYPE_PACKED_VECTOR3_ARRAY:
		return _norm_packed(value, "packed_vector3_array")
	if t == TYPE_PACKED_VECTOR4_ARRAY:
		return _norm_packed(value, "packed_vector4_array")
	if t == TYPE_PACKED_COLOR_ARRAY:
		return _norm_packed(value, "packed_color_array")
	if t == TYPE_VECTOR2:
		return {"vector2": [_norm_float(value.x), _norm_float(value.y)]}
	if t == TYPE_VECTOR2I:
		return {"vector2i": [value.x, value.y]}
	if t == TYPE_RECT2:
		return {"rect2": [_norm_float(value.position.x), _norm_float(value.position.y), _norm_float(value.size.x), _norm_float(value.size.y)]}
	if t == TYPE_TRANSFORM2D:
		return {"transform2d": [
			_norm_float(value.x.x), _norm_float(value.x.y),
			_norm_float(value.y.x), _norm_float(value.y.y),
			_norm_float(value.origin.x), _norm_float(value.origin.y),
		]}
	if t == TYPE_VECTOR3:
		return {"vector3": [_norm_float(value.x), _norm_float(value.y), _norm_float(value.z)]}
	if t == TYPE_VECTOR3I:
		return {"vector3i": [value.x, value.y, value.z]}
	if t == TYPE_VECTOR4:
		return {"vector4": [_norm_float(value.x), _norm_float(value.y), _norm_float(value.z), _norm_float(value.w)]}
	if t == TYPE_VECTOR4I:
		return {"vector4i": [value.x, value.y, value.z, value.w]}
	if t == TYPE_PLANE:
		return {"plane": [_norm_float(value.normal.x), _norm_float(value.normal.y), _norm_float(value.normal.z), _norm_float(value.d)]}
	if t == TYPE_QUATERNION:
		return {"quaternion": [_norm_float(value.x), _norm_float(value.y), _norm_float(value.z), _norm_float(value.w)]}
	if t == TYPE_AABB:
		return {"aabb": [
			_norm_float(value.position.x), _norm_float(value.position.y), _norm_float(value.position.z),
			_norm_float(value.size.x), _norm_float(value.size.y), _norm_float(value.size.z),
		]}
	if t == TYPE_BASIS:
		return {"basis": [
			_norm_float(value.x.x), _norm_float(value.x.y), _norm_float(value.x.z),
			_norm_float(value.y.x), _norm_float(value.y.y), _norm_float(value.y.z),
			_norm_float(value.z.x), _norm_float(value.z.y), _norm_float(value.z.z),
		]}
	if t == TYPE_TRANSFORM3D:
		return {"transform3d": [
			_norm_float(value.basis.x.x), _norm_float(value.basis.x.y), _norm_float(value.basis.x.z),
			_norm_float(value.basis.y.x), _norm_float(value.basis.y.y), _norm_float(value.basis.y.z),
			_norm_float(value.basis.z.x), _norm_float(value.basis.z.y), _norm_float(value.basis.z.z),
			_norm_float(value.origin.x), _norm_float(value.origin.y), _norm_float(value.origin.z),
		]}
	if t == TYPE_PROJECTION:
		return {"projection": [
			_norm_float(value.x.x), _norm_float(value.x.y), _norm_float(value.x.z), _norm_float(value.x.w),
			_norm_float(value.y.x), _norm_float(value.y.y), _norm_float(value.y.z), _norm_float(value.y.w),
			_norm_float(value.z.x), _norm_float(value.z.y), _norm_float(value.z.z), _norm_float(value.z.w),
			_norm_float(value.w.x), _norm_float(value.w.y), _norm_float(value.w.z), _norm_float(value.w.w),
		]}
	if t == TYPE_COLOR:
		return {"color": [_norm_float(value.r), _norm_float(value.g), _norm_float(value.b), _norm_float(value.a)]}
	if t == TYPE_OBJECT:
		if value is Window and value == get_root():
			return {"object": "Window"}
		if value is Node:
			if value.is_inside_tree():
				return {"ref": str(value.get_path())}
			return {"object": str(value.get_class())}
		if value is ConfigFile:
			return {"object": "ConfigFile"}
		return {"object": str(value.get_class())}
	if t == TYPE_CALLABLE:
		return {"callable": {"method": str(value.get_method()), "valid": value.is_valid()}}
	if t == TYPE_SIGNAL:
		var signal_object = value.get_object()
		var signal_valid = signal_object != null and is_instance_valid(signal_object) and str(value.get_name()) != ""
		return {"signal": {"name": str(value.get_name()), "valid": signal_valid}}
	return value


func _js(value) -> String:
	match typeof(value):
		TYPE_NIL:
			return "null"
		TYPE_BOOL:
			return "true" if value else "false"
		TYPE_INT:
			return str(value)
		TYPE_FLOAT:
			if is_nan(value):
				return "null"
			if value == floor(value) and value >= -9007199254740991.0 and value <= 9007199254740991.0:
				return str(int(value))
			return String.num(value, 18)
		TYPE_STRING, TYPE_STRING_NAME, TYPE_NODE_PATH:
			return JSON.stringify(str(value), "", false, true)
		TYPE_ARRAY:
			var parts := PackedStringArray()
			for item in value:
				parts.append(_js(item))
			return "[" + ",".join(parts) + "]"
		TYPE_DICTIONARY:
			var parts := PackedStringArray()
			for key in value.keys():
				parts.append(JSON.stringify(str(key), "", false, true) + ":" + _js(value[key]))
			return "{" + ",".join(parts) + "}"
	return JSON.stringify(value, "", false, true)


func _is_numeric_type(t: int) -> bool:
	return t == TYPE_INT or t == TYPE_FLOAT


func _is_stringish_type(t: int) -> bool:
	return t == TYPE_STRING or t == TYPE_STRING_NAME


func _loose_equal(a, b) -> bool:
	var ta = typeof(a)
	var tb = typeof(b)
	if ta == tb:
		return a == b
	if _is_numeric_type(ta) and _is_numeric_type(tb):
		return float(a) == float(b)
	if _is_stringish_type(ta) and _is_stringish_type(tb):
		return str(a) == str(b)
	return false


func _compare_values(a, b, op: String):
	var ta = typeof(a)
	var tb = typeof(b)
	if op == "eq" or op == "ne":
		var compatible: bool = ta == tb or (_is_numeric_type(ta) and _is_numeric_type(tb)) \
			or (_is_stringish_type(ta) and _is_stringish_type(tb))
		if not compatible:
			return {"error": _err("scenario.argument_invalid", "values of incompatible types cannot be compared with '" + op + "'")}
		var equal: bool
		if ta == TYPE_FLOAT and tb == TYPE_FLOAT and is_nan(a):
			equal = false
		elif _is_stringish_type(ta) and _is_stringish_type(tb):
			equal = str(a) == str(b)
		elif _is_numeric_type(ta) and _is_numeric_type(tb) and ta != tb:
			equal = float(a) == float(b)
		else:
			equal = a == b
		return {"value": equal if op == "eq" else not equal}
	var orderable: bool = (_is_numeric_type(ta) and _is_numeric_type(tb)) \
		or (_is_stringish_type(ta) and _is_stringish_type(tb))
	if not orderable:
		return {"error": _err("scenario.argument_invalid", "values of incompatible types cannot be ordered")}
	var cmp := 0
	if _is_numeric_type(ta) and _is_numeric_type(tb):
		if ta == TYPE_INT and tb == TYPE_INT:
			if int(a) < int(b):
				cmp = -1
			elif int(a) > int(b):
				cmp = 1
		else:
			var fa = float(a)
			var fb = float(b)
			if is_nan(fa) or is_nan(fb):
				return {"error": _err("scenario.argument_invalid", "values cannot be ordered")}
			if fa < fb:
				cmp = -1
			elif fa > fb:
				cmp = 1
	else:
		var sa = str(a)
		var sb = str(b)
		if sa < sb:
			cmp = -1
		elif sa > sb:
			cmp = 1
	if op == "lt":
		return {"value": cmp < 0}
	if op == "le":
		return {"value": cmp <= 0}
	if op == "gt":
		return {"value": cmp > 0}
	return {"value": cmp >= 0}


func _collect_project_files(dir_path: String, rel_dir: String, out: Array) -> void:
	for d in DirAccess.get_directories_at(dir_path):
		if d == ".godot" or d == ".git":
			continue
		var child_rel := d if rel_dir == "" else rel_dir + "/" + d
		_collect_project_files(dir_path.path_join(d), child_rel, out)
	for f in DirAccess.get_files_at(dir_path):
		var file_rel := f if rel_dir == "" else rel_dir + "/" + f
		out.append(file_rel)


func _header_uid_from_text(text: String) -> String:
	for line in text.split("\n"):
		var trimmed := line.strip_edges()
		if trimmed == "" or trimmed.begins_with(";"):
			continue
		if trimmed.begins_with("[gd_scene") or trimmed.begins_with("[gd_resource"):
			var idx := trimmed.find("uid=\"")
			if idx < 0:
				return ""
			var start := idx + 5
			var end := trimmed.find("\"", start)
			if end < 0:
				return ""
			return trimmed.substr(start, end - start)
		return ""
	return ""


func _register_project_uids() -> void:
	var paths: Array = []
	_collect_project_files("res://", "", paths)
	paths.sort()
	for rel in paths:
		var rel_text := str(rel)
		var path := "res://" + rel_text
		if rel_text.ends_with(".uid"):
			var file := FileAccess.open(path, FileAccess.READ)
			if file == null:
				continue
			var line := file.get_line().strip_edges()
			file.close()
			var id := ResourceUID.text_to_id(line)
			if id != -1 and not ResourceUID.has_id(id):
				ResourceUID.add_id(id, path.substr(0, path.length() - 4))
		elif rel_text.ends_with(".tscn") or rel_text.ends_with(".tres"):
			var file := FileAccess.open(path, FileAccess.READ)
			if file == null:
				continue
			var content := file.get_as_text()
			file.close()
			var uid_text := _header_uid_from_text(content)
			if uid_text != "":
				var id := ResourceUID.text_to_id(uid_text)
				if id != -1 and not ResourceUID.has_id(id):
					ResourceUID.add_id(id, path)
		elif rel_text.ends_with(".res") or rel_text.ends_with(".scn"):
			var bin_uid := _binary_header_uid(path)
			if bin_uid >= 0 and not ResourceUID.has_id(bin_uid):
				ResourceUID.add_id(bin_uid, path)


func _valid_capture_name(name: String) -> bool:
	if name == "" or name == "." or name == "..":
		return false
	if name.begins_with(".") or name.ends_with("."):
		return false
	for i in range(name.length()):
		var code := name.unicode_at(i)
		var is_alpha := (code >= 65 and code <= 90) or (code >= 97 and code <= 122)
		var is_digit := code >= 48 and code <= 57
		if not (is_alpha or is_digit or code == 46 or code == 95 or code == 45):
			return false
	return true


func _step_capture_frame(step: Dictionary):
	var raw_name = step.get("name")
	if typeof(raw_name) != TYPE_STRING or not _valid_capture_name(str(raw_name)):
		return _err(
			"capture.name_invalid",
			"capture_frame requires a safe name containing only letters, digits, '.', '_' or '-'"
		)
	var name := str(raw_name)
	var has_target := step.has("target")
	var has_target_var := step.has("target_var")
	if has_target and has_target_var:
		return _err("scenario.malformed", "capture_frame accepts only one of 'target' or 'target_var'")
	var target_node = null
	var target_path := "/root"
	if has_target_var:
		if typeof(step.get("target_var")) != TYPE_STRING or str(step.get("target_var")) == "":
			return _err("scenario.malformed", "capture_frame field 'target_var' must be a string")
		var variable := str(step.get("target_var"))
		if not _vars.has(variable):
			return _err("scenario.variable_missing", "scenario variable '" + variable + "' is not defined")
		var value = _vars[variable]
		if typeof(value) != TYPE_OBJECT or not is_instance_valid(value):
			return _err("capture.target_invalid", "capture target '" + variable + "' is no longer valid")
		if value is Window:
			if value != get_root():
				return _err("capture.target_unsupported", "capture target '" + variable + "' is not the root Window")
		elif value is SubViewport:
			target_node = value
			target_path = str(value.get_path())
		else:
			return _err("capture.target_unsupported", "capture target '" + variable + "' is not a supported Viewport")
	elif has_target:
		if typeof(step.get("target")) != TYPE_STRING:
			return _err("scenario.malformed", "capture_frame field 'target' must be a string")
		var target_text := str(step.get("target"))
		if target_text != "root" and target_text != "/root":
			var node = null
			if target_text.begins_with("/"):
				node = root.get_node_or_null(NodePath(target_text))
			elif _root_node != null:
				node = _root_node.get_node_or_null(NodePath(target_text))
			if node == null or not (node is SubViewport):
				return _err("capture.target_unsupported", "viewport capture target '" + target_text + "' is not a supported Viewport")
			target_node = node
			target_path = str(node.get_path())
	if _capture_names.has(name):
		return _err("capture.name_duplicate", "capture name '" + name + "' is already used")
	_capture_names[name] = true
	var width := int(ProjectSettings.get_setting("display/window/size/viewport_width", 1152))
	var height := int(ProjectSettings.get_setting("display/window/size/viewport_height", 648))
	if target_node != null:
		width = target_node.size.x
		height = target_node.size.y
	if _capture_dir != "":
		var target_viewport: Viewport = get_root()
		if target_node != null:
			target_viewport = target_node
		if target_viewport == null:
			return _err("capture.render_failed", "capture target viewport is unavailable")
		var texture := target_viewport.get_texture()
		if texture == null:
			return _err("capture.render_failed", "capture target texture is unavailable")
		var image = texture.get_image()
		if image == null or image.is_empty():
			return _err("capture.render_failed", "could not read capture target image")
		width = image.get_width()
		height = image.get_height()
		var dir_err := DirAccess.make_dir_recursive_absolute(_capture_dir)
		if dir_err != OK:
			return _err("capture.encode_failed", "could not create capture directory '" + _capture_dir + "'")
		var sidecar_path := _capture_dir.path_join(name + ".png")
		var save_err := image.save_png(sidecar_path)
		if save_err != OK:
			return _err("capture.encode_failed", "could not write capture sidecar '" + sidecar_path + "'")
	_trace_lines.append(
		'{"v":1,"event":"frame_captured","name":' + _js(name)
		+ ',"frame":' + str(_frames)
		+ ',"target":' + _js(target_path)
		+ ',"width":' + str(width)
		+ ',"height":' + str(height)
		+ ',"format":"png"'
		+ ',"pixel_format":"rgba8"}'
	)
	return null


func _step_capture_audio(step: Dictionary):
	var raw_name = step.get("name")
	if typeof(raw_name) != TYPE_STRING or not _valid_capture_name(str(raw_name)):
		return _err(
			"capture.name_invalid",
			"capture_audio requires a safe name containing only letters, digits, '.', '_' or '-'"
		)
	var name := str(raw_name)
	if _capture_names.has(name):
		return _err("capture.name_duplicate", "capture name '" + name + "' is already used")
	_capture_names[name] = true
	var mix_rate := int(ProjectSettings.get_setting("audio/driver/mix_rate", 44100))
	var fps := int(round(1.0 / _process_delta)) if _process_delta > 0.0 else 60
	if fps <= 0:
		fps = 60
	var budget := mix_rate / fps
	var sample_count := _frames * budget
	_trace_lines.append(
		'{"v":1,"event":"audio_captured","name":' + _js(name)
		+ ',"frame":' + str(_frames)
		+ ',"sample_rate":' + str(mix_rate)
		+ ',"channels":2'
		+ ',"sample_count":' + str(sample_count)
		+ ',"format":"wav_pcm_s32le"}'
	)
	return null


func _optional_string(value):
	if value == null:
		return null
	if typeof(value) != TYPE_STRING or str(value) == "":
		return null
	return str(value)


func _string_or_empty(value) -> String:
	if typeof(value) == TYPE_STRING:
		return str(value)
	return ""


func _is_integer(value) -> bool:
	if typeof(value) == TYPE_INT:
		return true
	if typeof(value) == TYPE_FLOAT:
		return is_finite(value) and value == floor(value)
	return false


func _is_number(value) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT


func _err(code: String, message: String) -> Dictionary:
	return {"code": code, "message": message}


func _exit_code_for(code: String) -> int:
	if code.ends_with("_unsupported") or code == "resource.binary_compressed":
		return 3
	if code == "scenario.variable_missing" or code == "scenario.argument_invalid" or code == "scenario.malformed" or code == "scenario.action_unknown":
		return 2
	if code == "capture.name_invalid" or code == "capture.name_duplicate":
		return 2
	return 1


func _startup_fail(code: String, message: String, exit_code: int) -> void:
	_detach_logger()
	printerr("bloodot-oracle: " + code + ": " + message)
	_finished = true
	quit(exit_code)


func _fatal(code: String, message: String, exit_code: int) -> void:
	_detach_logger()
	printerr("bloodot-oracle: " + code + ": " + message)
	_finished = true
	quit(exit_code)


func _finish_run() -> void:
	if _finished:
		return
	_detach_logger()
	_trace_lines.append('{"v":1,"event":"run_finished","frames":' + str(_frames) + "}")
	var file := FileAccess.open(_out_path, FileAccess.WRITE)
	if file == null:
		printerr("bloodot-oracle: could not write trace file '" + _out_path + "'")
		_finished = true
		quit(1)
		return
	file.store_string("\n".join(_trace_lines) + "\n")
	file.close()
	_finished = true
	quit(0)


func _tilemap_layer_property_kind(prop: String) -> String:
	if prop == "tile_map_data":
		return "packed_byte_array"
	if prop == "tile_set":
		return "object"
	if prop in [
		"enabled", "occlusion_enabled", "x_draw_order_reversed",
		"collision_enabled", "use_kinematic_bodies", "navigation_enabled",
	]:
		return "bool"
	if prop in [
		"y_sort_origin", "rendering_quadrant_size", "physics_quadrant_size",
		"collision_visibility_mode", "navigation_visibility_mode",
	]:
		return "int"
	return ""


func _tilemap_node_call(node, method: String, args: Array):
	if str(node.get_class()) != "TileMapLayer":
		return null
	var no_args := [
		"fix_invalid_tiles", "clear", "get_used_cells", "get_tile_map_data_as_array",
		"update_internals", "notify_runtime_tile_data_update",
		"is_enabled", "get_tile_set", "is_occlusion_enabled", "is_navigation_enabled",
		"is_collision_enabled", "is_using_kinematic_bodies", "is_x_draw_order_reversed",
		"get_y_sort_origin", "get_rendering_quadrant_size", "get_physics_quadrant_size",
		"get_collision_visibility_mode", "get_navigation_visibility_mode",
		"get_navigation_map",
	]
	var one_vec := [
		"get_cell_source_id", "get_cell_atlas_coords", "get_cell_alternative_tile",
		"get_cell_tile_data", "is_cell_flipped_h", "is_cell_flipped_v", "is_cell_transposed",
		"erase_cell", "map_to_local", "get_surrounding_cells",
	]
	var one_bool := [
		"set_enabled", "set_occlusion_enabled", "set_navigation_enabled",
		"set_collision_enabled", "set_use_kinematic_bodies", "set_x_draw_order_reversed",
	]
	var one_int := [
		"set_y_sort_origin", "set_rendering_quadrant_size", "set_physics_quadrant_size",
		"set_collision_visibility_mode", "set_navigation_visibility_mode",
	]
	if method in no_args:
		if args.size() != 0:
			return {"error": _err("scenario.argument_invalid", "TileMapLayer." + method + " takes no arguments")}
	elif method == "local_to_map":
		if args.size() != 1 or typeof(args[0]) != TYPE_VECTOR2:
			return {"error": _err("scenario.argument_invalid", "TileMapLayer.local_to_map requires one Vector2 argument")}
	elif method in one_vec:
		if args.size() != 1 or typeof(args[0]) != TYPE_VECTOR2I:
			return {"error": _err("scenario.argument_invalid", "TileMapLayer." + method + " requires one Vector2i argument")}
	elif method == "get_used_cells_by_id":
		if args.size() > 3:
			return {"error": _err("scenario.argument_invalid", "TileMapLayer.get_used_cells_by_id accepts at most three arguments")}
		if args.size() >= 1 and typeof(args[0]) != TYPE_INT:
			return {"error": _err("scenario.argument_invalid", "TileMapLayer.get_used_cells_by_id source id must be an integer")}
		if args.size() >= 2 and typeof(args[1]) != TYPE_VECTOR2I:
			return {"error": _err("scenario.argument_invalid", "TileMapLayer.get_used_cells_by_id atlas coords must be a Vector2i")}
		if args.size() >= 3 and typeof(args[2]) != TYPE_INT:
			return {"error": _err("scenario.argument_invalid", "TileMapLayer.get_used_cells_by_id alternative must be an integer")}
	elif method == "get_neighbor_cell":
		if args.size() != 2 or typeof(args[0]) != TYPE_VECTOR2I or typeof(args[1]) != TYPE_INT:
			return {"error": _err("scenario.argument_invalid", "TileMapLayer.get_neighbor_cell requires Vector2i and integer arguments")}
	elif method == "set_cell":
		if args.size() < 1 or args.size() > 4 or typeof(args[0]) != TYPE_VECTOR2I:
			return {"error": _err("scenario.argument_invalid", "TileMapLayer.set_cell requires a Vector2i coordinate")}
		if args.size() >= 2 and typeof(args[1]) != TYPE_INT:
			return {"error": _err("scenario.argument_invalid", "TileMapLayer.set_cell source id must be an integer")}
		if args.size() >= 3 and typeof(args[2]) != TYPE_VECTOR2I:
			return {"error": _err("scenario.argument_invalid", "TileMapLayer.set_cell atlas coords must be a Vector2i")}
		if args.size() >= 4 and typeof(args[3]) != TYPE_INT:
			return {"error": _err("scenario.argument_invalid", "TileMapLayer.set_cell alternative must be an integer")}
	elif method == "set_tile_map_data_from_array":
		if args.size() != 1 or typeof(args[0]) != TYPE_PACKED_BYTE_ARRAY:
			return {"error": _err("scenario.argument_invalid", "TileMapLayer.set_tile_map_data_from_array requires a PackedByteArray")}
	elif method == "set_tile_set":
		if args.size() != 1 or (args[0] != null and not (args[0] is TileSet)):
			return {"error": _err("scenario.argument_invalid", "TileMapLayer.set_tile_set requires a TileSet or null")}
	elif method == "set_navigation_map":
		if args.size() != 1 or typeof(args[0]) != TYPE_RID:
			return {"error": _err("scenario.argument_invalid", "TileMapLayer.set_navigation_map requires a RID")}
	elif method in one_bool:
		if args.size() != 1 or typeof(args[0]) != TYPE_BOOL:
			return {"error": _err("scenario.argument_invalid", "TileMapLayer." + method + " requires a boolean")}
	elif method in one_int:
		if args.size() != 1 or typeof(args[0]) != TYPE_INT:
			return {"error": _err("scenario.argument_invalid", "TileMapLayer." + method + " requires an integer")}
	else:
		return null
	return {"value": node.callv(method, args)}


func _tilemap_object_call(target, method: String, args: Array):
	var cls_name := str(target.get_class())
	if cls_name == "TileSet":
		var methods := [
			"get_next_source_id", "add_source", "remove_source", "set_source_id",
			"get_source_count", "get_source_id", "has_source", "get_source",
			"set_tile_shape", "get_tile_shape", "set_tile_layout", "get_tile_layout",
			"set_tile_offset_axis", "get_tile_offset_axis", "set_tile_size", "get_tile_size",
			"set_uv_clipping", "is_uv_clipping",
			"get_physics_layers_count", "add_physics_layer", "remove_physics_layer",
			"set_physics_layer_collision_layer", "get_physics_layer_collision_layer",
			"set_physics_layer_collision_mask", "get_physics_layer_collision_mask",
			"set_physics_layer_collision_priority", "get_physics_layer_collision_priority",
			"get_navigation_layers_count", "add_navigation_layer", "remove_navigation_layer",
			"set_navigation_layer_layers", "get_navigation_layer_layers",
			"set_navigation_layer_layer_value", "get_navigation_layer_layer_value",
		]
		if not (method in methods):
			return null
		return {"value": target.callv(method, args)}
	if cls_name == "TileSetAtlasSource":
		var methods := [
			"set_texture", "get_texture", "set_margins", "get_margins",
			"set_separation", "get_separation", "set_texture_region_size",
			"get_texture_region_size", "set_use_texture_padding", "get_use_texture_padding",
			"create_tile", "remove_tile", "get_tile_size_in_atlas", "get_tile_at_coords",
			"get_tiles_count", "get_tile_id", "has_tile", "get_alternative_tiles_count",
			"get_alternative_tile_id", "has_alternative_tile", "create_alternative_tile",
			"remove_alternative_tile", "get_next_alternative_tile_id", "get_tile_data",
			"get_atlas_grid_size",
		]
		if not (method in methods):
			return null
		return {"value": target.callv(method, args)}
	if cls_name == "TileData":
		var methods := [
			"set_flip_h", "get_flip_h", "set_flip_v", "get_flip_v",
			"set_transpose", "get_transpose", "set_texture_origin", "get_texture_origin",
			"set_material", "get_material", "set_modulate", "get_modulate",
			"set_z_index", "get_z_index", "set_y_sort_origin", "get_y_sort_origin",
			"set_probability", "get_probability",
			"get_collision_polygons_count", "set_collision_polygons_count",
			"add_collision_polygon", "remove_collision_polygon",
			"set_collision_polygon_points", "get_collision_polygon_points",
			"set_collision_polygon_one_way", "is_collision_polygon_one_way",
			"set_collision_polygon_one_way_margin", "get_collision_polygon_one_way_margin",
			"set_constant_linear_velocity", "get_constant_linear_velocity",
			"set_constant_angular_velocity", "get_constant_angular_velocity",
			"set_navigation_polygon", "get_navigation_polygon",
		]
		if not (method in methods):
			return null
		var call_args := args.duplicate()
		if method == "set_collision_polygon_one_way_margin" and call_args.size() == 3:
			call_args[2] = float(args[2])
		elif method == "set_constant_angular_velocity" and call_args.size() == 2:
			call_args[1] = float(args[1])
		elif method == "set_probability" and call_args.size() == 1:
			call_args[0] = float(args[0])
		return {"value": target.callv(method, call_args)}
	return null
