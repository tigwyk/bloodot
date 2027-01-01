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

copy_corpus "$TMP/extra-expectation-corpus"
jq '.gate.p1.expectations["multiplayer-pong"] = {"validate_code": "project.document_unsupported", "run_code": "script.native_class_unsupported"}' \
  "$TMP/extra-expectation-corpus/manifest.json" > "$TMP/extra-expectation-corpus/manifest.new"
mv "$TMP/extra-expectation-corpus/manifest.new" "$TMP/extra-expectation-corpus/manifest.json"
expect_fail extra_p1_expectation "P1 classification expectations do not match the release gate" \
  "$ROOT/scripts/run-corpus.sh" --gate --project pong \
  --corpus-dir "$TMP/extra-expectation-corpus" --bloodot "$RUNTIME"

# 5. The post-1.0 surface-gap inventory must rank remaining classes with project
# evidence and reject a stale expected inventory.
"$ROOT/scripts/surface-gaps.sh" --bloodot "$RUNTIME" --out "$TMP/surface-gaps.json"
jq -e '
  .schema == 1 and
  ([.unsupported_classes[] | select(.name == "LinkButton" or .name == "Time" or .name == "ENetMultiplayerPeer" or .name == "ENetConnection")] | length) == 0 and
  ([.unsupported_member_tokens[] | select(.name == "connected_to_server" or .name == "peer_connected" or .name == "get_window" or .name == "compress")] | length) == 0
' "$TMP/surface-gaps.json" >/dev/null \
  || fail "surface_gaps_contract: resolved issue 12 classes or member tokens remain unsupported"

jq -e '[.unsupported_classes[].name] |
  index("LinkButton") == null and index("Time") == null and index("ENetMultiplayerPeer") == null and index("ENetConnection") == null
' "$TMP/surface-gaps.json" >/dev/null \
  || fail "surface_gaps_contract: newly supported classes remain unsupported"

jq -e '[.supported_classes[].name] |
  index("LinkButton") != null and index("Time") != null and index("ENetMultiplayerPeer") != null and index("ENetConnection") != null
' "$ROOT/metadata/supported_surface.json" >/dev/null \
  || fail "surface_gaps_claim: inventory classes must remain claimed in supported surface"

jq '.unsupported_classes += [{"name": "StaleClass", "projects": 1, "occurrences": 1, "evidence": [{"project": "multiplayer-pong", "occurrences": 1}]}]' "$TMP/surface-gaps.json" \
  > "$TMP/stale-surface-gaps.json"
expect_fail stale_surface_inventory "FAIL: inventory freshness" \
  "$ROOT/scripts/surface-gaps.sh" --bloodot "$RUNTIME" \
  --out "$TMP/stale-surface-gaps.json" --expected-report "$TMP/stale-surface-gaps.json"

echo "test-corpus-gate: ok"
