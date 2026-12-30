#!/usr/bin/env bash
# Run the Stage 6 real-project compatibility corpus against a Bloodot binary.
#
# Strict mode validates and runs each corpus project exactly as checked in.
# Probe mode copies the project and strips only project settings that Bloodot
# reports as `project.setting_unsupported`, then re-runs validation/execution
# to expose the next compatibility blocker. Probe results are diagnostic only
# and never claim the unmodified project is supported.
#
# Usage:
#   run-corpus.sh [--bloodot <binary>] [--out <report.json>] [--project <name>]
# Environment:
#   BLOODOT_BIN  default Bloodot runtime binary (overridden by --bloodot)

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
CORPUS_DIR="$SCRIPT_DIR/corpus"
MANIFEST="$CORPUS_DIR/manifest.json"
BLOODOT="${BLOODOT_BIN:-$REPO_ROOT/bloodot}"
OUT_JSON=""
ONLY_PROJECT=""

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
        -h|--help)
            sed -n '2,20p' "$0"
            exit 0
            ;;
        *)
            echo "run-corpus.sh: unknown argument '$1'" >&2
            exit 2
            ;;
    esac
done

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
    if [ -s "$file" ]; then
        head -n 1 "$file" | tr -d '\r'
    else
        printf ''
    fi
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
    local out_file="$TMP_DIR/${tag}.stdout"
    local err_file="$TMP_DIR/${tag}.stderr"
    local cache_dir="$TMP_DIR/${tag}.cache"
    local trace_file="$TMP_DIR/${tag}.trace.jsonl"
    rm -f "$trace_file"
    "$BLOODOT" run --headless \
        --path "$project_dir" \
        --quit-after 5 \
        --fixed-fps 60 \
        --seed 0 \
        --cache-dir "$cache_dir" \
        --trace "$trace_file" >"$out_file" 2>"$err_file"
}

RESULTS_FILE="$TMP_DIR/results.jsonl"
: > "$RESULTS_FILE"

PROJECT_COUNT="$(jq -r '.projects | length' "$MANIFEST")"
INDEX=0
while [ "$INDEX" -lt "$PROJECT_COUNT" ]; do
    NAME="$(jq -r ".projects[$INDEX].name" "$MANIFEST")"
    SOURCE="$(jq -r ".projects[$INDEX].source" "$MANIFEST")"
    PRIORITY="$(jq -r ".projects[$INDEX].priority" "$MANIFEST")"
    INDEX=$((INDEX + 1))

    if [ -n "$ONLY_PROJECT" ] && [ "$ONLY_PROJECT" != "$NAME" ]; then
        continue
    fi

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

    run_project "$PROJECT_DIR" "strict-run"
    RUN_EXIT=$?
    RUN_ERR="$(first_error_line "$TMP_DIR/strict-run.stderr")"
    RUN_TRACE_LINES="$(trace_line_count "$TMP_DIR/strict-run.trace.jsonl")"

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

    run_project "$PROBE_DIR" "probe-run"
    PROBE_RUN_EXIT=$?
    PROBE_RUN_ERR="$(first_error_line "$TMP_DIR/probe-run.stderr")"
    PROBE_RUN_TRACE_LINES="$(trace_line_count "$TMP_DIR/probe-run.trace.jsonl")"

    HASH_AFTER="$(tree_hash "$PROJECT_DIR")"
    IMMUTABLE=false
    if [ "$HASH_BEFORE" = "$HASH_AFTER" ]; then
        IMMUTABLE=true
    fi

    REMOVED_JSON="$(jq -R -s 'split("\n") | map(select(length > 0))' "$REMOVED_FILE")"
    jq -n \
        --arg name "$NAME" \
        --arg source "$SOURCE" \
        --arg priority "$PRIORITY" \
        --arg main_scene "$MAIN_SCENE" \
        --argjson immutable "$IMMUTABLE" \
        --argjson validate_exit "$VALIDATE_EXIT" \
        --arg validate_error "$VALIDATE_ERR" \
        --argjson run_exit "$RUN_EXIT" \
        --arg run_error "$RUN_ERR" \
        --argjson run_trace_lines "$RUN_TRACE_LINES" \
        --argjson removed_settings "$REMOVED_JSON" \
        --argjson probe_validate_exit "$PROBE_VALIDATE_EXIT" \
        --arg probe_validate_error "$PROBE_VALIDATE_ERR" \
        --argjson probe_run_exit "$PROBE_RUN_EXIT" \
        --arg probe_run_error "$PROBE_RUN_ERR" \
        --argjson probe_run_trace_lines "$PROBE_RUN_TRACE_LINES" \
        '{
            name: $name,
            source: $source,
            priority: $priority,
            main_scene: $main_scene,
            immutable: $immutable,
            strict: {
                validate: { exit: $validate_exit, error: $validate_error },
                run: { exit: $run_exit, error: $run_error, trace_lines: $run_trace_lines }
            },
            probe: {
                removed_settings: $removed_settings,
                validate: { exit: $probe_validate_exit, error: $probe_validate_error },
                run: { exit: $probe_run_exit, error: $probe_run_error, trace_lines: $probe_run_trace_lines }
            }
        }' >> "$RESULTS_FILE"
done

REPORT_JSON="$(jq -s \
    --arg upstream_repo "$(jq -r '.upstream.repository' "$MANIFEST")" \
    --arg upstream_commit "$(jq -r '.upstream.commit' "$MANIFEST")" \
    --arg upstream_license "$(jq -r '.upstream.license' "$MANIFEST")" \
    --arg bloodot_bin "$(basename "$BLOODOT")" \
    '{
        schema: 1,
        upstream: {
            repository: $upstream_repo,
            commit: $upstream_commit,
            license: $upstream_license
        },
        bloodot_binary: $bloodot_bin,
        projects: .
    }' "$RESULTS_FILE")"

if [ -n "$OUT_JSON" ]; then
    printf '%s\n' "$REPORT_JSON" > "$OUT_JSON"
    echo "wrote $OUT_JSON" >&2
else
    printf '%s\n' "$REPORT_JSON"
fi
