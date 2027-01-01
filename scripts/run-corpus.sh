#!/usr/bin/env bash
# Run the Stage 6 real-project compatibility corpus against a Bloodot binary.
#
# Strict mode validates and runs each corpus project exactly as checked in.
# Probe mode copies the project and strips only project settings that Bloodot
# reports as `project.setting_unsupported`, then re-runs validation/execution
# to expose the next compatibility blocker. Probe results are diagnostic only
# and never claim the unmodified project is supported.
#
# --gate enforces the checked-in P0/P1 contract, deterministic repeated traces,
# project-tree immutability, manifest/license metadata, and optionally compares
# the generated report with a checked-in fresh report.
#
# Usage:
#   run-corpus.sh [--bloodot <binary>] [--out <report.json>] [--project <name>]
#                 [--gate] [--corpus-dir <dir>] [--expected-report <path>]
# Environment:
#   BLOODOT_BIN  default Bloodot runtime binary (overridden by --bloodot)

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CORPUS_DIR="$REPO_ROOT/corpus"
BLOODOT="${BLOODOT_BIN:-$REPO_ROOT/bloodot}"
OUT_JSON=""
ONLY_PROJECT=""
GATE=false
EXPECTED_REPORT=""
EXPECTED_UPSTREAM_REPO="https://github.com/godotengine/godot-demo-projects"
EXPECTED_UPSTREAM_COMMIT="64e8cd6dd1495acf1dfa1461d632b9b18abeab0e"
EXPECTED_P0="autoload,control-gallery,dodge-the-creeps,input-mapping,kinematic-character-3d,multiplayer-pong,os-test,pong,serialization"
EXPECTED_P1=""
P1_UNSUPPORTED_CODE_RE='^[a-z][a-z0-9_.]*unsupported[a-z0-9_.]*$'
P1_UNSUPPORTED_DIAG_RE='^bloodot: [a-z][a-z0-9_.]*unsupported[a-z0-9_.]*:'

while [ $# -gt 0 ]; do
    case "$1" in
        --bloodot)
            BLOODOT="$2"
            shift 2
            ;;
        --bloodot=*)
            BLOODOT="${1#--bloodot=}"
            shift
            ;;
        --out)
            OUT_JSON="$2"
            shift 2
            ;;
        --out=*)
            OUT_JSON="${1#--out=}"
            shift
            ;;
        --project)
            ONLY_PROJECT="$2"
            shift 2
            ;;
        --project=*)
            ONLY_PROJECT="${1#--project=}"
            shift
            ;;
        --gate)
            GATE=true
            shift
            ;;
        --corpus-dir)
            CORPUS_DIR="$2"
            shift 2
            ;;
        --corpus-dir=*)
            CORPUS_DIR="${1#--corpus-dir=}"
            shift
            ;;
        --expected-report)
            EXPECTED_REPORT="$2"
            shift 2
            ;;
        --expected-report=*)
            EXPECTED_REPORT="${1#--expected-report=}"
            shift
            ;;
        -h|--help)
            sed -n '2,24p' "$0"
            exit 0
            ;;
        *)
            echo "run-corpus.sh: unknown argument '$1'" >&2
            exit 2
            ;;
    esac
done

CORPUS_DIR="$(cd "$CORPUS_DIR" 2>/dev/null && pwd || true)"
if [ -z "$CORPUS_DIR" ]; then
    echo "run-corpus.sh: corpus directory not found" >&2
    exit 2
fi
MANIFEST="$CORPUS_DIR/manifest.json"
if [ ! -f "$MANIFEST" ]; then
    echo "run-corpus.sh: missing corpus manifest $MANIFEST" >&2
    exit 2
fi
if [ ! -x "$BLOODOT" ]; then
    echo "run-corpus.sh: Bloodot binary not executable: $BLOODOT" >&2
    echo "Build with: blood build bloodot.runtime.main -o /tmp/bloodot-stage6" >&2
    exit 2
fi
if ! command -v jq >/dev/null 2>&1; then
    echo "run-corpus.sh: jq is required" >&2
    exit 2
fi

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/bloodot-corpus.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT

hash_cmd() {
    if command -v shasum >/dev/null 2>&1; then
        shasum -a 256
    else
        sha256sum
    fi
}

file_hash() {
    local file="$1"
    if [ -f "$file" ]; then
        hash_cmd < "$file" | awk '{print $1}'
    else
        printf ''
    fi
}

tree_hash() {
    local dir="$1"
    (
        cd "$dir" || exit 1
        find . -type f ! -path './.godot/*' -print \
            | LC_ALL=C sort \
            | while IFS= read -r file; do
                hash_cmd "$file"
            done \
            | hash_cmd \
            | awk '{print $1}'
    )
}

first_error_line() {
    local file="$1"
    local line=""
    if [ -s "$file" ]; then
        line="$(grep -m 1 '^bloodot:' "$file" 2>/dev/null || true)"
        if [ -z "$line" ]; then
            line="$(head -n 1 "$file" | tr -d '\r')"
        fi
    fi
    printf '%s' "$line"
}

trace_line_count() {
    local file="$1"
    if [ -f "$file" ]; then
        wc -l < "$file" | tr -d ' '
    else
        printf '0'
    fi
}

strip_project_setting() {
    local project_file="$1"
    local key="$2"
    local tmp_file="${project_file}.new"
    awk -v target="$key" '
        /^\[.*\]$/ {
            section = substr($0, 2, length($0) - 2)
            print
            next
        }
        {
            line = $0
            if (line ~ /^[[:space:]]*[;#]/ || section == "") {
                print
                next
            }
            name = line
            sub(/=.*/, "", name)
            if (section "/" name == target) {
                next
            }
            print
        }
    ' "$project_file" > "$tmp_file" && mv "$tmp_file" "$project_file"
}

run_validate() {
    local project_dir="$1"
    local out_file="$2"
    local err_file="$3"
    "$BLOODOT" project validate --path "$project_dir" >"$out_file" 2>"$err_file"
}

run_project() {
    local project_dir="$1"
    local tag="$2"
    local cache_dir="$3"
    local out_file="$TMP_DIR/${tag}.stdout"
    local err_file="$TMP_DIR/${tag}.stderr"
    local trace_file="$TMP_DIR/${tag}.trace.jsonl"
    rm -rf "$cache_dir"
    rm -f "$trace_file"
    "$BLOODOT" run --headless \
        --path "$project_dir" \
        --quit-after 5 \
        --fixed-fps 60 \
        --seed 0 \
        --cache-dir "$cache_dir" \
        --trace "$trace_file" >"$out_file" 2>"$err_file"
}

manifest_fail() {
    echo "run-corpus.sh: FAIL: corpus manifest: $*" >&2
    exit 1
}

check_metadata() {
    if ! jq -e . "$MANIFEST" >/dev/null 2>&1; then
        manifest_fail "manifest.json is not valid JSON"
    fi
    [ "$(jq -r '.schema // empty' "$MANIFEST")" = "1" ] || manifest_fail "unsupported schema"
    [ "$(jq -r '.upstream.repository // empty' "$MANIFEST")" = "$EXPECTED_UPSTREAM_REPO" ] \
        || manifest_fail "stale or unlabeled upstream repository"
    [ "$(jq -r '.upstream.commit // empty' "$MANIFEST")" = "$EXPECTED_UPSTREAM_COMMIT" ] \
        || manifest_fail "stale or unlabeled upstream commit"
    [ "$(jq -r '.upstream.license // empty' "$MANIFEST")" = "MIT" ] \
        || manifest_fail "missing MIT upstream license label"
    LICENSE_FILE="$(jq -r '.upstream.license_file // empty' "$MANIFEST")"
    LICENSE_REL="${LICENSE_FILE#corpus/}"
    [ -n "$LICENSE_FILE" ] && [ -f "$CORPUS_DIR/$LICENSE_REL" ] \
        || manifest_fail "license file is missing"
    grep -q 'Permission is hereby granted' "$CORPUS_DIR/$LICENSE_REL" \
        || manifest_fail "license file lacks MIT license text"
    NOTICE_FILE="$(jq -r '.upstream.notice // empty' "$MANIFEST")"
    [ -n "$NOTICE_FILE" ] && [ -f "$REPO_ROOT/$NOTICE_FILE" ] \
        || manifest_fail "third-party notice is missing"
    grep -q 'godot-demo-projects' "$REPO_ROOT/$NOTICE_FILE" \
        || manifest_fail "third-party notice lacks godot-demo-projects provenance"
    grep -q "$EXPECTED_UPSTREAM_COMMIT" "$REPO_ROOT/$NOTICE_FILE" \
        || manifest_fail "third-party notice lacks pinned corpus commit"
    for exclusion in screenshots/ .git/ .godot/; do
        jq -e --arg e "$exclusion" '.upstream.exclusions | index($e) != null' "$MANIFEST" >/dev/null \
            || manifest_fail "missing exclusion '$exclusion'"
    done
    [ -f "$CORPUS_DIR/README.md" ] || manifest_fail "corpus README.md is missing"
    grep -q "$EXPECTED_UPSTREAM_COMMIT" "$CORPUS_DIR/README.md" \
        || manifest_fail "corpus README lacks pinned upstream commit"
    grep -q 'MIT' "$CORPUS_DIR/README.md" || manifest_fail "corpus README lacks license label"
    [ "$(jq -r '.gate.p0.validate_exit' "$MANIFEST")" = "0" ] || manifest_fail "unexpected P0 validate contract"
    [ "$(jq -r '.gate.p0.run_exit' "$MANIFEST")" = "0" ] || manifest_fail "unexpected P0 run contract"
    [ "$(jq -r '.gate.p0.deterministic' "$MANIFEST")" = "true" ] || manifest_fail "unexpected P0 determinism contract"
    [ "$(jq -r '.gate.p0.immutable' "$MANIFEST")" = "true" ] || manifest_fail "unexpected P0 immutability contract"
    [ "$(jq -r '.gate.p1.validate_exit' "$MANIFEST")" = "3" ] || manifest_fail "unexpected P1 validate contract"
    [ "$(jq -r '.gate.p1.run_exit' "$MANIFEST")" = "3" ] || manifest_fail "unexpected P1 run contract"
    P1_EXPECTED_NAMES="$(jq -r '.gate.p1.expectations | keys[]' "$MANIFEST" 2>/dev/null | LC_ALL=C sort | paste -sd, -)"
    [ "$P1_EXPECTED_NAMES" = "$EXPECTED_P1" ] || manifest_fail "P1 classification expectations do not match the release gate"
    for EXPECTED_PROJECT in $(printf '%s' "$EXPECTED_P1" | tr ',' ' '); do
        P1_VALIDATE_CODE="$(jq -r --arg name "$EXPECTED_PROJECT" '.gate.p1.expectations[$name].validate_code // empty' "$MANIFEST")"
        P1_RUN_CODE="$(jq -r --arg name "$EXPECTED_PROJECT" '.gate.p1.expectations[$name].run_code // empty' "$MANIFEST")"
        printf '%s\n' "$P1_VALIDATE_CODE" | grep -Eq "$P1_UNSUPPORTED_CODE_RE" \
            || manifest_fail "$EXPECTED_PROJECT validate classification is not a stable unsupported diagnostic"
        printf '%s\n' "$P1_RUN_CODE" | grep -Eq "$P1_UNSUPPORTED_CODE_RE" \
            || manifest_fail "$EXPECTED_PROJECT run classification is not a stable unsupported diagnostic"
    done
    [ "$(jq -r '.gate.runner' "$MANIFEST")" = "scripts/run-corpus.sh" ] || manifest_fail "unexpected runner path"
    [ "$(jq -r '.gate.report' "$MANIFEST")" = "corpus/report.json" ] || manifest_fail "unexpected report path"
    if grep -Eq '"/[^/]|"/$|/Users/|/home/|/tmp/|/private/|[0-9]{4}-[0-9]{2}-[0-9]{2}T' "$MANIFEST"; then
        manifest_fail "manifest contains an absolute path or timestamp"
    fi
    PROJECT_COUNT="$(jq -r '.projects | length' "$MANIFEST")"
    INDEX=0
    while [ "$INDEX" -lt "$PROJECT_COUNT" ]; do
        NAME="$(jq -r ".projects[$INDEX].name // empty" "$MANIFEST")"
        SOURCE="$(jq -r ".projects[$INDEX].source // empty" "$MANIFEST")"
        README="$(jq -r ".projects[$INDEX].readme // empty" "$MANIFEST")"
        PRIORITY="$(jq -r ".projects[$INDEX].priority // empty" "$MANIFEST")"
        FOCUS_COUNT="$(jq -r ".projects[$INDEX].focus | length" "$MANIFEST")"
        [ -n "$NAME" ] || manifest_fail "project $INDEX is unlabeled (missing name)"
        [ -n "$SOURCE" ] || manifest_fail "$NAME is unlabeled (missing upstream source)"
        [ "$PRIORITY" = "p0" ] || [ "$PRIORITY" = "p1" ] || manifest_fail "$NAME is unlabeled (missing priority)"
        [ "$FOCUS_COUNT" -gt 0 ] || manifest_fail "$NAME is unlabeled (missing focus)"
        [ -n "$README" ] || manifest_fail "$NAME is unlabeled (missing README record)"
        README_REL="${README#corpus/}"
        [ -f "$CORPUS_DIR/$README_REL" ] || manifest_fail "$NAME README is missing"
        [ -f "$CORPUS_DIR/$NAME/project.godot" ] || manifest_fail "$NAME project.godot is missing"
        case "$SOURCE" in
            /*) manifest_fail "$NAME upstream source is an absolute path" ;;
        esac
        case "$README" in
            /*) manifest_fail "$NAME README path is an absolute path" ;;
        esac
        INDEX=$((INDEX + 1))
    done
    ACTUAL_P0="$(jq -r '.projects[] | select(.priority == "p0") | .name' "$MANIFEST" | LC_ALL=C sort | paste -sd, -)"
    ACTUAL_P1="$(jq -r '.projects[] | select(.priority == "p1") | .name' "$MANIFEST" | LC_ALL=C sort | paste -sd, -)"
    [ "$ACTUAL_P0" = "$EXPECTED_P0" ] || manifest_fail "P0 project labels do not match the release gate"
    [ "$ACTUAL_P1" = "$EXPECTED_P1" ] || manifest_fail "P1 project labels do not match the release gate"
}

if [ "$GATE" = true ]; then
    check_metadata
fi

RESULTS_FILE="$TMP_DIR/results.jsonl"
: > "$RESULTS_FILE"

PROJECT_COUNT="$(jq -r '.projects | length' "$MANIFEST")"
INDEX=0
SELECTED=0
while [ "$INDEX" -lt "$PROJECT_COUNT" ]; do
    NAME="$(jq -r ".projects[$INDEX].name" "$MANIFEST")"
    SOURCE="$(jq -r ".projects[$INDEX].source" "$MANIFEST")"
    README="$(jq -r ".projects[$INDEX].readme // \"\"" "$MANIFEST")"
    PRIORITY="$(jq -r ".projects[$INDEX].priority" "$MANIFEST")"
    INDEX=$((INDEX + 1))

    if [ -n "$ONLY_PROJECT" ] && [ "$ONLY_PROJECT" != "$NAME" ]; then
        continue
    fi
    SELECTED=$((SELECTED + 1))

    PROJECT_DIR="$CORPUS_DIR/$NAME"
    if [ ! -f "$PROJECT_DIR/project.godot" ]; then
        echo "run-corpus.sh: missing corpus project '$NAME' at $PROJECT_DIR" >&2
        exit 2
    fi

    MAIN_SCENE="$(sed -n 's/^run\/main_scene="\(.*\)"$/\1/p' "$PROJECT_DIR/project.godot" | head -n 1)"
    HASH_BEFORE="$(tree_hash "$PROJECT_DIR")"

    echo "[$NAME] strict validate/run" >&2
    run_validate "$PROJECT_DIR" "$TMP_DIR/strict-validate.out" "$TMP_DIR/strict-validate.err"
    VALIDATE_EXIT=$?
    VALIDATE_ERR="$(first_error_line "$TMP_DIR/strict-validate.err")"

    run_project "$PROJECT_DIR" "strict-run-1" "$TMP_DIR/strict-run-1.cache"
    RUN_EXIT=$?
    RUN_ERR="$(first_error_line "$TMP_DIR/strict-run-1.stderr")"
    RUN_TRACE_LINES="$(trace_line_count "$TMP_DIR/strict-run-1.trace.jsonl")"
    RUN_TRACE_SHA="$(file_hash "$TMP_DIR/strict-run-1.trace.jsonl")"

    run_project "$PROJECT_DIR" "strict-run-2" "$TMP_DIR/strict-run-2.cache"
    RUN2_EXIT=$?
    RUN2_TRACE_LINES="$(trace_line_count "$TMP_DIR/strict-run-2.trace.jsonl")"
    DETERMINISTIC=false
    if [ "$RUN_EXIT" -eq "$RUN2_EXIT" ] && [ "$RUN_TRACE_LINES" = "$RUN2_TRACE_LINES" ] \
        && cmp -s "$TMP_DIR/strict-run-1.trace.jsonl" "$TMP_DIR/strict-run-2.trace.jsonl"; then
        DETERMINISTIC=true
    fi
    TRACE_CONTRACT=false
    if [ -s "$TMP_DIR/strict-run-1.trace.jsonl" ] \
        && grep -q '"event":"run_started","mode":"headless"' "$TMP_DIR/strict-run-1.trace.jsonl" \
        && grep -q '"event":"run_finished","frames":5' "$TMP_DIR/strict-run-1.trace.jsonl"; then
        TRACE_CONTRACT=true
    fi

    echo "[$NAME] settings probe" >&2
    PROBE_DIR="$TMP_DIR/probe-$NAME"
    cp -R "$PROJECT_DIR" "$PROBE_DIR"
    REMOVED_FILE="$TMP_DIR/removed-$NAME.txt"
    : > "$REMOVED_FILE"
    PROBE_STEP=0
    while [ "$PROBE_STEP" -lt 64 ]; do
        run_validate "$PROBE_DIR" "$TMP_DIR/probe-validate.out" "$TMP_DIR/probe-validate.err"
        PROBE_VALIDATE_EXIT=$?
        if [ "$PROBE_VALIDATE_EXIT" -eq 0 ]; then
            break
        fi
        SETTING="$(sed -n \
            "s/.*project\.setting_unsupported: project setting '\([^']*\)'.*/\1/p; s/.*project\.setting_unsupported: \([^ ]*\) is not supported.*/\1/p" \
            "$TMP_DIR/probe-validate.err" | head -n 1)"
        if [ -z "$SETTING" ]; then
            break
        fi
        printf '%s\n' "$SETTING" >> "$REMOVED_FILE"
        strip_project_setting "$PROBE_DIR/project.godot" "$SETTING"
        PROBE_STEP=$((PROBE_STEP + 1))
    done
    if [ "$PROBE_VALIDATE_EXIT" -ne 0 ]; then
        PROBE_VALIDATE_ERR="$(first_error_line "$TMP_DIR/probe-validate.err")"
    else
        PROBE_VALIDATE_ERR=""
    fi

    run_project "$PROBE_DIR" "probe-run" "$TMP_DIR/probe-run.cache"
    PROBE_RUN_EXIT=$?
    PROBE_RUN_ERR="$(first_error_line "$TMP_DIR/probe-run.stderr")"
    PROBE_RUN_TRACE_LINES="$(trace_line_count "$TMP_DIR/probe-run.trace.jsonl")"

    HASH_AFTER="$(tree_hash "$PROJECT_DIR")"
    IMMUTABLE=false
    if [ "$HASH_BEFORE" = "$HASH_AFTER" ]; then
        IMMUTABLE=true
    fi

    REMOVED_JSON="$(jq -R -s 'split("\n") | map(select(length > 0))' "$REMOVED_FILE")"
    jq -c -n \
        --arg name "$NAME" \
        --arg source "$SOURCE" \
        --arg readme "$README" \
        --arg priority "$PRIORITY" \
        --arg main_scene "$MAIN_SCENE" \
        --argjson immutable "$IMMUTABLE" \
        --argjson deterministic "$DETERMINISTIC" \
        --argjson trace_contract "$TRACE_CONTRACT" \
        --argjson validate_exit "$VALIDATE_EXIT" \
        --arg validate_error "$VALIDATE_ERR" \
        --argjson run_exit "$RUN_EXIT" \
        --arg run_error "$RUN_ERR" \
        --argjson run_trace_lines "$RUN_TRACE_LINES" \
        --arg run_trace_sha256 "$RUN_TRACE_SHA" \
        --argjson removed_settings "$REMOVED_JSON" \
        --argjson probe_validate_exit "$PROBE_VALIDATE_EXIT" \
        --arg probe_validate_error "$PROBE_VALIDATE_ERR" \
        --argjson probe_run_exit "$PROBE_RUN_EXIT" \
        --arg probe_run_error "$PROBE_RUN_ERR" \
        --argjson probe_run_trace_lines "$PROBE_RUN_TRACE_LINES" \
        '{
            name: $name,
            source: $source,
            readme: $readme,
            priority: $priority,
            main_scene: $main_scene,
            immutable: $immutable,
            deterministic: $deterministic,
            trace_contract: $trace_contract,
            strict: {
                validate: { exit: $validate_exit, error: $validate_error },
                run: {
                    exit: $run_exit,
                    error: $run_error,
                    trace_lines: $run_trace_lines,
                    trace_sha256: $run_trace_sha256
                }
            },
            probe: {
                removed_settings: $removed_settings,
                validate: { exit: $probe_validate_exit, error: $probe_validate_error },
                run: {
                    exit: $probe_run_exit,
                    error: $probe_run_error,
                    trace_lines: $probe_run_trace_lines
                }
            }
        }' >> "$RESULTS_FILE"
done

if [ -n "$ONLY_PROJECT" ] && [ "$SELECTED" -eq 0 ]; then
    echo "run-corpus.sh: no corpus project named '$ONLY_PROJECT'" >&2
    exit 2
fi

REPORT_JSON="$(jq -s \
    --arg upstream_repo "$(jq -r '.upstream.repository' "$MANIFEST")" \
    --arg upstream_commit "$(jq -r '.upstream.commit' "$MANIFEST")" \
    --arg upstream_license "$(jq -r '.upstream.license' "$MANIFEST")" \
    '{
        schema: 1,
        upstream: {
            repository: $upstream_repo,
            commit: $upstream_commit,
            license: $upstream_license
        },
        bloodot_binary: "bloodot",
        projects: .
    }' "$RESULTS_FILE")"

if [ -n "$OUT_JSON" ]; then
    printf '%s\n' "$REPORT_JSON" > "$OUT_JSON"
fi

if [ "$GATE" = true ]; then
    if printf '%s\n' "$REPORT_JSON" | grep -Eq '"/[^/]|"/$|/Users/|/home/|/tmp/|/private/|[0-9]{4}-[0-9]{2}-[0-9]{2}T'; then
        echo "run-corpus.sh: FAIL: generated corpus report contains an absolute host path or timestamp" >&2
        exit 1
    fi
    GATE_FAILED=0
    while IFS= read -r result; do
        NAME="$(printf '%s\n' "$result" | jq -r '.name')"
        PRIORITY="$(printf '%s\n' "$result" | jq -r '.priority')"
        IMMUTABLE="$(printf '%s\n' "$result" | jq -r '.immutable')"
        DETERMINISTIC="$(printf '%s\n' "$result" | jq -r '.deterministic')"
        TRACE_CONTRACT="$(printf '%s\n' "$result" | jq -r '.trace_contract')"
        V_EXIT="$(printf '%s\n' "$result" | jq -r '.strict.validate.exit')"
        V_ERR="$(printf '%s\n' "$result" | jq -r '.strict.validate.error')"
        R_EXIT="$(printf '%s\n' "$result" | jq -r '.strict.run.exit')"
        R_ERR="$(printf '%s\n' "$result" | jq -r '.strict.run.error')"
        R_LINES="$(printf '%s\n' "$result" | jq -r '.strict.run.trace_lines')"
        if [ "$IMMUTABLE" != "true" ]; then
            echo "run-corpus.sh: FAIL: $NAME: project tree mutated during run" >&2
            GATE_FAILED=1
        fi
        if [ "$PRIORITY" = "p0" ]; then
            if [ "$V_EXIT" -ne 0 ]; then
                DIAG="$V_ERR"
                [ -n "$DIAG" ] || DIAG="exit $V_EXIT"
                echo "run-corpus.sh: FAIL: $NAME: validate: $DIAG" >&2
                GATE_FAILED=1
            fi
            if [ "$R_EXIT" -ne 0 ]; then
                DIAG="$R_ERR"
                [ -n "$DIAG" ] || DIAG="exit $R_EXIT"
                echo "run-corpus.sh: FAIL: $NAME: run: $DIAG" >&2
                GATE_FAILED=1
            fi
            if [ "$DETERMINISTIC" != "true" ]; then
                echo "run-corpus.sh: FAIL: $NAME: repeated strict run trace is not deterministic" >&2
                GATE_FAILED=1
            fi
            if [ "$TRACE_CONTRACT" != "true" ]; then
                echo "run-corpus.sh: FAIL: $NAME: strict trace missing headless run_started or run_finished frames 5" >&2
                GATE_FAILED=1
            fi
        elif [ "$PRIORITY" = "p1" ]; then
            P1_VALIDATE_EXPECTED="$(jq -r --arg name "$NAME" '.gate.p1.expectations[$name].validate_code // empty' "$MANIFEST")"
            P1_RUN_EXPECTED="$(jq -r --arg name "$NAME" '.gate.p1.expectations[$name].run_code // empty' "$MANIFEST")"
            if [ "$V_EXIT" -ne 3 ] || [ -z "$V_ERR" ]; then
                DIAG="$V_ERR"
                [ -n "$DIAG" ] || DIAG="exit $V_EXIT"
                echo "run-corpus.sh: FAIL: $NAME: validate: expected clean unsupported exit 3, got $DIAG" >&2
                GATE_FAILED=1
            fi
            if [ "$R_EXIT" -ne 3 ] || [ -z "$R_ERR" ]; then
                DIAG="$R_ERR"
                [ -n "$DIAG" ] || DIAG="exit $R_EXIT"
                echo "run-corpus.sh: FAIL: $NAME: run: expected clean unsupported exit 3, got $DIAG" >&2
                GATE_FAILED=1
            fi
            P1_DIAGS="$(printf '%s\n%s\n' "$V_ERR" "$R_ERR")"
            if printf '%s\n' "$P1_DIAGS" | grep -Eq 'script\.(analyze|parse)_error|project\.setting_unsupported'; then
                echo "run-corpus.sh: FAIL: $NAME: P1 failure is a parser/analyzer or setting crash: validate '$V_ERR' run '$R_ERR'" >&2
                GATE_FAILED=1
            fi
            if ! printf '%s\n' "$V_ERR" | grep -Eq "$P1_UNSUPPORTED_DIAG_RE" \
                || ! printf '%s\n' "$R_ERR" | grep -Eq "$P1_UNSUPPORTED_DIAG_RE"; then
                echo "run-corpus.sh: FAIL: $NAME: P1 failure is not a stable unsupported diagnostic: validate '$V_ERR' run '$R_ERR'" >&2
                GATE_FAILED=1
            fi
            case "$V_ERR" in
                "bloodot: $P1_VALIDATE_EXPECTED:"*) ;;
                *)
                    echo "run-corpus.sh: FAIL: $NAME: validate: expected documented P1 diagnostic 'bloodot: $P1_VALIDATE_EXPECTED:', got '${V_ERR:-exit $V_EXIT}'" >&2
                    GATE_FAILED=1
                    ;;
            esac
            case "$R_ERR" in
                "bloodot: $P1_RUN_EXPECTED:"*) ;;
                *)
                    echo "run-corpus.sh: FAIL: $NAME: run: expected documented P1 diagnostic 'bloodot: $P1_RUN_EXPECTED:', got '${R_ERR:-exit $R_EXIT}'" >&2
                    GATE_FAILED=1
                    ;;
            esac
            if [ "$R_LINES" -ne 0 ]; then
                echo "run-corpus.sh: FAIL: $NAME: run: P1 project left a success trace ($R_LINES lines)" >&2
                GATE_FAILED=1
            fi
        else
            echo "run-corpus.sh: FAIL: $NAME: unlabeled priority '$PRIORITY'" >&2
            GATE_FAILED=1
        fi
    done < "$RESULTS_FILE"
    if [ "$GATE_FAILED" -ne 0 ]; then
        exit 1
    fi
    if [ -n "$EXPECTED_REPORT" ]; then
        if [ -z "$OUT_JSON" ]; then
            OUT_JSON="$TMP_DIR/report.json"
            printf '%s\n' "$REPORT_JSON" > "$OUT_JSON"
        fi
        if ! cmp -s "$EXPECTED_REPORT" "$OUT_JSON"; then
            echo "run-corpus.sh: FAIL: corpus report freshness: $EXPECTED_REPORT differs from the fresh report" >&2
            exit 1
        fi
    fi
fi

if [ -n "$OUT_JSON" ]; then
    echo "wrote $OUT_JSON" >&2
else
    printf '%s\n' "$REPORT_JSON"
fi
