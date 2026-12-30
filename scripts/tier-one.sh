#!/usr/bin/env bash
# Offline tier-one gate for macOS arm64 and Linux x64.
set -euo pipefail

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$ROOT"

fail() {
  echo "tier-one: FAIL: $*" >&2
  exit 1
}

os="$(uname -s)"
arch="$(uname -m)"
case "$os:$arch" in
  Darwin:arm64|Linux:x86_64) ;;
  *) fail "unsupported platform '$os $arch' (requires macOS arm64 or Linux x64)" ;;
esac

BLOOD="${BLOOD:-blood}"
command -v "$BLOOD" >/dev/null 2>&1 || fail "Blood toolchain '$BLOOD' is not on PATH"

TMP="$(mktemp -d "${TMPDIR:-/tmp}/bloodot-tier-one.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
RUNTIME="$TMP/bloodot"
CONFORMANCE="$TMP/bloodot-conformance"

status_before="$(git status --porcelain --untracked-files=all -- fixtures conformance core metadata)"

echo "tier-one: $os $arch via $BLOOD"
"$BLOOD" check
"$BLOOD" lint
BLOOD_NO_VERDICT_CACHE=1 "$BLOOD" test

"$BLOOD" build --release bloodot.runtime.main -o "$RUNTIME"
"$BLOOD" build --release bloodot.conformance.main -o "$CONFORMANCE"

# Checked-in generated metadata and provenance must be fresh and deterministic.
"$CONFORMANCE" --generate-classdb --out "$TMP/classdb_generated.blood" --provenance "$TMP/classdb_provenance.json"
cmp -s core/classdb_generated.blood "$TMP/classdb_generated.blood" || fail "core/classdb_generated.blood is stale"
cmp -s metadata/godot_classdb_provenance.json "$TMP/classdb_provenance.json" || fail "metadata/godot_classdb_provenance.json is stale"
"$CONFORMANCE" --generate-extension-api --out "$TMP/extension_api_generated.blood" --provenance "$TMP/extension_api_provenance.json"
cmp -s core/extension_api_generated.blood "$TMP/extension_api_generated.blood" || fail "core/extension_api_generated.blood is stale"
cmp -s metadata/godot_extension_api_provenance.json "$TMP/extension_api_provenance.json" || fail "metadata/godot_extension_api_provenance.json is stale"
"$CONFORMANCE" --generate-surface --out "$TMP/surface_generated.blood"
cmp -s core/surface_generated.blood "$TMP/surface_generated.blood" || fail "core/surface_generated.blood is stale"
"$CONFORMANCE" --generate-provenance --out "$TMP/provenance_manifest.json"
cmp -s metadata/provenance_manifest.json "$TMP/provenance_manifest.json" || fail "metadata/provenance_manifest.json is stale"

# Pure packages must stay host- and FFI-free; host capabilities stay in adapters.
for pkg in core formats shader presentation scene physics binding scripting; do
  manifest="$pkg/package.blood"
  [ -f "$manifest" ] || fail "missing $manifest"
  grep -qE '^[[:space:]]*caps: \[\]$' "$manifest" || fail "$manifest must declare caps: []"
  if grep -qE 'caps: \[[^]]' "$manifest"; then
    fail "$manifest declares host capabilities"
  fi
  if grep -qE 'allow_ffi|[[:space:]]ffi[[:space:]]*:' "$manifest"; then
    fail "$manifest declares FFI"
  fi
  if grep -RInE '(^|[^A-Za-z_])std\.sys([^A-Za-z_]|$)' "$pkg" --include='*.blood' >/dev/null; then
    fail "$pkg references host std.sys APIs"
  fi
done
grep -q 'caps: \[\.Fs, \.Env, \.Stdio\]' runtime/package.blood || fail "runtime capabilities changed"
if grep -q '\.Process' runtime/package.blood; then fail "runtime must not hold process capability"; fi
grep -q 'caps: \[\.Fs, \.Env, \.Stdio, \.Process\]' conformance/package.blood || fail "conformance capabilities changed"
if grep -RIn '\.Process' --include='package.blood' . | grep -v '^./conformance/package.blood:' >/dev/null; then
  fail "process capability is only allowed in the conformance package"
fi
grep -q 'allow_ffi: true' runtime/package.blood || fail "runtime FFI boundary changed"
grep -q 'symbols: \["blood_ui_\*", "bloodot_audio_\*"\]' runtime/package.blood || fail "runtime FFI symbols changed"
if grep -RInE 'allow_ffi|[[:space:]]ffi[[:space:]]*:' --include='package.blood' . | grep -v '^./runtime/package.blood:' >/dev/null; then
  fail "FFI is only allowed in the runtime adapter"
fi

# Offline release conformance: all scripted fixtures, captures, exit statuses, and fixture hashes.
"$CONFORMANCE" --verify-release "$RUNTIME"

run_scenario() {
  local fixture="$1"
  local scenario="$2"
  local out="$3"
  mkdir -p "$out/cache" "$out/captures"
  "$RUNTIME" scenario --headless --path "$fixture" --scenario "$scenario" \
    --cache-dir "$out/cache" --capture-dir "$out/captures" \
    --fixed-fps 60 --seed 0 --trace "$out/trace.jsonl" >/dev/null
}

# Repeated runs must be byte-identical for scripted captures, audio, and diagnostics.
run_scenario fixtures/script-lifecycle-presentation conformance/scenarios/script-lifecycle-presentation.json "$TMP/det-script-1"
run_scenario fixtures/script-lifecycle-presentation conformance/scenarios/script-lifecycle-presentation.json "$TMP/det-script-2"
cmp -s "$TMP/det-script-1/trace.jsonl" "$TMP/det-script-2/trace.jsonl" || fail "scripted trace is not deterministic"
diff -r "$TMP/det-script-1/captures" "$TMP/det-script-2/captures" >/dev/null || fail "scripted captures are not deterministic"

run_scenario fixtures/movie conformance/scenarios/movie-capture.json "$TMP/det-movie-1"
run_scenario fixtures/movie conformance/scenarios/movie-capture.json "$TMP/det-movie-2"
cmp -s "$TMP/det-movie-1/trace.jsonl" "$TMP/det-movie-2/trace.jsonl" || fail "audio capture trace is not deterministic"
diff -r "$TMP/det-movie-1/captures" "$TMP/det-movie-2/captures" >/dev/null || fail "audio capture sidecars are not deterministic"

run_scenario fixtures/script-builtins conformance/scenarios/script-builtins-diagnostics.json "$TMP/det-diag-1"
run_scenario fixtures/script-builtins conformance/scenarios/script-builtins-diagnostics.json "$TMP/det-diag-2"
cmp -s "$TMP/det-diag-1/trace.jsonl" "$TMP/det-diag-2/trace.jsonl" || fail "script diagnostics trace is not deterministic"

particle_fixtures_before="$(find fixtures/stage4-particles fixtures/stage4-particles-render -type f -exec cksum {} + | sort)"
run_scenario fixtures/stage4-particles conformance/scenarios/stage4-particles-sim.json "$TMP/det-particle-sim-1"
run_scenario fixtures/stage4-particles conformance/scenarios/stage4-particles-sim.json "$TMP/det-particle-sim-2"
cmp -s "$TMP/det-particle-sim-1/trace.jsonl" "$TMP/det-particle-sim-2/trace.jsonl" || fail "particle simulation trace is not deterministic"
run_scenario fixtures/stage4-particles-render conformance/scenarios/stage4-particles-capture.json "$TMP/det-particle-cap-1"
run_scenario fixtures/stage4-particles-render conformance/scenarios/stage4-particles-capture.json "$TMP/det-particle-cap-2"
cmp -s "$TMP/det-particle-cap-1/trace.jsonl" "$TMP/det-particle-cap-2/trace.jsonl" || fail "particle capture trace is not deterministic"
diff -r "$TMP/det-particle-cap-1/captures" "$TMP/det-particle-cap-2/captures" >/dev/null || fail "particle captures are not deterministic"
particle_fixtures_after="$(find fixtures/stage4-particles fixtures/stage4-particles-render -type f -exec cksum {} + | sort)"
[ "$particle_fixtures_before" = "$particle_fixtures_after" ] || fail "particle fixtures changed during determinism runs"

particle3d_fixtures_before="$(find fixtures/stage4-particles3d fixtures/stage4-particles3d-render -type f -exec cksum {} + | sort)"
run_scenario fixtures/stage4-particles3d conformance/scenarios/stage4-particles3d-sim.json "$TMP/det-particle3d-sim-1"
run_scenario fixtures/stage4-particles3d conformance/scenarios/stage4-particles3d-sim.json "$TMP/det-particle3d-sim-2"
cmp -s "$TMP/det-particle3d-sim-1/trace.jsonl" "$TMP/det-particle3d-sim-2/trace.jsonl" || fail "3D particle simulation trace is not deterministic"
run_scenario fixtures/stage4-particles3d-render conformance/scenarios/stage4-particles3d-capture.json "$TMP/det-particle3d-cap-1"
run_scenario fixtures/stage4-particles3d-render conformance/scenarios/stage4-particles3d-capture.json "$TMP/det-particle3d-cap-2"
cmp -s "$TMP/det-particle3d-cap-1/trace.jsonl" "$TMP/det-particle3d-cap-2/trace.jsonl" || fail "3D particle capture trace is not deterministic"
diff -r "$TMP/det-particle3d-cap-1/captures" "$TMP/det-particle3d-cap-2/captures" >/dev/null || fail "3D particle captures are not deterministic"
particle3d_fixtures_after="$(find fixtures/stage4-particles3d fixtures/stage4-particles3d-render -type f -exec cksum {} + | sort)"
[ "$particle3d_fixtures_before" = "$particle3d_fixtures_after" ] || fail "3D particle fixtures changed during determinism runs"

# Shared-cache concurrent scripted runs must stay isolated and deterministic.
shared_cache="$TMP/shared-cache"
mkdir -p "$shared_cache"
pids=()
for i in 1 2 3 4; do
  mkdir -p "$TMP/conc-$i/captures"
  "$RUNTIME" scenario --headless --path fixtures/script-lifecycle-presentation \
    --scenario conformance/scenarios/script-lifecycle-presentation.json \
    --cache-dir "$shared_cache" --capture-dir "$TMP/conc-$i/captures" \
    --fixed-fps 60 --seed 0 --trace "$TMP/conc-$i/trace.jsonl" >/dev/null &
  pids+=("$!")
done
for pid in "${pids[@]}"; do
  wait "$pid" || fail "concurrent scripted run failed"
done
for i in 2 3 4; do
  cmp -s "$TMP/conc-1/trace.jsonl" "$TMP/conc-$i/trace.jsonl" || fail "concurrent trace differs"
  diff -r "$TMP/conc-1/captures" "$TMP/conc-$i/captures" >/dev/null || fail "concurrent captures differ"
done
cache_file="$(find "$shared_cache" -type f | sort | head -n 1)"
[ -n "$cache_file" ] || fail "concurrent scripted runs did not populate the shared cache"
cp "$cache_file" "$TMP/cache-good"

# Corrupting one cache entry must be repaired without changing observable output.
printf 'corrupt cache entry\n' > "$cache_file"
mkdir -p "$TMP/corrupt/cache" "$TMP/corrupt/captures"
"$RUNTIME" scenario --headless --path fixtures/script-lifecycle-presentation \
  --scenario conformance/scenarios/script-lifecycle-presentation.json \
  --cache-dir "$shared_cache" --capture-dir "$TMP/corrupt/captures" \
  --fixed-fps 60 --seed 0 --trace "$TMP/corrupt/trace.jsonl" >/dev/null
cmp -s "$TMP/det-script-1/trace.jsonl" "$TMP/corrupt/trace.jsonl" || fail "corrupt cache changed trace output"
cmp -s "$cache_file" "$TMP/cache-good" || fail "corrupt cache entry was not rebuilt deterministically"

# Isolated cache directories must not leak into each other.
run_scenario fixtures/script-lifecycle-presentation conformance/scenarios/script-lifecycle-presentation.json "$TMP/iso-a"
run_scenario fixtures/script-lifecycle-presentation conformance/scenarios/script-lifecycle-presentation.json "$TMP/iso-b"
diff -r "$TMP/iso-a/cache" "$TMP/iso-b/cache" >/dev/null || fail "isolated caches differ"
cmp -s "$TMP/iso-a/trace.jsonl" "$TMP/iso-b/trace.jsonl" || fail "isolated cache traces differ"

# Scripted CLI failure exit status must match the documented contract.
set +e
"$RUNTIME" run --headless --path fixtures/script-warnings-error >"$TMP/err.stdout" 2>"$TMP/err.stderr"
script_status=$?
set -e
[ "$script_status" -eq 1 ] || fail "warnings-as-errors project exited $script_status, expected 1"
grep -q '^bloodot: script\.' "$TMP/err.stderr" || fail "scripted failure stderr missing script diagnostic"

status_after="$(git status --porcelain --untracked-files=all -- fixtures conformance core metadata)"
[ "$status_before" = "$status_after" ] || fail "project fixture/conformance tree changed during tier-one gate"

echo "tier-one: ok ($os $arch)"
