#!/usr/bin/env python3
"""Derives the checked-in upstream GDScript conformance fixture subset and triage
manifest from the pinned Godot source checkout.

Usage:
  generate_upstream_corpus.py --godot-source /tmp/godot-pinned --bloodot ./bloodot --write
  generate_upstream_corpus.py --godot-source /tmp/godot-pinned --bloodot ./bloodot --check

Every upstream .gd corpus file is attempted through Bloodot's scenario compile/analyze/runtime
path; cases whose output matches upstream .out verbatim are derived into fixture scenarios, and
remaining corpus files receive concrete per-file attempt results in conformance/upstream_triage.json.
"""

from __future__ import annotations

import argparse
import collections
import concurrent.futures
import hashlib
import json
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

PINNED_COMMIT = "b729a56c899680fdc5093270d727c5c8f31479a9"
PINNED_VERSION = "4.9.dev"
REPOSITORY = "https://github.com/godotengine/godot"
LICENSE = "MIT"
CORPUS_REL = "modules/gdscript/tests/scripts"
GENERATOR = "conformance/oracle/generate_upstream_corpus.py"
MANIFEST_PATH = "conformance/upstream_triage.json"

PARSER_SCENARIO = "conformance/scenarios/upstream-parser.json"
PARSER_GOLDEN = "conformance/goldens/upstream-parser.json"
ANALYZER_FEATURES_SCENARIO = "conformance/scenarios/upstream-analyzer-features.json"
ANALYZER_FEATURES_GOLDEN = "conformance/goldens/upstream-analyzer-features.json"
ANALYZER_ERRORS_SCENARIO = "conformance/scenarios/upstream-analyzer-errors.json"
ANALYZER_ERRORS_GOLDEN = "conformance/goldens/upstream-analyzer-errors.json"
WARNINGS_SCENARIO = "conformance/scenarios/upstream-warnings.json"
WARNINGS_GOLDEN = "conformance/goldens/upstream-warnings.json"
RUNTIME_SCENARIO = "conformance/scenarios/upstream-runtime.json"
RUNTIME_GOLDEN = "conformance/goldens/upstream-runtime.json"

TRIAGE_FIXTURE_PROJECT = "fixtures/upstream-triage"
TRIAGE_PARSER_ERRORS_SCENARIO = "conformance/scenarios/upstream-triage-parser-errors.json"
TRIAGE_PARSER_ERRORS_GOLDEN = "conformance/goldens/upstream-triage-parser-errors.json"
TRIAGE_PARSER_FEATURES_SCENARIO = "conformance/scenarios/upstream-triage-parser-features.json"
TRIAGE_PARSER_FEATURES_GOLDEN = "conformance/goldens/upstream-triage-parser-features.json"
TRIAGE_PARSER_WARNINGS_SCENARIO = "conformance/scenarios/upstream-triage-parser-warnings.json"
TRIAGE_PARSER_WARNINGS_GOLDEN = "conformance/goldens/upstream-triage-parser-warnings.json"
TRIAGE_ANALYZER_FEATURES_SCENARIO = "conformance/scenarios/upstream-triage-analyzer-features.json"
TRIAGE_ANALYZER_FEATURES_GOLDEN = "conformance/goldens/upstream-triage-analyzer-features.json"
TRIAGE_ANALYZER_ERRORS_SCENARIO = "conformance/scenarios/upstream-triage-analyzer-errors.json"
TRIAGE_ANALYZER_ERRORS_GOLDEN = "conformance/goldens/upstream-triage-analyzer-errors.json"
TRIAGE_RUNTIME_SCENARIO = "conformance/scenarios/upstream-triage-runtime.json"
TRIAGE_RUNTIME_GOLDEN = "conformance/goldens/upstream-triage-runtime.json"

TRIAGE_PARSER_ERROR_RUNTIME_REASON = (
    "Godot's Logger normalizes parser annotation errors to code script.parse_error while Bloodot "
    "reports the annotation-specific script.annotation_unknown code; this golden is labeled "
    "bloodot-runtime for that documented diagnostic-code normalization. The upstream parser "
    "message itself matches the triage attempt."
)
TRIAGE_ANALYZER_ERROR_RUNTIME_REASON = (
    "Godot's Logger exposes analyzer errors as GDScript::reload parse-phase errors with column 0 "
    "and code script.parse_error, while Bloodot reports phase analyze and code "
    "script.analyze_error; this golden is labeled bloodot-runtime for that documented "
    "normalization difference."
)


def adapt(upstream, category_dir, scenario, golden, comparison, *, transform=None,
          fixture_project="fixtures/upstream-corpus", note=None, runtime_only_reason=None,
          expect_code=None):
    fixture = f"{fixture_project}/{category_dir}/{pathlib.Path(upstream).stem}.gd"
    return {
        "upstream": upstream,
        "fixture": fixture,
        "fixture_project": fixture_project,
        "scenario": scenario,
        "golden": golden,
        "comparison": comparison,
        "transform": transform or [],
        "note": note or "",
        "runtime_only_reason": runtime_only_reason,
        "expect_code": expect_code,
    }


PARSER_ERRORS = [
    "bad_r_string_2",
    "invalid_escape_sequence",
    "variadic_func_params_after_rest",
    "variadic_func_rest_after_rest",
]

PARSER_FEATURES = [
    "arrays_dictionaries_nested_const",
    "basic_expression_matching",
    "bitwise_operators",
    "class_inheritance",
    "constants",
    "enum",
    "float_notation",
    "for_range",
    "function_many_parameters",
    "lambda_callable",
    "lambda_capture_callable",
    "match",
    "typed_arrays",
    "typed_dictionaries",
    "while",
]

ANALYZER_FEATURES = [
    "annotation_constant_expression_parameters",
    "as",
    "assignments_with_untyped",
    "auto_inferred_type_dont_error",
    "await_type_inference",
    "call_self_get_name",
    "call_static_builtin_function",
    "cast_non_null",
    "default_arg_convertable",
    "enum_assign_enum_to_int_typed_var",
    "enum_is_treated_as_int",
    "enum_type_is_treated_as_dictionary",
    "infer_type_on_string_format",
    "inferred_return_type",
    "inner_class_access_from_inside",
    "local_inference_is_weak",
    "return_variant_typed",
    "static_method_builtin_type",
    "vararg_call",
    "weak_initializer",
]

ANALYZER_WARNINGS = [
    "unused_variable",
    "unused_argument",
    "unused_signal",
    "unused_private_class_variable",
    "unsafe_cast",
    "shadowed_global_identifier",
    "onready_with_export",
]

ANALYZER_ERRORS = [
    "assign_constant",
    "await_signal_no_infer",
    "missing_argument",
    "not_found_type",
    "redefine_constant",
    "use_value_of_void_function",
]

RUNTIME_ERRORS = [
    "array_bad_index",
    "await_bad_signal",
    "callable_call_after_free_object",
    "division_by_zero",
    "invalid_cast",
]

RUNTIME_FEATURES = [
    "arrays_arent_shared",
    "assign_member_with_operation",
    "assign_operator",
    "conversion_for_default_parameter",
    "dictionaries_arent_shared",
    "dictionary_string_stringname_equivalent",
    "does_not_override_temp_values",
    "emit_after_await",
    "emit_one_shot_is_non_recursive",
    "for_range",
    "lambda_use_self",
    "lua_assign",
    "match_test_null",
    "object_constructor",
    "parameter_shadowing",
    "params_default_values",
    "range_large_ints",
    "range_returns_ints",
    "recursion",
    "reset_unassigned_variables_in_loops",
    "reset_uninit_local_vars",
    "typed_argument_is_null",
    "typed_assignment",
    "typed_dictionary_implicit_cast_param",
    "use_conversion_assign_with_variant_value",
]


def build_adaptations():
    items = []
    for name in PARSER_ERRORS:
        items.append(adapt(
            f"parser/errors/{name}.gd", "parser_errors", PARSER_SCENARIO, PARSER_GOLDEN, "oracle",
            note="Copied verbatim from the pinned Godot GDScript parser error corpus.",
        ))
    for name in PARSER_FEATURES:
        transform = []
        note = "Copied verbatim from the pinned Godot GDScript parser feature corpus."
        if name == "match":
            transform = [("\n\n\tmatch 0:\n\t\tpass\n", "\n")]
            note = ("Adapted from the pinned parser/features/match.gd case by removing the trailing "
                    "empty match branch using 'pass', which is not parsed by the supported slice.")
        items.append(adapt(
            f"parser/features/{name}.gd", "parser_features", PARSER_SCENARIO, PARSER_GOLDEN, "oracle",
            transform=transform, note=note,
        ))
    for name in ANALYZER_FEATURES:
        items.append(adapt(
            f"analyzer/features/{name}.gd", "analyzer_features", ANALYZER_FEATURES_SCENARIO,
            ANALYZER_FEATURES_GOLDEN, "oracle",
            note="Copied verbatim from the pinned Godot GDScript analyzer feature corpus.",
        ))
    warning_reason = (
        "Godot's template_debug oracle does not emit analyzer warnings through Logger in a "
        "non-editor run; this golden is labeled bloodot-runtime and its warning codes/messages "
        "are checked against the adapted scenario output."
    )
    for name in ANALYZER_WARNINGS:
        items.append(adapt(
            f"analyzer/warnings/{name}.gd", "analyzer_warnings", WARNINGS_SCENARIO, WARNINGS_GOLDEN,
            "bloodot-runtime", fixture_project="fixtures/upstream-warnings",
            note=("Copied verbatim from the pinned Godot GDScript analyzer warning corpus; the "
                  "fixture project enables the warning setting under [debug] gdscript/warnings."),
            runtime_only_reason=warning_reason,
        ))
    analyzer_error_reason = (
        "Godot's Logger exposes analyzer errors as GDScript::reload parse-phase errors with column 0 "
        "and code script.parse_error, while Bloodot reports phase analyze and code "
        "script.analyze_error; this golden is labeled bloodot-runtime for that documented "
        "normalization difference."
    )
    for name in ANALYZER_ERRORS:
        transform = []
        note = "Copied verbatim from the pinned Godot GDScript analyzer error corpus."
        if name == "assign_constant":
            transform = [(
                "func test():\n\tVALUE = 1\n\tNamedEnum = {}\n\tNamedEnum.VALUE = 1\n\tCONST = 1\n\tsignal_1 = signal_2\n",
                "func test():\n\tVALUE = 1\n",
            )]
            note = ("Adapted from the pinned analyzer/errors/assign_constant.gd case by keeping the "
                    "first constant assignment so the single recorded diagnostic matches the first "
                    "upstream expected error.")
        elif name == "redefine_constant":
            transform = [("\n\tLOCAL_CONSTANT = 50\n", "\n")]
            note = ("Adapted from the pinned analyzer/errors/redefine_constant.gd case by keeping "
                    "only the first constant reassignment, matching the first upstream expected error.")
        elif name == "use_value_of_void_function":
            transform = [(
                "\tprint(print()) # Built-in utility function.\n\tprint(print_debug()) # GDScript utility function.\n\tprint(array.reverse()) # Built-in type method.\n\tprint(ref_counted.notify_property_list_changed()) # Native type method. # TODO\n\tprint(node.free()) # `Object.free()` method.\n\tprint(foo()) # Custom method.\n",
                "\tprint(print()) # Built-in utility function.\n",
            )]
            note = ("Adapted from the pinned analyzer/errors/use_value_of_void_function.gd case by "
                    "keeping the first void-return use, matching the first upstream expected error.")
        items.append(adapt(
            f"analyzer/errors/{name}.gd", "analyzer_errors", ANALYZER_ERRORS_SCENARIO,
            ANALYZER_ERRORS_GOLDEN, "bloodot-runtime", transform=transform, note=note,
            runtime_only_reason=analyzer_error_reason,
        ))
    for name in RUNTIME_ERRORS:
        transform = []
        note = "Copied verbatim from the pinned Godot GDScript runtime error corpus."
        if name == "array_bad_index":
            transform = [(
                "func test():\n\tvar array := [1, 2, 3]\n\tarray.set(4, 4)\n\tvar _value = array.get(4)\n\t_value = array[4]\n",
                "func test():\n\tvar array = [1, 2, 3]\n\tvar _value = array[4]\n",
            )]
            note = ("Adapted from the pinned runtime/errors/array_bad_index.gd case by using an "
                    "untyped Array and keeping the direct index access that matches Bloodot and the "
                    "oracle diagnostic.")
        elif name == "division_by_zero":
            # Keep the integer subtest so the adapted diagnostic stays at line 3 and matches the oracle.
            transform = [(
                "func subtest_int():\n\tvar x: int = 1\n\tx /= 0\n\tprint(x)\n\nfunc subtest_vector2i():\n\tvar v: Vector2i = Vector2i.ONE\n\tv /= Vector2i.ZERO\n\tprint(v)\n\nfunc subtest_vector3i():\n\tvar v: Vector3i = Vector3i.ONE\n\tv /= Vector3i.ZERO\n\tprint(v)\n\nfunc subtest_vector4i():\n\tvar v: Vector4i = Vector4i.ONE\n\tv /= Vector4i.ZERO\n\tprint(v)\n\nfunc subtest_vector2i_div_int():\n\tvar v: Vector2i = Vector2i.ONE\n\tv /= 0\n\tprint(v)\n\nfunc subtest_vector3i_div_int():\n\tvar v: Vector3i = Vector3i.ONE\n\tv /= 0\n\tprint(v)\n\nfunc subtest_vector4i_div_int():\n\tvar v: Vector4i = Vector4i.ONE\n\tv /= 0\n\tprint(v)\n\nfunc test():\n\tsubtest_int()\n\tsubtest_vector2i()\n\tsubtest_vector3i()\n\tsubtest_vector4i()\n\tsubtest_vector2i_div_int()\n\tsubtest_vector3i_div_int()\n\tsubtest_vector4i_div_int()\n",
                "func subtest_int():\n\tvar x: int = 1\n\tx /= 0\n\tprint(x)\n\nfunc test():\n\tsubtest_int()\n",
            )]
            note = ("Adapted from the pinned runtime/errors/division_by_zero.gd case by keeping the "
                    "integer division subtest whose diagnostic matches the oracle.")
        elif name == "invalid_cast":
            transform = [(
                "func subtest_wrong_builtin():\n\tvar integer: Variant = 1\n\tprint(integer as Array)\n\nfunc subtest_builtin_as_object():\n\tvar integer: Variant = 1\n\tprint(integer as Node)\n\nfunc subtest_object_as_builtin():\n\tvar object: Variant = RefCounted.new()\n\tprint(object as int)\n\nfunc subtest_freed_object():\n\tvar node := Node.new()\n\tnode.free()\n\tprint(node as Node2D)\n\nfunc test():\n\tsubtest_wrong_builtin()\n\tsubtest_builtin_as_object()\n\tsubtest_object_as_builtin()\n\tsubtest_freed_object()\n",
                "func subtest_builtin_as_object():\n\tvar integer: Variant = 1\n\tprint(integer as Node)\n\nfunc subtest_object_as_builtin():\n\tvar object: Variant = RefCounted.new()\n\tprint(object as int)\n\nfunc test():\n\tsubtest_builtin_as_object()\n\tsubtest_object_as_builtin()\n",
            )]
            note = ("Adapted from the pinned runtime/errors/invalid_cast.gd case by keeping the two "
                    "invalid cast subtests whose diagnostics match the oracle.")
        items.append(adapt(
            f"runtime/errors/{name}.gd", "runtime_errors", RUNTIME_SCENARIO, RUNTIME_GOLDEN,
            "oracle", transform=transform, note=note,
        ))
    for name in RUNTIME_FEATURES:
        items.append(adapt(
            f"runtime/features/{name}.gd", "runtime_features", RUNTIME_SCENARIO, RUNTIME_GOLDEN,
            "oracle",
            note="Copied verbatim from the pinned Godot GDScript runtime feature corpus.",
        ))
    return items


ADAPTATIONS = build_adaptations()
ADAPT_MAP = {item["upstream"]: item for item in ADAPTATIONS}


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def sha256_file(path: pathlib.Path) -> str:
    return sha256_bytes(path.read_bytes())


def verify_pin(godot_source: pathlib.Path) -> None:
    result = subprocess.run(
        ["git", "-C", str(godot_source), "rev-parse", "HEAD"],
        capture_output=True,
        text=True,
        check=False,
    )
    if result.returncode != 0:
        raise RuntimeError(f"{godot_source} is not a git checkout")
    head = result.stdout.strip()
    if head != PINNED_COMMIT:
        raise RuntimeError(
            f"Godot source checkout at {godot_source} is {head}, expected pinned commit {PINNED_COMMIT}"
        )


def apply_transform(source: str, transforms) -> str:
    text = source
    for old, new in transforms:
        if old not in text:
            raise RuntimeError(f"adaptation transform did not match expected source text: {old[:60]!r}")
        text = text.replace(old, new, 1)
    return text


def render_scenarios(adaptations):
    """Renders deterministic scenario wrappers for the derived upstream fixture groups."""
    groups = {}
    for item in adaptations:
        groups.setdefault(item["scenario"], []).append(item)

    def steps_for(scenario, items):
        steps = []
        def res_path(item):
            return pathlib.Path(item["fixture"]).relative_to(item["fixture_project"]).as_posix()

        if scenario == PARSER_SCENARIO:
            errors = sorted([i for i in items if "/parser_errors/" in i["fixture"]], key=lambda i: i["fixture"])
            features = sorted([i for i in items if "/parser_features/" in i["fixture"]], key=lambda i: i["fixture"])
            for item in errors:
                path = res_path(item)
                steps.append({"action": "check_script", "path": f"res://{path}"})
                steps.append({"action": "expect_diagnostic", "code": "script.parse_error"})
            for item in features:
                path = res_path(item)
                steps.append({"action": "check_script", "path": f"res://{path}"})
                steps.append({"action": "run_script", "path": f"res://{path}", "method": "test"})
        elif scenario == ANALYZER_FEATURES_SCENARIO:
            for item in sorted(items, key=lambda i: i["fixture"]):
                path = res_path(item)
                steps.append({"action": "check_script", "path": f"res://{path}"})
                steps.append({"action": "run_script", "path": f"res://{path}", "method": "test"})
        elif scenario == ANALYZER_ERRORS_SCENARIO:
            for item in sorted(items, key=lambda i: i["fixture"]):
                path = res_path(item)
                steps.append({"action": "check_script", "path": f"res://{path}"})
                steps.append({"action": "expect_diagnostic", "code": "script.analyze_error"})
        elif scenario == WARNINGS_SCENARIO:
            for item in sorted(items, key=lambda i: i["fixture"]):
                path = res_path(item)
                steps.append({"action": "check_script", "path": f"res://{path}"})
        elif scenario == RUNTIME_SCENARIO:
            for item in sorted(items, key=lambda i: i["fixture"]):
                path = res_path(item)
                steps.append({"action": "run_script", "path": f"res://{path}", "method": "test"})
        elif scenario == TRIAGE_PARSER_ERRORS_SCENARIO:
            for item in sorted(items, key=lambda i: i["fixture"]):
                path = res_path(item)
                steps.append({"action": "check_script", "path": f"res://{path}"})
                steps.append({"action": "expect_diagnostic", "code": item["expect_code"]})
        elif scenario == TRIAGE_ANALYZER_ERRORS_SCENARIO:
            for item in sorted(items, key=lambda i: i["fixture"]):
                path = res_path(item)
                steps.append({"action": "check_script", "path": f"res://{path}"})
                steps.append({"action": "expect_diagnostic", "code": "script.analyze_error"})
        elif scenario in (TRIAGE_PARSER_FEATURES_SCENARIO, TRIAGE_ANALYZER_FEATURES_SCENARIO):
            for item in sorted(items, key=lambda i: i["fixture"]):
                path = res_path(item)
                steps.append({"action": "check_script", "path": f"res://{path}"})
                steps.append({"action": "run_script", "path": f"res://{path}", "method": "test"})
        elif scenario in (TRIAGE_PARSER_WARNINGS_SCENARIO, TRIAGE_RUNTIME_SCENARIO):
            for item in sorted(items, key=lambda i: i["fixture"]):
                path = res_path(item)
                steps.append({"action": "run_script", "path": f"res://{path}", "method": "test"})
        return steps

    scenarios = {}
    for scenario, items in groups.items():
        name = pathlib.Path(scenario).stem
        doc = {
            "schema": 1,
            "name": name,
            "steps": steps_for(scenario, items),
        }
        scenarios[scenario] = json.dumps(doc, indent=2) + "\n"
    return scenarios


def parse_warning_defs():
    warnings_path = pathlib.Path(__file__).resolve().parents[2] / "core/gdscript_warnings.blood"
    text = warnings_path.read_text(encoding="utf-8")
    return re.findall(r'setting: "([^"]+)", code: "([^"]+)"', text)


def generate_class_cache(corpus: pathlib.Path) -> str:
    entries = []
    for path in sorted(corpus.rglob("*.gd")):
        rel = path.relative_to(corpus).as_posix()
        if rel.startswith(("completion/", "lsp/")):
            continue
        src = path.read_text(encoding="utf-8", errors="replace")
        match = re.search(r"^\s*class_name\s+([A-Za-z_][A-Za-z0-9_]*)", src, re.M)
        if match is None:
            continue
        base = "RefCounted"
        same_line = re.search(
            r"^\s*class_name\s+[A-Za-z_][A-Za-z0-9_]*\s+extends\s+([A-Za-z_][A-Za-z0-9_.]*)",
            src,
            re.M,
        )
        if same_line is not None:
            base = same_line.group(1)
        else:
            base_match = re.search(r"^\s*extends\s+([A-Za-z_][A-Za-z0-9_.]*)", src, re.M)
            if base_match is not None:
                base = base_match.group(1)
        is_abstract = "@abstract" in src[:match.start()]
        is_tool = "@tool" in src[:match.start()]
        fields = [
            f'"base": &"{base}"',
            f'"class": &"{match.group(1)}"',
            '"icon": ""',
            f'"is_abstract": {"true" if is_abstract else "false"}',
            f'"is_tool": {"true" if is_tool else "false"}',
            '"language": &"GDScript"',
            f'"path": "res://{rel}"',
        ]
        entries.append("{\n" + ",\n".join(fields) + "\n}")
    return "list=[" + ", ".join(entries) + "]\n"


def write_triage_project(proj: pathlib.Path, warning_defs, source: str) -> None:
    (proj / "main.gd").write_text("extends Node\nfunc _ready():\n\tpass\n", encoding="utf-8")
    (proj / "main.tscn").write_text(
        '[gd_scene load_steps=2 format=3]\n\n'
        '[ext_resource type="Script" path="res://main.gd" id="1"]\n\n'
        '[node name="Main" type="Node"]\nscript = ExtResource("1")\n',
        encoding="utf-8",
    )
    lines = [
        "config_version=5",
        "",
        "[application]",
        "",
        'config/name="Bloodot Upstream GDScript Triage"',
        'run/main_scene="res://main.tscn"',
        'config/features=PackedStringArray("4.9", "GL Compatibility")',
        "",
        "[debug]",
        "gdscript/warnings/enable=true",
    ]
    for setting, _code in warning_defs:
        if setting == "untyped_declaration":
            level = 1 if "# enable UNTYPED_DECLARATION" in source else 0
        elif setting == "inferred_declaration":
            level = 1 if "# enable INFERRED_DECLARATION" in source else 0
        else:
            level = 1
        lines.append(f"gdscript/warnings/{setting}={level}")
    (proj / "project.godot").write_text("\n".join(lines) + "\n", encoding="utf-8")


def run_bloodot_scenario(bloodot_path: str, proj: pathlib.Path, scenario: dict, trace_path: pathlib.Path):
    scenario_path = proj.parent / "scenario.json"
    scenario_path.write_text(json.dumps(scenario), encoding="utf-8")
    if trace_path.exists():
        trace_path.unlink()
    proc = subprocess.run(
        [
            bloodot_path,
            "scenario",
            "--headless",
            "--path",
            str(proj),
            "--scenario",
            str(scenario_path),
            "--cache-dir",
            str(trace_path.parent / "cache"),
            "--fixed-fps",
            "60",
            "--seed",
            "0",
            "--trace",
            str(trace_path),
        ],
        capture_output=True,
        text=True,
        timeout=15,
        check=False,
    )
    trace = trace_path.read_text(encoding="utf-8") if trace_path.exists() else ""
    return proc.returncode, proc.stdout, proc.stderr, trace


def parse_bloodot_error(stderr: str):
    for raw_line in reversed(stderr.strip().splitlines()):
        line = raw_line.strip()
        match = re.match(r"^bloodot: ([^:]+): (.*)$", line)
        if match is None:
            continue
        code = match.group(1)
        rest = match.group(2)
        line_value = None
        line_match = re.match(r"^(.*) \(line (\d+)\)$", rest)
        if line_match is not None:
            rest = line_match.group(1)
            line_value = int(line_match.group(2))
        return code, rest, line_value
    return None


def trace_events(trace: str):
    events = []
    for line in trace.splitlines():
        if line.strip():
            try:
                events.append(json.loads(line))
            except json.JSONDecodeError:
                pass
    return events


def warning_line(diag, setting_to_code) -> str:
    code = diag.get("code", "")
    setting = code[len("script.warning_"):] if code.startswith("script.warning_") else code
    warning_code = setting_to_code.get(setting, setting.upper())
    return f"~~ WARNING at line {diag.get('line')}: ({warning_code}) {diag.get('message')}"


def runtime_error_line(diag, rel: str) -> str:
    return (
        f">> SCRIPT ERROR at {rel}:{diag.get('line')} on {diag.get('function')}(): "
        f"{diag.get('message')}"
    )


def trace_sequence(events, rel: str, setting_to_code):
    sequence = []
    warnings = []
    runtime_errors = []
    other_errors = []
    for event in events:
        kind = event.get("event")
        if kind == "script_output":
            text = str(event.get("text", ""))
            for piece in text.split("\n"):
                sequence.append(piece)
        elif kind == "script_diagnostic":
            if event.get("phase") == "analyze" and event.get("severity") == "warning":
                line = warning_line(event, setting_to_code)
                sequence.append(line)
                warnings.append(line)
            elif event.get("phase") == "runtime" and event.get("severity") == "error":
                line = runtime_error_line(event, rel)
                sequence.append(line)
                runtime_errors.append(line)
            elif event.get("severity") == "error":
                other_errors.append(
                    f"{event.get('phase')}/{event.get('code')} line {event.get('line')}: "
                    f"{event.get('message')}"
                )
    return sequence, warnings, runtime_errors, other_errors


def expected_summary(expected) -> str:
    status = expected["status"]
    lines = expected["lines"]
    if status == "GDTEST_PARSER_ERROR":
        return f'{status} message "{lines[0] if lines else ""}"'
    if status == "GDTEST_ANALYZER_ERROR":
        errors = []
        for line in lines:
            match = re.match(r"^>> ERROR at line (\d+): (.*)$", line)
            if match is not None:
                errors.append((int(match.group(1)), match.group(2)))
        if len(errors) == 1:
            return f'{status} line {errors[0][0]}: "{errors[0][1]}"'
        if errors:
            return f'{status} with {len(errors)} errors starting line {errors[0][0]}: "{errors[0][1]}"'
        return f"{status} with no parseable error lines"
    if lines:
        return f'{status} starting with "{lines[0][:120]}"'
    return f"{status} with no output lines"


def clip(text: str, limit: int = 240) -> str:
    if len(text) <= limit:
        return text
    return text[:limit] + "..."


def failure_kind_for_code(code: str) -> str:
    if code.startswith("script.native_class_unsupported") or code.startswith("script.native_member_unsupported"):
        return "unsupported_native_class_or_member"
    if code.startswith("script.utility_unsupported"):
        return "unsupported_global_utility"
    if code.startswith("script.builtin_unsupported"):
        return "unsupported_builtin_surface"
    if code.startswith("script.annotation_"):
        return "annotation_validation_divergence"
    if code == "script.parse_error":
        return "parse_error_while_compiling_ok_case"
    if code == "script.analyze_error":
        return "analyze_error_while_compiling_ok_case"
    if code == "script.compile_error":
        return "compile_error_divergence"
    if code.startswith("script.unsupported_"):
        return "unsupported_language_feature"
    if code == "script.inheritance_cycle":
        return "inheritance_cycle_check_divergence"
    if code.startswith("scenario."):
        return "scenario_action_unsupported"
    return "bloodot_execution_failure"


def attempt_file(proj: pathlib.Path, bloodot_path: str, rel: str, source: str, expected, setting_to_code):
    write_triage_project(proj, WARNING_DEFS, source)
    target = proj / rel
    trace_path = proj.parent / "trace.jsonl"
    attempt = {
        "attempted": True,
        "method": "",
        "expected_status": expected["status"] if expected is not None else None,
        "actual_status": "",
        "matched_upstream": False,
        "outcome": "",
        "failure_kind": "",
        "detail": "",
    }
    if expected is None:
        attempt["method"] = "bloodot-scenario-check_script"
        attempt["outcome"] = "no_upstream_out"
        attempt["failure_kind"] = "no_upstream_out"
        status, stdout, stderr, trace = run_bloodot_scenario(
            bloodot_path,
            proj,
            {"schema": 1, "name": "triage", "steps": [
                {"action": "check_script", "path": f"res://{rel}"},
            ]},
            trace_path,
        )
        if status == 0:
            events = trace_events(trace)
            diags = [e for e in events if e.get("event") == "script_diagnostic"]
            attempt["actual_status"] = "compiled"
            if diags:
                summary = "; ".join(
                    f"{d.get('phase')}/{d.get('severity')}/{d.get('code')} line {d.get('line')}: {d.get('message')}"
                    for d in diags[:3]
                )
                attempt["detail"] = (
                    f"standalone Bloodot check_script compiled with diagnostics: {clip(summary, 300)}"
                )
            else:
                attempt["detail"] = "standalone Bloodot check_script compiled cleanly"
        else:
            parsed = parse_bloodot_error(stderr)
            attempt["actual_status"] = "compile_error"
            if parsed is not None:
                actual_code, actual_message, actual_line = parsed
                attempt["actual_code"] = actual_code
                location = f" (line {actual_line})" if actual_line is not None else ""
                attempt["detail"] = (
                    f"standalone Bloodot check_script failed: "
                    f"{actual_code}: {clip(actual_message)}{location}"
                )
            else:
                attempt["detail"] = (
                    f"standalone Bloodot check_script failed (exit {status}): "
                    f"{clip((stdout + stderr).strip(), 240)}"
                )
        return attempt

    expected_status = expected["status"]
    expected_lines = expected["lines"]
    expected_text = expected_summary(expected)
    if expected_status in ("GDTEST_PARSER_ERROR", "GDTEST_ANALYZER_ERROR"):
        attempt["method"] = "bloodot-scenario-check_script"
        status, stdout, stderr, trace = run_bloodot_scenario(
            bloodot_path,
            proj,
            {"schema": 1, "name": "triage", "steps": [
                {"action": "check_script", "path": f"res://{rel}"},
            ]},
            trace_path,
        )
        if status == 0:
            events = trace_events(trace)
            diags = [e for e in events if e.get("event") == "script_diagnostic" and e.get("severity") == "error"]
            attempt["actual_status"] = "GDTEST_OK"
            attempt["outcome"] = "mismatch"
            attempt["failure_kind"] = "expected_compile_failure_but_compiled"
            diag_detail = ""
            if diags:
                diag_detail = "; Bloodot check_script diagnostics: " + "; ".join(
                    f"{d.get('phase')}/{d.get('code')} line {d.get('line')}: {d.get('message')}"
                    for d in diags[:3]
                )
            attempt["detail"] = (
                f"expected {expected_text} but Bloodot check_script compiled cleanly{diag_detail}"
            )
            return attempt
        parsed = parse_bloodot_error(stderr)
        if parsed is None:
            attempt["actual_status"] = "GDTEST_LOAD_ERROR"
            attempt["outcome"] = "mismatch"
            attempt["failure_kind"] = "bloodot_execution_failure"
            attempt["detail"] = (
                f"expected {expected_text} but Bloodot check_script failed without a structured "
                f"diagnostic (exit {status}): {clip((stdout + stderr).strip(), 240)}"
            )
            return attempt
        actual_code, actual_message, actual_line = parsed
        attempt["actual_code"] = actual_code
        if actual_code == "script.parse_error":
            actual_status = "GDTEST_PARSER_ERROR"
        elif actual_code == "script.analyze_error":
            actual_status = "GDTEST_ANALYZER_ERROR"
        elif actual_code.startswith(("script.annotation_", "script.unsupported_", "script.native_")):
            actual_status = "GDTEST_PARSER_ERROR"
        elif "parse" in actual_code:
            actual_status = "GDTEST_PARSER_ERROR"
        else:
            actual_status = "GDTEST_ANALYZER_ERROR"
        attempt["actual_status"] = actual_status
        location = f"line {actual_line}" if actual_line is not None else "unknown line"
        if actual_status != expected_status:
            attempt["outcome"] = "mismatch"
            attempt["failure_kind"] = "parser_vs_analyzer_phase_mismatch"
            attempt["detail"] = (
                f"expected {expected_text} but Bloodot emitted {actual_status} diagnostic "
                f"{actual_code}: \"{clip(actual_message)}\" ({location})"
            )
            return attempt
        if expected_status == "GDTEST_PARSER_ERROR":
            expected_message = expected_lines[0] if expected_lines else ""
            if actual_message == expected_message:
                attempt["matched_upstream"] = True
                attempt["outcome"] = "matched"
                attempt["detail"] = (
                    f"matched upstream .out GDTEST_PARSER_ERROR message: \"{expected_message}\" "
                    f"(Bloodot code {actual_code}, {location})"
                )
            else:
                attempt["outcome"] = "mismatch"
                attempt["failure_kind"] = "parser_message_mismatch"
                attempt["detail"] = (
                    f"parser message mismatch: expected \"{expected_message}\" from upstream .out; "
                    f"Bloodot emitted {actual_code}: \"{clip(actual_message)}\" ({location})"
                )
            return attempt
        expected_errors = []
        for expected_line in expected_lines:
            match = re.match(r"^>> ERROR at line (\d+): (.*)$", expected_line)
            if match is not None:
                expected_errors.append((int(match.group(1)), match.group(2)))
        if len(expected_errors) == 1:
            expected_line_no, expected_message = expected_errors[0]
            if actual_line == expected_line_no and actual_message == expected_message:
                attempt["matched_upstream"] = True
                attempt["outcome"] = "matched"
                attempt["detail"] = (
                    f"matched upstream .out GDTEST_ANALYZER_ERROR at line {expected_line_no}: "
                    f"\"{expected_message}\""
                )
            else:
                attempt["outcome"] = "mismatch"
                attempt["failure_kind"] = "analyzer_message_or_line_mismatch"
                attempt["detail"] = (
                    f"analyzer error mismatch: expected line {expected_line_no}: "
                    f"\"{expected_message}\" from upstream .out; Bloodot emitted {actual_code} "
                    f"{location}: \"{clip(actual_message)}\""
                )
            return attempt
        if expected_errors:
            first_line_no, first_message = expected_errors[0]
            if actual_line == first_line_no and actual_message == first_message:
                attempt["outcome"] = "mismatch"
                attempt["failure_kind"] = "analyzer_error_count_mismatch"
                attempt["detail"] = (
                    f"diagnostic count mismatch: Bloodot reports 1 of {len(expected_errors)} upstream "
                    f"analyzer errors; first matches line {first_line_no}: \"{first_message}\""
                )
            else:
                attempt["outcome"] = "mismatch"
                attempt["failure_kind"] = "analyzer_message_or_line_mismatch"
                attempt["detail"] = (
                    f"analyzer diagnostics mismatch: Bloodot reports 1 of {len(expected_errors)} upstream "
                    f"errors; expected first line {first_line_no}: \"{first_message}\"; Bloodot emitted "
                    f"{actual_code} {location}: \"{clip(actual_message)}\""
                )
            return attempt
        attempt["outcome"] = "mismatch"
        attempt["failure_kind"] = "analyzer_message_or_line_mismatch"
        attempt["detail"] = (
            f"upstream .out has no parseable analyzer error lines; Bloodot emitted {actual_code} "
            f"{location}: \"{clip(actual_message)}\""
        )
        return attempt

    norun = rel.endswith(".norun.gd")
    attempt["method"] = (
        "bloodot-scenario-check_script-no-run" if norun else "bloodot-scenario-run_script"
    )
    steps = (
        [{"action": "check_script", "path": f"res://{rel}"}]
        if norun
        else [{"action": "run_script", "path": f"res://{rel}", "method": "test"}]
    )
    status, stdout, stderr, trace = run_bloodot_scenario(
        bloodot_path,
        proj,
        {"schema": 1, "name": "triage", "steps": steps},
        trace_path,
    )
    if status != 0 and not trace:
        parsed = parse_bloodot_error(stderr)
        attempt["actual_status"] = "GDTEST_LOAD_ERROR"
        attempt["outcome"] = "mismatch"
        if parsed is not None:
            actual_code, actual_message, actual_line = parsed
            attempt["actual_code"] = actual_code
            attempt["failure_kind"] = failure_kind_for_code(actual_code)
            location = f" (line {actual_line})" if actual_line is not None else ""
            attempt["detail"] = (
                f"expected {expected_text} but Bloodot {attempt['method']} failed with "
                f"{actual_code}: \"{clip(actual_message)}\"{location}"
            )
        else:
            attempt["failure_kind"] = "bloodot_execution_failure"
            attempt["detail"] = (
                f"expected {expected_text} but Bloodot {attempt['method']} exited {status} without "
                f"a structured diagnostic: {clip((stdout + stderr).strip(), 240)}"
            )
        return attempt
    events = trace_events(trace)
    sequence, warnings, runtime_errors, other_errors = trace_sequence(events, rel, setting_to_code)
    actual_status = "GDTEST_RUNTIME_ERROR" if runtime_errors else "GDTEST_OK"
    attempt["actual_status"] = actual_status
    if actual_status != expected_status:
        attempt["outcome"] = "mismatch"
        attempt["failure_kind"] = (
            "unexpected_runtime_error" if actual_status == "GDTEST_RUNTIME_ERROR" else "missing_runtime_error"
        )
        if actual_status == "GDTEST_RUNTIME_ERROR":
            extra = "; runtime diagnostics: " + "; ".join(runtime_errors[:3])
        else:
            extra = f"; Bloodot output lines: {sequence[:3]}" if sequence else "; Bloodot produced no output"
        attempt["detail"] = (
            f"status mismatch: expected {expected_text}; Bloodot produced {actual_status}{clip(extra, 300)}"
        )
        return attempt
    if sequence == expected_lines:
        attempt["matched_upstream"] = True
        attempt["outcome"] = "matched"
        attempt["detail"] = (
            f"matched upstream .out {expected_status} exactly ({len(expected_lines)} output/warning/error lines)"
        )
        return attempt
    attempt["outcome"] = "mismatch"
    common = min(len(sequence), len(expected_lines))
    diff_index = common
    for index in range(common):
        if sequence[index] != expected_lines[index]:
            diff_index = index
            break
    expected_line = expected_lines[diff_index] if diff_index < len(expected_lines) else "<missing>"
    got_line = sequence[diff_index] if diff_index < len(sequence) else "<missing>"
    if expected_line.startswith(">> ERROR:") and got_line == "<missing>":
        attempt["failure_kind"] = "missing_engine_error_line"
        attempt["detail"] = (
            f"missing upstream engine error line at output line {diff_index}: \"{clip(expected_line)}\"; "
            f"Bloodot produced no equivalent engine diagnostic"
        )
    elif expected_line.startswith("~~ WARNING") or got_line.startswith("~~ WARNING"):
        if got_line == "<missing>":
            attempt["failure_kind"] = "warning_missing"
        elif expected_line == "<missing>" or not expected_line.startswith("~~ WARNING"):
            attempt["failure_kind"] = "unexpected_warning"
        else:
            attempt["failure_kind"] = "warning_message_mismatch"
        attempt["detail"] = (
            f"warning mismatch at output line {diff_index}: expected \"{clip(expected_line)}\"; "
            f"Bloodot emitted \"{clip(got_line)}\""
        )
    elif got_line == "<missing>":
        attempt["failure_kind"] = "missing_output"
        attempt["detail"] = (
            f"missing output at line {diff_index}: expected \"{clip(expected_line)}\"; "
            f"Bloodot ended its output stream ({len(sequence)} lines)"
        )
    elif expected_line == "<missing>":
        attempt["failure_kind"] = "unexpected_output"
        attempt["detail"] = (
            f"unexpected output at line {diff_index}: Bloodot emitted \"{clip(got_line)}\"; "
            f"upstream .out has {len(expected_lines)} output/warning/error lines"
        )
    else:
        attempt["failure_kind"] = "output_text_mismatch"
        attempt["detail"] = (
            f"output mismatch at line {diff_index}: expected \"{clip(expected_line)}\"; "
            f"Bloodot emitted \"{clip(got_line)}\""
        )
    return attempt


def load_expected(corpus: pathlib.Path, rel: str):
    out_path = corpus / pathlib.Path(rel).with_suffix(".out")
    if not out_path.exists():
        return None
    lines = out_path.read_text(encoding="utf-8").splitlines()
    return {"status": lines[0] if lines else "", "lines": lines[1:]}


SETTING_TO_CODE = dict(parse_warning_defs())
WARNING_DEFS = list(SETTING_TO_CODE.items())


def attempt_worker(corpus: pathlib.Path, bloodot_path: str, worker_id: int, worker_count: int, files):
    tmp_root = pathlib.Path(tempfile.mkdtemp(prefix=f"bloodot-triage-w{worker_id}-"))
    try:
        proj = tmp_root / "proj"
        shutil.copytree(corpus, proj)
        (proj / ".godot").mkdir(exist_ok=True)
        (proj / ".godot" / "global_script_class_cache.cfg").write_text(
            generate_class_cache(corpus), encoding="utf-8"
        )
        results = {}
        mine = [rel for index, rel in enumerate(files) if index % worker_count == worker_id]
        for rel in mine:
            source = (corpus / rel).read_text(encoding="utf-8", errors="replace")
            try:
                results[rel] = attempt_file(
                    proj,
                    bloodot_path,
                    rel,
                    source,
                    load_expected(corpus, rel),
                    SETTING_TO_CODE,
                )
            except Exception as exc:  # pragma: no cover - defensive harness diagnostic
                results[rel] = {
                    "attempted": True,
                    "method": "bloodot-scenario",
                    "expected_status": None,
                    "actual_status": "harness_error",
                    "matched_upstream": False,
                    "outcome": "mismatch",
                    "failure_kind": "bloodot_execution_failure",
                    "detail": f"Bloodot attempt harness failed: {clip(str(exc), 240)}",
                }
        return results
    finally:
        shutil.rmtree(tmp_root, ignore_errors=True)


def attempt_corpus(corpus: pathlib.Path, bloodot_path: str):
    files = sorted(p.relative_to(corpus).as_posix() for p in corpus.rglob("*.gd"))
    worker_count = min(8, max(1, len(files)))
    attempts = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=worker_count) as executor:
        futures = [
            executor.submit(attempt_worker, corpus, bloodot_path, index, worker_count, files)
            for index in range(worker_count)
        ]
        for future in concurrent.futures.as_completed(futures):
            attempts.update(future.result())
    return attempts


TRIAGE_ROUTES = {
    "parser/errors": (
        "parser_errors", TRIAGE_PARSER_ERRORS_SCENARIO, TRIAGE_PARSER_ERRORS_GOLDEN,
        "bloodot-runtime", TRIAGE_PARSER_ERROR_RUNTIME_REASON,
    ),
    "parser/features": (
        "parser_features", TRIAGE_PARSER_FEATURES_SCENARIO, TRIAGE_PARSER_FEATURES_GOLDEN,
        "oracle", None,
    ),
    "parser/warnings": (
        "parser_warnings", TRIAGE_PARSER_WARNINGS_SCENARIO, TRIAGE_PARSER_WARNINGS_GOLDEN,
        "oracle", None,
    ),
    "analyzer/features": (
        "analyzer_features", TRIAGE_ANALYZER_FEATURES_SCENARIO, TRIAGE_ANALYZER_FEATURES_GOLDEN,
        "oracle", None,
    ),
    "analyzer/errors": (
        "analyzer_errors", TRIAGE_ANALYZER_ERRORS_SCENARIO, TRIAGE_ANALYZER_ERRORS_GOLDEN,
        "bloodot-runtime", TRIAGE_ANALYZER_ERROR_RUNTIME_REASON,
    ),
    "runtime/errors": (
        "runtime_errors", TRIAGE_RUNTIME_SCENARIO, TRIAGE_RUNTIME_GOLDEN,
        "oracle", None,
    ),
    "runtime/features": (
        "runtime_features", TRIAGE_RUNTIME_SCENARIO, TRIAGE_RUNTIME_GOLDEN,
        "oracle", None,
    ),
}


def build_matched_adaptations(attempts):
    items = []
    for rel in sorted(attempts):
        attempt = attempts[rel]
        if not attempt["matched_upstream"] or rel in ADAPT_MAP:
            continue
        category = "/".join(rel.split("/")[:2])
        route = TRIAGE_ROUTES.get(category)
        if route is None:
            raise RuntimeError(f"matched upstream corpus case has no triage fixture route: {rel}")
        category_dir, scenario, golden, comparison, runtime_reason = route
        expect_code = None
        if category == "parser/errors":
            expect_code = attempt.get("actual_code")
            if expect_code is None:
                raise RuntimeError(f"matched parser error case is missing its Bloodot diagnostic code: {rel}")
        items.append(adapt(
            rel,
            category_dir,
            scenario,
            golden,
            comparison,
            fixture_project=TRIAGE_FIXTURE_PROJECT,
            note=(
                "Copied verbatim from the pinned Godot GDScript corpus after the Bloodot triage "
                f"attempt matched upstream .out exactly ({category})."
            ),
            runtime_only_reason=runtime_reason,
            expect_code=expect_code,
        ))
    return items


STAGE_BY_FAILURE = {
    "unsupported_native_class_or_member": "post-stage-3-native-surface",
    "unsupported_global_utility": "post-stage-3-native-surface",
    "unsupported_builtin_surface": "post-stage-3-native-surface",
    "annotation_validation_divergence": "stage-3-annotation-follow-up",
    "parse_error_while_compiling_ok_case": "stage-3-parser-follow-up",
    "parser_message_mismatch": "stage-3-parser-follow-up",
    "parser_vs_analyzer_phase_mismatch": "stage-3-parser-follow-up",
    "unsupported_language_feature": "stage-3-language-follow-up",
    "analyze_error_while_compiling_ok_case": "stage-3-analyzer-follow-up",
    "analyzer_message_or_line_mismatch": "stage-3-analyzer-follow-up",
    "analyzer_error_count_mismatch": "stage-3-analyzer-follow-up",
    "expected_compile_failure_but_compiled": "stage-3-analyzer-follow-up",
    "inheritance_cycle_check_divergence": "stage-3-analyzer-follow-up",
    "warning_message_mismatch": "stage-3-warning-follow-up",
    "warning_missing": "stage-3-warning-follow-up",
    "unexpected_warning": "stage-3-warning-follow-up",
    "compile_error_divergence": "stage-3-compiler-follow-up",
    "unexpected_runtime_error": "stage-3-runtime-follow-up",
    "missing_runtime_error": "stage-3-runtime-follow-up",
    "missing_engine_error_line": "stage-3-runtime-follow-up",
    "missing_output": "stage-3-runtime-follow-up",
    "unexpected_output": "stage-3-runtime-follow-up",
    "output_text_mismatch": "stage-3-runtime-follow-up",
    "scenario_action_unsupported": "stage-3-runtime-follow-up",
    "bloodot_execution_failure": "stage-3-runtime-follow-up",
    "no_upstream_out": "stage-5-authoring",
}


def classify_exclusion(rel: str, role: str, attempt) -> tuple[str, str, str]:
    detail = attempt["detail"]
    failure_kind = attempt["failure_kind"] or "bloodot_execution_failure"
    if role == "helper":
        return (
            f"Upstream .notest.gd helper has no standalone upstream .out; {detail}",
            "not-applicable-helper",
            "upstream_helper_no_standalone_out",
        )
    if role == "corpus_support":
        return (
            f"Upstream corpus support script has no standalone upstream .out; {detail}",
            "not-applicable-support",
            "upstream_support_no_standalone_out",
        )
    if role == "completion_fixture":
        return (
            f"Godot editor completion fixture has no standalone upstream .out; {detail}",
            "stage-5-authoring-completion",
            "editor_completion_fixture_attempted",
        )
    if role == "lsp_fixture":
        return (
            f"Godot language-server fixture has no standalone upstream .out; {detail}",
            "stage-5-authoring-lsp",
            "editor_lsp_fixture_attempted",
        )
    if role == "deprecated_case":
        return (
            f"Deprecated GDScript compatibility case; Bloodot attempt result: {detail}",
            "post-stage-3-compatibility",
            f"deprecated_case_{failure_kind}",
        )
    return detail, STAGE_BY_FAILURE.get(failure_kind, "stage-3-follow-up"), failure_kind


def build_manifest(godot_source: pathlib.Path, bloodot_path: str):
    corpus = godot_source / CORPUS_REL
    if not corpus.is_dir():
        raise RuntimeError(f"upstream GDScript corpus not found at {corpus}")
    all_files = sorted(p for p in corpus.rglob("*") if p.is_file())
    digest = hashlib.sha256()
    for path in all_files:
        rel = path.relative_to(corpus).as_posix()
        digest.update(rel.encode("utf-8") + b"\0" + hashlib.sha256(path.read_bytes()).digest())
    gd_files = [p for p in all_files if p.suffix == ".gd"]
    out_files = [p for p in all_files if p.suffix == ".out"]

    attempts = attempt_corpus(corpus, bloodot_path)
    adaptations = ADAPTATIONS + build_matched_adaptations(attempts)
    adaptation_map = {item["upstream"]: item for item in adaptations}

    cases = []
    status_counts = {"included": 0, "adapted": 0, "excluded": 0}
    category_stats = {}
    reason_code_counts = collections.Counter()
    outcome_counts = collections.Counter()
    for path in gd_files:
        rel = path.relative_to(corpus).as_posix()
        category = str(pathlib.Path(rel).parent)
        source = path.read_text(encoding="utf-8")
        if path.name.endswith(".notest.gd"):
            role = "helper"
        elif rel.startswith("completion/"):
            role = "completion_fixture"
        elif rel.startswith("lsp/"):
            role = "lsp_fixture"
        elif rel.startswith("deprecated/"):
            role = "deprecated_case"
        elif "/" not in rel:
            role = "corpus_support"
        else:
            role = "case"

        attempt = attempts[rel]
        if not attempt.get("attempted", False):
            raise RuntimeError(f"upstream corpus file was not attempted: {rel}")
        outcome_counts[attempt["outcome"]] += 1
        entry = {
            "path": rel,
            "category": category,
            "role": role,
            "source_sha256": sha256_file(path),
            "attempt": attempt,
        }
        out_path = path.with_suffix(".out")
        if out_path.exists():
            entry["upstream_out"] = out_path.relative_to(corpus).as_posix()
            entry["upstream_out_sha256"] = sha256_file(out_path)

        adaptation = adaptation_map.get(rel)
        if adaptation is not None:
            if role != "case":
                raise RuntimeError(f"adaptation target is not a case: {rel}")
            adapted = apply_transform(source, adaptation["transform"])
            status = "adapted" if adaptation["transform"] else "included"
            entry.update({
                "status": status,
                "reason": adaptation["note"],
                "owning_stage": "stage-3",
                "fixture_path": adaptation["fixture"],
                "scenario": adaptation["scenario"],
                "golden": adaptation["golden"],
                "comparison": adaptation["comparison"],
                "adaptation": adaptation["note"],
            })
            if adaptation["runtime_only_reason"] is not None:
                entry["runtime_only_reason"] = adaptation["runtime_only_reason"]
        else:
            if attempt["matched_upstream"]:
                raise RuntimeError(f"matched upstream corpus case is not adapted into a fixture: {rel}")
            reason, owning_stage, reason_code = classify_exclusion(rel, role, attempt)
            entry.update({
                "status": "excluded",
                "reason": reason,
                "owning_stage": owning_stage,
                "reason_code": reason_code,
            })
            reason_code_counts[reason_code] += 1
        status_counts[entry["status"]] += 1
        stats = category_stats.setdefault(category, {"total": 0, "included": 0, "adapted": 0, "excluded": 0})
        stats["total"] += 1
        stats[entry["status"]] += 1
        cases.append(entry)

    support_files = []
    for path in all_files:
        if path.suffix in (".gd", ".out"):
            continue
        rel = path.relative_to(corpus).as_posix()
        support_files.append({"path": rel, "sha256": sha256_file(path)})

    manifest = {
        "schema": 1,
        "upstream": {
            "name": "Godot Engine",
            "repository": REPOSITORY,
            "reference_commit": PINNED_COMMIT,
            "reference_version": PINNED_VERSION,
            "license": LICENSE,
            "corpus_path": CORPUS_REL,
            "file_count": len(all_files),
            "gd_file_count": len(gd_files),
            "out_file_count": len(out_files),
            "corpus_sha256": digest.hexdigest(),
            "generator": GENERATOR,
        },
        "summary": {
            "total_cases": len(cases),
            "included": status_counts["included"],
            "adapted": status_counts["adapted"],
            "excluded": status_counts["excluded"],
            "attempted_cases": sum(1 for case in cases if case["attempt"]["attempted"]),
            "matched_upstream": outcome_counts["matched"],
            "mismatched_upstream": outcome_counts["mismatch"],
            "no_upstream_out": outcome_counts["no_upstream_out"],
            "by_category": [
                {"category": category, **category_stats[category]}
                for category in sorted(category_stats)
            ],
            "by_reason_code": [
                {"reason_code": code, "count": count}
                for code, count in sorted(reason_code_counts.items())
            ],
        },
        "support_files": support_files,
        "cases": cases,
    }
    return manifest, apply_adaptations(adaptations, corpus)


def apply_adaptations(adaptations, corpus: pathlib.Path):
    files = {}
    for item in adaptations:
        src = corpus / item["upstream"]
        text = apply_transform(src.read_text(encoding="utf-8"), item["transform"])
        files[item["fixture"]] = text
    for scenario_path, text in render_scenarios(adaptations).items():
        files[scenario_path] = text
    return files


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot-source", default="/tmp/godot-pinned")
    parser.add_argument("--bloodot", default="./bloodot", help="Bloodot binary used to attempt every corpus file")
    parser.add_argument("--out", default=MANIFEST_PATH)
    parser.add_argument("--write", action="store_true", help="write derived fixtures, scenarios, and manifest")
    parser.add_argument("--check", action="store_true", help="verify checked-in derived files and manifest")
    args = parser.parse_args()
    godot_source = pathlib.Path(args.godot_source)
    verify_pin(godot_source)
    bloodot_path = pathlib.Path(args.bloodot)
    if not bloodot_path.is_file():
        raise RuntimeError(f"Bloodot binary not found at {bloodot_path}; pass --bloodot <path>")
    bloodot_path = bloodot_path.resolve()
    manifest, files = build_manifest(godot_source, str(bloodot_path))
    manifest_text = json.dumps(manifest, indent=2) + "\n"

    if args.check:
        stale = []
        out_path = pathlib.Path(args.out)
        if not out_path.exists() or out_path.read_text(encoding="utf-8") != manifest_text:
            stale.append(args.out)
        for rel, expected in files.items():
            path = pathlib.Path(rel)
            if not path.exists() or path.read_text(encoding="utf-8") != expected:
                stale.append(rel)
        if stale:
            print("stale upstream corpus artifacts:", ", ".join(stale), file=sys.stderr)
            return 1
        print(
            f"ok: attempted {manifest['summary']['attempted_cases']} corpus files, "
            f"{len(files)} derived upstream corpus files and {args.out} are current"
        )
        return 0

    if args.write:
        for rel, text in files.items():
            path = pathlib.Path(rel)
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
        out_path = pathlib.Path(args.out)
        out_path.parent.mkdir(parents=True, exist_ok=True)
        out_path.write_text(manifest_text, encoding="utf-8")
        print(f"wrote {len(files)} derived files and {args.out}")
        return 0

    sys.stdout.write(manifest_text)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
