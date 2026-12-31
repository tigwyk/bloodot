#!/usr/bin/env bash
# Heuristic scan of corpus references to unsupported ClassDB classes/members.
#
# - Unsupported class references come from executable GDScript tokens (comments
#   and string literals stripped), tscn/tres node/sub_resource type attributes,
#   and project.godot non-comment tokens.
# - Unsupported member references are identifier tokens in GDScript that match
#   an unsupported direct member name from `bloodot capabilities` and are not
#   supported on any class and not a leading-underscore callback; this is a
#   ranking heuristic, not type-resolved call-site analysis.
#
# Each ranked entry records the project count, total occurrences, and per-project
# evidence, sorted by projects descending, occurrences descending, then name.
#
# Usage: surface-gaps.sh [--bloodot <binary>] [--out <report.json>]
#                        [--expected-report <inventory.json>]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CORPUS_DIR="$REPO_ROOT/corpus"
MANIFEST="$CORPUS_DIR/manifest.json"
BLOODOT="${BLOODOT_BIN:-$REPO_ROOT/bloodot}"
OUT_JSON=""
EXPECTED_REPORT=""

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
        --expected-report)
            EXPECTED_REPORT="$2"
            shift 2
            ;;
        --expected-report=*)
            EXPECTED_REPORT="${1#--expected-report=}"
            shift
            ;;
        -h|--help)
            sed -n '2,22p' "$0"
            exit 0
            ;;
        *)
            echo "surface-gaps.sh: unknown argument '$1'" >&2
            exit 2
            ;;
    esac
done

if [ ! -x "$BLOODOT" ]; then
    echo "surface-gaps.sh: Bloodot binary not executable: $BLOODOT" >&2
    exit 2
fi

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/bloodot-surface-gaps.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT

"$BLOODOT" capabilities > "$TMP_DIR/capabilities.json"
jq -r '.unsupported_classes[]' "$TMP_DIR/capabilities.json" | LC_ALL=C sort -u > "$TMP_DIR/unsupported_classes.txt"
jq -r '(.supported_classes[] | (.methods[]?, .properties[]?, .signals[]?) | .name),
    (.supported_utilities[]? | if type == "object" then .name else . end)' \
    "$TMP_DIR/capabilities.json" | LC_ALL=C sort -u > "$TMP_DIR/supported_members.txt"
jq -r '.unsupported_members | to_entries[] | .value as $v
    | ((($v.methods // [])[]?, ($v.properties // [])[]?, ($v.signals // [])[]?))' \
    "$TMP_DIR/capabilities.json" \
    | grep -v '^_' \
    | LC_ALL=C sort -u \
    | grep -F -x -v -f "$TMP_DIR/supported_members.txt" > "$TMP_DIR/unsupported_member_names.txt" || true

CLASS_OCC="$TMP_DIR/class_occ.tsv"
MEMBER_OCC="$TMP_DIR/member_occ.tsv"
: > "$CLASS_OCC"
: > "$MEMBER_OCC"

PROJECT_COUNT="$(jq -r '.projects | length' "$MANIFEST")"
INDEX=0
while [ "$INDEX" -lt "$PROJECT_COUNT" ]; do
    NAME="$(jq -r ".projects[$INDEX].name" "$MANIFEST")"
    INDEX=$((INDEX + 1))
    PROJECT_DIR="$CORPUS_DIR/$NAME"

    : > "$TMP_DIR/gd_code.txt"
    find "$PROJECT_DIR" -type f -name '*.gd' -print | LC_ALL=C sort > "$TMP_DIR/gd_files.txt"
    while IFS= read -r file; do
        awk '
            {
                line = $0
                gsub(/"[^"]*"/, " ", line)
                gsub(/\x27[^\x27]*\x27/, " ", line)
                sub(/#.*$/, "", line)
                print line
            }
        ' "$file" >> "$TMP_DIR/gd_code.txt"
    done < "$TMP_DIR/gd_files.txt"

    : > "$TMP_DIR/class_tokens.txt"
    grep -hoE '[A-Z][A-Za-z0-9_]*' "$TMP_DIR/gd_code.txt" >> "$TMP_DIR/class_tokens.txt" || true
    find "$PROJECT_DIR" -type f \( -name '*.tscn' -o -name '*.tres' \) -print | LC_ALL=C sort \
        | while IFS= read -r file; do
            grep -hE '^\[(node|sub_resource) ' "$file" \
                | sed -n 's/.*type="\([A-Za-z0-9_]*\)".*/\1/p' >> "$TMP_DIR/class_tokens.txt" || true
        done
    if [ -f "$PROJECT_DIR/project.godot" ]; then
        awk '
            /^[[:space:]]*[;#]/ { next }
            {
                line = $0
                gsub(/"[^"]*"/, " ", line)
                print line
            }
        ' "$PROJECT_DIR/project.godot" \
            | grep -hoE '[A-Z][A-Za-z0-9_]*' >> "$TMP_DIR/class_tokens.txt" || true
    fi
    LC_ALL=C sort "$TMP_DIR/class_tokens.txt" | uniq -c \
        | awk -v project="$NAME" '{
            name = $2
            if (name == "") next
            print project "\t" name "\t" $1
        }' > "$TMP_DIR/project_class_counts.tsv"
    awk -F'\t' 'NR == FNR { unsupported[$1] = 1; next } unsupported[$2] {
        print $1 "\t" $2 "\t" $3
    }' "$TMP_DIR/unsupported_classes.txt" "$TMP_DIR/project_class_counts.tsv" >> "$CLASS_OCC"

    grep -hoE '\.[A-Za-z_][A-Za-z0-9_]*|[A-Za-z_][A-Za-z0-9_]*[[:space:]]*\(' "$TMP_DIR/gd_code.txt" \
        | sed -E 's/^\.//; s/[[:space:]]*\($//' \
        | LC_ALL=C sort | uniq -c \
        | awk '{
            name = $2
            if (name == "") next
            print name "\t" $1
        }' > "$TMP_DIR/project_member_counts.tsv"
    awk -F'\t' -v project="$NAME" 'NR == FNR { missing[$1] = 1; next } missing[$1] {
        print project "\t" $1 "\t" $2
    }' "$TMP_DIR/unsupported_member_names.txt" "$TMP_DIR/project_member_counts.tsv" >> "$MEMBER_OCC"
done

aggregate() {
    local input="$1"
    jq -R -s '
        split("\n")
        | map(select(length > 0) | split("\t") | {
            project: .[0],
            name: .[1],
            occurrences: (.[2] | tonumber)
        })
        | group_by(.name)
        | map({
            name: .[0].name,
            projects: (map(.project) | unique | length),
            occurrences: (map(.occurrences) | add),
            evidence: (map({project: .project, occurrences: .occurrences}) | sort_by(.project))
        })
        | sort_by(-.projects, -.occurrences, .name)
    ' "$input"
}

CLASS_JSON="$(aggregate "$CLASS_OCC")"
MEMBER_JSON="$(aggregate "$MEMBER_OCC")"

REPORT_JSON="$(jq -n \
    --arg upstream_repo "$(jq -r '.upstream.repository' "$MANIFEST")" \
    --arg upstream_commit "$(jq -r '.upstream.commit' "$MANIFEST")" \
    --argjson classes "$CLASS_JSON" \
    --argjson members "$MEMBER_JSON" \
    '{
        schema: 1,
        upstream: { repository: $upstream_repo, commit: $upstream_commit },
        unsupported_classes: $classes,
        unsupported_member_tokens: $members
    }')"

if [ -n "$EXPECTED_REPORT" ]; then
    FRESH_REPORT="$TMP_DIR/report.json"
    printf '%s\n' "$REPORT_JSON" > "$FRESH_REPORT"
    if ! cmp -s "$EXPECTED_REPORT" "$FRESH_REPORT"; then
        echo "surface-gaps.sh: FAIL: inventory freshness: $EXPECTED_REPORT differs from the fresh inventory" >&2
        exit 1
    fi
fi
if [ -n "$OUT_JSON" ]; then
    printf '%s\n' "$REPORT_JSON" > "$OUT_JSON"
    echo "wrote $OUT_JSON" >&2
elif [ -z "$EXPECTED_REPORT" ]; then
    printf '%s\n' "$REPORT_JSON"
fi
