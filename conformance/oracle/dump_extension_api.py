#!/usr/bin/env python3
"""Generate the pinned Godot extension API baseline subset used by Bloodot.

The pinned template_debug oracle binary does not include the editor-only
`--dump-extension-api` CLI option, so this offline generator derives the
`builtin_classes`, `utility_functions`, and `global_enums` sections from the
pinned Godot source documentation at the same commit. Provenance records the
exact source files and their hashes so the artifact stays reproducible and
honest about its origin.

Usage:
    conformance/oracle/dump_extension_api.py \
        --source /tmp/godot-pinned \
        --out metadata/godot_extension_api.json
"""

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import xml.etree.ElementTree as ET

PINNED_COMMIT = "b729a56c899680fdc5093270d727c5c8f31479a9"
PINNED_VERSION = "4.9.dev"
LICENSE = "MIT"

# Variant built-in class names in engine order (Variant::Type excluding Object,
# which ClassDB owns). Matches core/variant/variant.h order.
BUILTIN_NAMES = [
    "Nil",
    "bool",
    "int",
    "float",
    "String",
    "Vector2",
    "Vector2i",
    "Rect2",
    "Rect2i",
    "Vector3",
    "Vector3i",
    "Transform2D",
    "Vector4",
    "Vector4i",
    "Plane",
    "Quaternion",
    "AABB",
    "Basis",
    "Transform3D",
    "Projection",
    "Color",
    "StringName",
    "NodePath",
    "RID",
    "Callable",
    "Signal",
    "Dictionary",
    "Array",
    "PackedByteArray",
    "PackedInt32Array",
    "PackedInt64Array",
    "PackedFloat32Array",
    "PackedFloat64Array",
    "PackedStringArray",
    "PackedVector2Array",
    "PackedVector3Array",
    "PackedColorArray",
    "PackedVector4Array",
]

DOC_FILES = [
    "doc/classes/@GlobalScope.xml",
    "modules/gdscript/doc_classes/@GDScript.xml",
    "core/variant/variant_utility.cpp",
] + ["doc/classes/%s.xml" % name for name in BUILTIN_NAMES if name != "Nil"]

UTILITY_CATEGORY_SOURCE = "core/variant/variant_utility.cpp"


def sha256_file(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(65536), b""):
            digest.update(chunk)
    return digest.hexdigest()


def parse_xml(path):
    return ET.parse(path).getroot()


def parse_arguments(node):
    args = []
    for param in node.findall("param"):
        entry = {
            "name": param.get("name", ""),
            "type": param.get("type", "Variant"),
        }
        if param.get("default") is not None:
            entry["default_value"] = param.get("default")
        args.append(entry)
    return args


def parse_return_type(node, default="void"):
    ret = node.find("return")
    if ret is None:
        return default
    return ret.get("type", "Variant")


def parse_methods(root, source):
    methods = []
    container = root.find("methods")
    if container is None:
        return methods
    for method in container.findall("method"):
        qualifiers = (method.get("qualifiers") or "").split()
        entry = {
            "name": method.get("name", ""),
            "return_type": parse_return_type(method, "void"),
            "is_vararg": "vararg" in qualifiers,
            "is_const": "const" in qualifiers,
            "is_static": "static" in qualifiers,
        }
        args = parse_arguments(method)
        if args:
            entry["arguments"] = args
        if source is not None:
            entry["source"] = source
        methods.append(entry)
    return methods


def parse_constructors(root):
    constructors = []
    container = root.find("constructors")
    if container is None:
        return constructors
    for index, ctor in enumerate(container.findall("constructor")):
        entry = {"index": index}
        args = parse_arguments(ctor)
        if args:
            entry["arguments"] = args
        constructors.append(entry)
    return constructors


def parse_members(root):
    members = []
    container = root.find("members")
    if container is None:
        return members
    for member in container.findall("member"):
        entry = {
            "name": member.get("name", ""),
            "type": member.get("type", "Variant"),
        }
        if member.get("default") is not None:
            entry["default_value"] = member.get("default")
        members.append(entry)
    return members


def parse_constants_and_enums(root, include_enum_constants):
    constants = []
    enum_map = {}
    container = root.find("constants")
    if container is not None:
        for constant in container.findall("constant"):
            name = constant.get("name", "")
            value = constant.get("value", "")
            enum_name = constant.get("enum")
            if enum_name is not None:
                enum_map.setdefault(enum_name, []).append({
                    "name": name,
                    "value": int(value),
                })
                if include_enum_constants:
                    constants.append({
                        "name": name,
                        "type": "int",
                        "value": value,
                    })
            else:
                constants.append({
                    "name": name,
                    "type": "Variant",
                    "value": value,
                })
    enums = []
    for enum_name in sorted(enum_map.keys()):
        enums.append({
            "name": enum_name,
            "is_bitfield": False,
            "values": enum_map[enum_name],
        })
    return constants, enums


def parse_global_constants(root):
    constants = []
    enums = []
    container = root.find("constants")
    if container is None:
        return constants, enums
    enum_map = {}
    for constant in container.findall("constant"):
        name = constant.get("name", "")
        value = constant.get("value", "")
        enum_name = constant.get("enum")
        if enum_name is not None:
            enum_map.setdefault(enum_name, []).append({
                "name": name,
                "value": int(value),
            })
        else:
            constants.append({"name": name, "value": value})
    for enum_name in sorted(enum_map.keys()):
        enums.append({
            "name": enum_name,
            "is_bitfield": False,
            "values": enum_map[enum_name],
        })
    return constants, enums


def builtin_class_entry(name, source_root):
    if name == "Nil":
        return {"name": "Nil"}
    root = parse_xml(os.path.join(source_root, "doc/classes/%s.xml" % name))
    constants, enums = parse_constants_and_enums(root, include_enum_constants=True)
    entry = {"name": name}
    members = parse_members(root)
    if members:
        entry["members"] = members
    if constants:
        entry["constants"] = constants
    if enums:
        entry["enums"] = enums
    methods = parse_methods(root, None)
    if methods:
        entry["methods"] = methods
    constructors = parse_constructors(root)
    if constructors:
        entry["constructors"] = constructors
    return entry


def resolve_godot_dir(godot_source):
    return godot_source


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", required=True, help="pinned Godot source checkout")
    parser.add_argument("--out", required=True, help="output metadata JSON path")
    parser.add_argument("--commit", default=PINNED_COMMIT)
    parser.add_argument("--version", default=PINNED_VERSION)
    args = parser.parse_args()

    source = os.path.abspath(args.source)
    if not os.path.isdir(source):
        sys.stderr.write("dump_extension_api.py: source directory not found: %s\n" % args.source)
        return 1
    try:
        actual_commit = subprocess.check_output(
            ["git", "-C", source, "rev-parse", "HEAD"],
            stderr=subprocess.DEVNULL,
            text=True,
        ).strip()
    except (OSError, subprocess.CalledProcessError):
        actual_commit = ""
    if actual_commit != args.commit:
        sys.stderr.write(
            "dump_extension_api.py: source is at '%s', expected pinned commit %s\n"
            % (actual_commit, args.commit)
        )
        return 1

    source_files = []
    for rel in sorted(DOC_FILES):
        full = os.path.join(source, rel)
        if not os.path.isfile(full):
            sys.stderr.write("dump_extension_api.py: missing source file '%s'\n" % rel)
            return 1
        source_files.append({"path": rel, "sha256": sha256_file(full)})

    builtin_classes = [builtin_class_entry(name, source) for name in BUILTIN_NAMES]

    categories = {}
    utility_source_path = os.path.join(source, UTILITY_CATEGORY_SOURCE)
    if os.path.isfile(utility_source_path):
        with open(utility_source_path, "r", encoding="utf-8") as handle:
            for line in handle:
                if "UTILITY_FUNC_TYPE_" not in line:
                    continue
                match = re.search(r"FUNCBIND[A-Z_]*\(\s*([A-Za-z_][A-Za-z0-9_]*)", line)
                if match is None:
                    continue
                name = match.group(1)
                if name.startswith("_"):
                    name = name[1:]
                if "UTILITY_FUNC_TYPE_MATH" in line:
                    categories[name] = "math"
                elif "UTILITY_FUNC_TYPE_RANDOM" in line:
                    categories[name] = "random"
                else:
                    categories[name] = "general"

    utility_functions = []
    global_scope = parse_xml(os.path.join(source, "doc/classes/@GlobalScope.xml"))
    global_methods = global_scope.find("methods")
    if global_methods is not None:
        for method in global_methods.findall("method"):
            qualifiers = (method.get("qualifiers") or "").split()
            entry = {
                "name": method.get("name", ""),
                "category": categories.get(method.get("name", ""), "general"),
                "return_type": parse_return_type(method, "void"),
                "is_vararg": "vararg" in qualifiers,
                "source": "doc/classes/@GlobalScope.xml",
            }
            params = parse_arguments(method)
            if params:
                entry["arguments"] = params
            utility_functions.append(entry)

    gdscript_doc = parse_xml(os.path.join(source, "modules/gdscript/doc_classes/@GDScript.xml"))
    gdscript_methods = gdscript_doc.find("methods")
    if gdscript_methods is not None:
        for method in gdscript_methods.findall("method"):
            qualifiers = (method.get("qualifiers") or "").split()
            entry = {
                "name": method.get("name", ""),
                "category": "gdscript",
                "return_type": parse_return_type(method, "void"),
                "is_vararg": "vararg" in qualifiers,
                "source": "modules/gdscript/doc_classes/@GDScript.xml",
            }
            params = parse_arguments(method)
            if params:
                entry["arguments"] = params
            utility_functions.append(entry)

    global_constants, global_enums = parse_global_constants(global_scope)
    gdscript_constants, gdscript_enums = parse_global_constants(gdscript_doc)
    for constant in gdscript_constants:
        constant["source"] = "modules/gdscript/doc_classes/@GDScript.xml"
    for constant in global_constants:
        constant["source"] = "doc/classes/@GlobalScope.xml"
    global_constants.extend(gdscript_constants)
    for enum_entry in gdscript_enums:
        enum_entry["source"] = "modules/gdscript/doc_classes/@GDScript.xml"
    global_enums.extend(gdscript_enums)

    utility_functions.sort(key=lambda item: (item["name"], item["source"]))

    digest_material = {
        "schema": 1,
        "godot_commit": args.commit,
        "godot_version": args.version,
        "source_files": source_files,
        "builtin_classes": builtin_classes,
        "utility_functions": utility_functions,
        "global_constants": global_constants,
        "global_enums": global_enums,
    }
    digest = hashlib.sha256(
        json.dumps(digest_material, sort_keys=True, separators=(",", ":")).encode("utf-8")
    ).hexdigest()

    output = {
        "schema": 1,
        "generator": "conformance/oracle/dump_extension_api.py",
        "generation_method": "offline-pinned-source-docs",
        "note": "Pinned Godot template_debug oracle lacks the editor-only --dump-extension-api option; this baseline is derived offline from pinned doc/classes XML at the same commit.",
        "godot_commit": args.commit,
        "godot_version": args.version,
        "license": LICENSE,
        "source_root": "godot-source",
        "source_files": source_files,
        "source_digest_sha256": digest,
        "builtin_classes": builtin_classes,
        "utility_functions": utility_functions,
        "global_constants": global_constants,
        "global_enums": global_enums,
    }

    with open(args.out, "w", encoding="utf-8") as handle:
        json.dump(output, handle, indent=2, sort_keys=False)
        handle.write("\n")
    sys.stdout.write(
        "wrote %s builtins=%d utilities=%d global_enums=%d global_constants=%d\n"
        % (args.out, len(builtin_classes), len(utility_functions), len(global_enums), len(global_constants))
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
