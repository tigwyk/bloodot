#!/usr/bin/env bash
# Regression checks for the offline compatibility corpus gate.
# Usage: scripts/test-corpus-gate.sh <bloodot-binary>

set -euo pipefail

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
RUNTIME="${1:-}"
if [ -z "$RUNTIME" ] || [ ! -x "$RUNTIME" ]; then
  echo "test-corpus-gate: executable bloodot binary required" >&2
  exit 2
fi
RUNTIME="$(CDPATH= cd -- "$(dirname -- "$RUNTIME")" && pwd)/$(basename "$RUNTIME")"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/bloodot-corpus-test.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

fail() {
  echo "test-corpus-gate: FAIL: $*" >&2
  exit 1
}

expect_fail() {
  local label="$1"
  local pattern="$2"
  shift 2
  set +e
  local output
  output="$("$@" 2>&1)"
  local status=$?
  set -e
  [ "$status" -ne 0 ] || fail "$label: gate unexpectedly passed"
  printf '%s\n' "$output" | grep -q "$pattern" \
    || fail "$label: missing expected diagnostic '$pattern' in: $output"
}

copy_corpus() {
  local dest="$1"
  cp -R "$ROOT/corpus" "$dest"
}

# 1. Project-tree mutation must fail the gate and name the project.
copy_corpus "$TMP/mutation-corpus"
cat > "$TMP/mutate-bloodot" <<'EOF'
#!/usr/bin/env bash
if [ "${1:-}" = "run" ]; then
  prev=""
  for arg in "$@"; do
    if [ "$prev" = "--path" ]; then
      printf 'mutation probe\n' > "$arg/mutation_probe.txt"
    fi
    prev="$arg"
  done
fi
exec "$REAL_BLOODOT" "$@"
EOF
chmod +x "$TMP/mutate-bloodot"
export REAL_BLOODOT="$RUNTIME"
expect_fail mutation "FAIL: pong: project tree mutated" \
  "$ROOT/scripts/run-corpus.sh" --gate --project pong \
  --corpus-dir "$TMP/mutation-corpus" --bloodot "$TMP/mutate-bloodot"

# 2. A regressed runner command (wrong quit-after) must fail the trace contract.
copy_corpus "$TMP/regression-corpus"
cat > "$TMP/regress-bloodot" <<'EOF'
#!/usr/bin/env bash
args=()
while [ $# -gt 0 ]; do
  if [ "$1" = "--quit-after" ] && [ "${2:-}" = "5" ]; then
    args+=("--quit-after" "1")
    shift 2
  else
    args+=("$1")
    shift
  fi
done
exec "$REAL_BLOODOT" "${args[@]}"
EOF
chmod +x "$TMP/regress-bloodot"
expect_fail runner_regression "FAIL: pong: strict trace missing" \
  "$ROOT/scripts/run-corpus.sh" --gate --project pong \
  --corpus-dir "$TMP/regression-corpus" --bloodot "$TMP/regress-bloodot"

# 3. Stale or unlabeled manifest commit/license/priority metadata must fail.
copy_corpus "$TMP/metadata-corpus"
jq '.upstream.commit = "0000000000000000000000000000000000000000"' \
  "$TMP/metadata-corpus/manifest.json" > "$TMP/metadata-corpus/manifest.new"
mv "$TMP/metadata-corpus/manifest.new" "$TMP/metadata-corpus/manifest.json"
expect_fail stale_commit "FAIL: corpus manifest: stale or unlabeled upstream commit" \
  "$ROOT/scripts/run-corpus.sh" --gate --project pong \
  --corpus-dir "$TMP/metadata-corpus" --bloodot "$RUNTIME"

copy_corpus "$TMP/license-corpus"
jq '.upstream.license = ""' "$TMP/license-corpus/manifest.json" > "$TMP/license-corpus/manifest.new"
mv "$TMP/license-corpus/manifest.new" "$TMP/license-corpus/manifest.json"
expect_fail missing_license_label "FAIL: corpus manifest: missing MIT upstream license label" \
  "$ROOT/scripts/run-corpus.sh" --gate --project pong \
  --corpus-dir "$TMP/license-corpus" --bloodot "$RUNTIME"

copy_corpus "$TMP/license-file-corpus"
rm -f "$TMP/license-file-corpus/LICENSE.md"
expect_fail missing_license_file "FAIL: corpus manifest: license file is missing" \
  "$ROOT/scripts/run-corpus.sh" --gate --project pong \
  --corpus-dir "$TMP/license-file-corpus" --bloodot "$RUNTIME"

copy_corpus "$TMP/unlabeled-corpus"
jq 'del(.projects[] | select(.name == "pong") | .priority)' \
  "$TMP/unlabeled-corpus/manifest.json" > "$TMP/unlabeled-corpus/manifest.new"
mv "$TMP/unlabeled-corpus/manifest.new" "$TMP/unlabeled-corpus/manifest.json"
expect_fail unlabeled_priority "FAIL: corpus manifest: pong is unlabeled" \
  "$ROOT/scripts/run-corpus.sh" --gate --project pong \
  --corpus-dir "$TMP/unlabeled-corpus" --bloodot "$RUNTIME"

# 4. A stale checked-in report must fail the freshness check.
cp "$ROOT/corpus/report.json" "$TMP/stale-report.json"
sed -i.bak 's/"trace_lines": 60/"trace_lines": 61/' "$TMP/stale-report.json"
rm -f "$TMP/stale-report.json.bak"
expect_fail stale_report "FAIL: corpus report freshness" \
  "$ROOT/scripts/run-corpus.sh" --gate --bloodot "$RUNTIME" \
  --out "$TMP/fresh-report.json" --expected-report "$TMP/stale-report.json"

copy_corpus "$TMP/missing-expectation-corpus"
jq 'del(.gate.p1.expectations["multiplayer-pong"])' \
  "$TMP/missing-expectation-corpus/manifest.json" > "$TMP/missing-expectation-corpus/manifest.new"
mv "$TMP/missing-expectation-corpus/manifest.new" "$TMP/missing-expectation-corpus/manifest.json"
expect_fail missing_p1_expectation "P1 classification expectations do not match the release gate" \
  "$ROOT/scripts/run-corpus.sh" --gate --project pong \
  --corpus-dir "$TMP/missing-expectation-corpus" --bloodot "$RUNTIME"

copy_corpus "$TMP/parser-expectation-corpus"
jq '.gate.p1.expectations["multiplayer-pong"].validate_code = "script.parse_error"' \
  "$TMP/parser-expectation-corpus/manifest.json" > "$TMP/parser-expectation-corpus/manifest.new"
mv "$TMP/parser-expectation-corpus/manifest.new" "$TMP/parser-expectation-corpus/manifest.json"
expect_fail parser_p1_expectation "multiplayer-pong validate classification is not a stable unsupported diagnostic" \
  "$ROOT/scripts/run-corpus.sh" --gate --project pong \
  --corpus-dir "$TMP/parser-expectation-corpus" --bloodot "$RUNTIME"

# 5. P1 classification must reject unrelated errors, parser/setting crashes,
# unexpected success, and misleading success traces.
cat > "$TMP/fake-p1-bloodot" <<'EOF'
#!/usr/bin/env bash
args="$*"
mode="${FAKE_P1_MODE:-}"
trace=""
prev=""
for arg in "$@"; do
  if [ "$prev" = "--trace" ]; then
    trace="$arg"
  fi
  prev="$arg"
done
case "$args" in
  *multiplayer-pong*)
    case "$mode" in
      success)
        exit 0
        ;;
      invalid)
        echo "bloodot: project.script_invalid: fake unrelated failure" >&2
        exit 3
        ;;
      parser)
        echo "bloodot: script.parse_error: fake parser failure" >&2
        exit 3
        ;;
      wrong_unsupported)
        echo "bloodot: resource.type_unsupported: fake unrelated unsupported diagnostic" >&2
        exit 3
        ;;
      trace)
        if [ "${1:-}" = "validate" ]; then
          echo "bloodot: project.document_unsupported: fake node class" >&2
        else
          echo "bloodot: script.native_class_unsupported: fake native class" >&2
          if [ -n "$trace" ]; then
            printf '{"v":1}\n' > "$trace"
          fi
        fi
        exit 3
        ;;
    esac
    ;;
esac
exec "$REAL_BLOODOT" "$@"
EOF
chmod +x "$TMP/fake-p1-bloodot"

run_p1_case() {
  local label="$1"
  local mode="$2"
  local pattern="$3"
  copy_corpus "$TMP/p1-$label-corpus"
  expect_fail "p1_$label" "$pattern" \
    env FAKE_P1_MODE="$mode" \
    "$ROOT/scripts/run-corpus.sh" --gate --project multiplayer-pong \
    --corpus-dir "$TMP/p1-$label-corpus" --bloodot "$TMP/fake-p1-bloodot"
}
run_p1_case unexpected_success success \
  "FAIL: multiplayer-pong: validate: expected clean unsupported exit 3"
run_p1_case unrelated_error invalid \
  "FAIL: multiplayer-pong: P1 failure is not a stable unsupported diagnostic"
run_p1_case parser_crash parser \
  "P1 failure is a parser/analyzer or setting crash"
run_p1_case wrong_unsupported wrong_unsupported \
  "FAIL: multiplayer-pong: validate: expected documented P1 diagnostic"
run_p1_case success_trace trace \
  "FAIL: multiplayer-pong: run: P1 project left a success trace"

# 6. The post-1.0 surface-gap inventory must rank classes with project evidence
# and reject a stale expected inventory.
"$ROOT/scripts/surface-gaps.sh" --bloodot "$RUNTIME" --out "$TMP/surface-gaps.json"
jq -e '
  .schema == 1 and
  ([.unsupported_classes[] | select(.name == "LinkButton" or .name == "Time")] | length) == 0 and
  (.unsupported_classes | map(select(.name == "ENetMultiplayerPeer")) | .[0] |
    .projects == 1 and .occurrences == 3 and .evidence == [{"project":"multiplayer-pong","occurrences":3}]) and
  (.unsupported_member_tokens | map(select(.name == "connected_to_server")) | .[0] |
    .projects == 1 and .occurrences == 1 and .evidence == [{"project":"multiplayer-pong","occurrences":1}])
' "$TMP/surface-gaps.json" >/dev/null \
  || fail "surface_gaps_contract: inventory lacks expected class counts/evidence"

jq -e '[.unsupported_classes[].name] |
  index("LinkButton") == null and index("Time") == null and index("ENetMultiplayerPeer") != null
' "$TMP/surface-gaps.json" >/dev/null \
  || fail "surface_gaps_contract: newly supported classes remain unsupported"

jq -e '[.supported_classes[].name] |
  index("LinkButton") != null and index("Time") != null and index("ENetMultiplayerPeer") == null
' "$ROOT/metadata/supported_surface.json" >/dev/null \
  || fail "surface_gaps_claim: inventory classes must remain unclaimed in supported surface"

jq '.unsupported_classes[0].occurrences += 1' "$TMP/surface-gaps.json" \
  > "$TMP/stale-surface-gaps.json"
expect_fail stale_surface_inventory "FAIL: inventory freshness" \
  "$ROOT/scripts/surface-gaps.sh" --bloodot "$RUNTIME" \
  --out "$TMP/stale-surface-gaps.json" --expected-report "$TMP/stale-surface-gaps.json"

echo "test-corpus-gate: ok"
