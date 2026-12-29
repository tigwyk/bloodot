#!/usr/bin/env python3
"""Derives the checked-in upstream GDScript conformance fixture subset and triage
manifest from the pinned Godot source checkout.

Usage:
  generate_upstream_corpus.py --godot-source /tmp/godot-pinned --write
  generate_upstream_corpus.py --godot-source /tmp/godot-pinned --check
"""

from __future__ import annotations

import argparse
import hashlib
import json
import pathlib
import re
import subprocess
import sys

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


def adapt(upstream, category_dir, scenario, golden, comparison, *, transform=None,
          fixture_project="fixtures/upstream-corpus", note=None, runtime_only_reason=None):
    fixture_dir = "fixtures/upstream-corpus" if fixture_project == "fixtures/upstream-corpus" else "fixtures/upstream-warnings"
    fixture = f"{fixture_dir}/{category_dir}/{pathlib.Path(upstream).stem}.gd"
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


def exclusion_for(path: str, category: str, role: str, source: str):
    if role == "helper":
        return (
            "Upstream test helper (.notest.gd) supporting other cases, not a standalone test case; "
            "no scenario adaptation.",
            "not-applicable-helper",
            "upstream_helper",
        )
    if role == "corpus_support":
        return (
            "Upstream corpus support script, not a standalone test case; retained as pinned corpus context.",
            "not-applicable-support",
            "upstream_support_script",
        )
    if role == "completion_fixture":
        return (
            "Godot editor completion/LSP fixture requiring completion database APIs; outside Stage 3 "
            "script runtime scenario conformance.",
            "stage-5-authoring",
            "editor_completion_fixture",
        )
    if role == "lsp_fixture":
        return (
            "Godot language server protocol fixture requiring the editor LSP server; outside Stage 3 "
            "script runtime scenario conformance.",
            "stage-5-authoring",
            "editor_lsp_fixture",
        )
    if role == "deprecated_case":
        return (
            "Deprecated GDScript compatibility case; current pinned language support takes precedence, "
            "compatibility ownership is tracked with later language coverage.",
            "stage-4-or-later",
            "deprecated_compatibility_case",
        )
    if ".notest.gd" in source:
        return (
            "Case depends on upstream .notest.gd helper scripts that are not adapted in the Stage 3 "
            "representative subset; tracked for later GDScript corpus expansion.",
            "stage-4-or-later",
            "depends_on_upstream_helper",
        )
    if category.startswith("parser/errors"):
        return (
            "Parser error case outside the Stage 3 adapted subset (exact message/line parity not "
            "verified by the adapted fixtures); tracked for later GDScript parser parity expansion.",
            "stage-4-or-later",
            "parser_error_not_selected",
        )
    if category.startswith("parser/features"):
        return (
            "Parser feature case outside the Stage 3 adapted representative subset; broader GDScript "
            "syntax parity is tracked for later stages.",
            "stage-4-or-later",
            "parser_feature_not_selected",
        )
    if category.startswith("parser/warnings"):
        return (
            "Parser warning case outside the Stage 3 warning subset; warning parity for this code is "
            "tracked for later warning coverage.",
            "stage-4-or-later",
            "parser_warning_not_selected",
        )
    if category.startswith("analyzer/errors"):
        return (
            "Analyzer error case outside the Stage 3 adapted representative subset (requires "
            "unsupported native surface or differs in diagnostic coverage); tracked for later "
            "GDScript analyzer parity expansion.",
            "stage-4-or-later",
            "analyzer_error_not_selected",
        )
    if category.startswith("analyzer/features"):
        return (
            "Analyzer feature case outside the Stage 3 adapted representative subset; broader "
            "GDScript type/analyzer parity is tracked for later stages.",
            "stage-4-or-later",
            "analyzer_feature_not_selected",
        )
    if category.startswith("analyzer/warnings"):
        return (
            "Analyzer warning case outside the Stage 3 implemented warning subset and adapted "
            "selection; tracked for later warning parity expansion.",
            "stage-4-or-later",
            "analyzer_warning_not_selected",
        )
    if category.startswith("runtime/errors"):
        return (
            "Runtime error case outside the Stage 3 adapted representative subset (requires "
            "unsupported native surface or differs in diagnostic normalization); tracked for later "
            "GDScript runtime parity expansion.",
            "stage-4-or-later",
            "runtime_error_not_selected",
        )
    if category.startswith("runtime/features"):
        return (
            "Runtime feature case outside the Stage 3 adapted representative subset; broader "
            "GDScript runtime/VM parity is tracked for later stages.",
            "stage-4-or-later",
            "runtime_feature_not_selected",
        )
    return (
        "Upstream corpus case not selected for the Stage 3 representative adaptation; tracked for "
        "later GDScript parity expansion.",
        "stage-4-or-later",
        "not_selected_stage3_subset",
    )


def build_manifest(godot_source: pathlib.Path):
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

    cases = []
    status_counts = {"included": 0, "adapted": 0, "excluded": 0}
    category_stats = {}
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

        entry = {
            "path": rel,
            "category": category,
            "role": role,
            "source_sha256": sha256_file(path),
        }
        out_path = path.with_suffix(".out")
        if out_path.exists():
            entry["upstream_out"] = out_path.relative_to(corpus).as_posix()
            entry["upstream_out_sha256"] = sha256_file(out_path)

        adaptation = ADAPT_MAP.get(rel)
        if adaptation is not None:
            if role != "case":
                raise RuntimeError(f"adaptation target is not a case: {rel}")
            adapted = apply_transform(source, adaptation["transform"])
            status = "adapted" if adaptation["transform"] else "included"
            fixture_path = pathlib.Path(adaptation["fixture"])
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
            reason, owning_stage, reason_code = exclusion_for(rel, category, role, source)
            entry.update({
                "status": "excluded",
                "reason": reason,
                "owning_stage": owning_stage,
                "reason_code": reason_code,
            })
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
            "by_category": [
                {"category": category, **category_stats[category]}
                for category in sorted(category_stats)
            ],
        },
        "support_files": support_files,
        "cases": cases,
    }
    return manifest, apply_adaptations(ADAPTATIONS, corpus)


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
    parser.add_argument("--out", default=MANIFEST_PATH)
    parser.add_argument("--write", action="store_true", help="write derived fixtures, scenarios, and manifest")
    parser.add_argument("--check", action="store_true", help="verify checked-in derived files and manifest")
    args = parser.parse_args()
    godot_source = pathlib.Path(args.godot_source)
    verify_pin(godot_source)
    manifest, files = build_manifest(godot_source)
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
        print(f"ok: {len(files)} derived upstream corpus files and {args.out} are current")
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
