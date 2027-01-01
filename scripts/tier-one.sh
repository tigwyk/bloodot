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

status_before="$(git status --porcelain --untracked-files=all -- fixtures conformance core metadata corpus)"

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
for pkg in core formats editor gdextension export shader presentation scene physics net binding scripting platform; do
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
grep -q 'caps: \[\.Fs, \.Env, \.Net, \.Stdio\]' runtime/package.blood || fail "runtime capabilities changed"
if grep -q '\.Process' runtime/package.blood; then fail "runtime must not hold process capability"; fi
grep -q 'caps: \[\.Fs, \.Env, \.Net, \.Stdio, \.Process\]' conformance/package.blood || fail "conformance capabilities changed"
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

check_deterministic() {
  local fixture="$1"
  local scenario="$2"
  local label="$3"
  local before after
  before="$(find "$fixture" -type f -exec cksum {} + | sort)"
  run_scenario "$fixture" "$scenario" "$TMP/det-$label-1"
  run_scenario "$fixture" "$scenario" "$TMP/det-$label-2"
  cmp -s "$TMP/det-$label-1/trace.jsonl" "$TMP/det-$label-2/trace.jsonl" || fail "$label trace is not deterministic"
  diff -r "$TMP/det-$label-1/captures" "$TMP/det-$label-2/captures" >/dev/null || fail "$label captures are not deterministic"
  after="$(find "$fixture" -type f -exec cksum {} + | sort)"
  [ "$before" = "$after" ] || fail "$label fixture changed during determinism runs"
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

# Representative Stage 4 traces/captures must repeat identically and leave fixtures unchanged.
check_deterministic fixtures/physics-queries conformance/scenarios/physics-queries.json physics-queries
check_deterministic fixtures/physics3d-character conformance/scenarios/physics3d-character.json physics3d-character
check_deterministic fixtures/stage4-physics-query-surface conformance/scenarios/stage4-physics-query-surface.json physics-query-surface
check_deterministic fixtures/navigation-2d conformance/scenarios/navigation-2d-details.json navigation2d-details
check_deterministic fixtures/navigation-3d conformance/scenarios/navigation-3d-details.json navigation3d-details
check_deterministic fixtures/stage4-animation conformance/scenarios/stage4-animation.json animation
check_deterministic fixtures/stage4-animation-tree conformance/scenarios/stage4-animation-tree.json animation-tree
check_deterministic fixtures/tilemap conformance/scenarios/tilemap-cells.json tilemap-cells
check_deterministic fixtures/tilemap conformance/scenarios/tilemap-physics-nav.json tilemap-physics-nav
check_deterministic fixtures/fonts conformance/scenarios/fonts-text.json fonts-text
check_deterministic fixtures/ui-captures conformance/scenarios/ui-captures.json ui-captures
check_deterministic fixtures/stage4-scene3d conformance/scenarios/stage4-scene3d.json scene3d
check_deterministic fixtures/stage4-lighting3d conformance/scenarios/stage4-lighting3d.json lighting3d
check_deterministic fixtures/stage4-viewport3d conformance/scenarios/stage4-viewport3d-runtime.json viewport3d
check_deterministic fixtures/stage4-spatial-shader conformance/scenarios/stage4-spatial-shader-runtime.json spatial-shader
check_deterministic fixtures/stage4-sky-shader conformance/scenarios/stage4-sky-shader-runtime.json sky-shader
check_deterministic fixtures/stage4-gltf conformance/scenarios/stage4-gltf.json gltf
check_deterministic fixtures/stage4-gltf-skin conformance/scenarios/stage4-gltf-skin.json gltf-skin
check_deterministic fixtures/stage4-helpers conformance/scenarios/stage4-helpers-runtime.json helpers
check_deterministic fixtures/stage5-net conformance/scenarios/stage5-net-transport.json net-transport
check_deterministic fixtures/stage5-net-script conformance/scenarios/stage5-net-script.json net-script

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

# Stage 4 import caches (fonts/glTF) must be isolated, concurrent-safe, and corruption-recoverable.
font_cache_file="$(find "$TMP/det-fonts-text-1/cache" -type f -name 'import-font-*' | sort | head -n 1)"
[ -n "$font_cache_file" ] || fail "font import did not populate the cache"
diff -r "$TMP/det-fonts-text-1/cache" "$TMP/det-fonts-text-2/cache" >/dev/null || fail "isolated font import caches differ"
cp "$font_cache_file" "$TMP/font-cache-good"
printf 'corrupt font import\n' > "$font_cache_file"
mkdir -p "$TMP/font-repair/captures" "$TMP/font-warm/captures" "$TMP/font-stable/captures"
"$RUNTIME" scenario --headless --path fixtures/fonts \
  --scenario conformance/scenarios/fonts-text.json \
  --cache-dir "$TMP/det-fonts-text-1/cache" --capture-dir "$TMP/font-repair/captures" \
  --fixed-fps 60 --seed 0 --trace "$TMP/font-repair/trace.jsonl" >/dev/null
cmp -s "$font_cache_file" "$TMP/font-cache-good" || fail "corrupt font cache entry was not rebuilt deterministically"
diff -r "$TMP/det-fonts-text-1/cache" "$TMP/det-fonts-text-2/cache" >/dev/null || fail "repaired font cache differs from an intact cache"
"$RUNTIME" scenario --headless --path fixtures/fonts \
  --scenario conformance/scenarios/fonts-text.json \
  --cache-dir "$TMP/det-fonts-text-2/cache" --capture-dir "$TMP/font-warm/captures" \
  --fixed-fps 60 --seed 0 --trace "$TMP/font-warm/trace.jsonl" >/dev/null
"$RUNTIME" scenario --headless --path fixtures/fonts \
  --scenario conformance/scenarios/fonts-text.json \
  --cache-dir "$TMP/det-fonts-text-1/cache" --capture-dir "$TMP/font-stable/captures" \
  --fixed-fps 60 --seed 0 --trace "$TMP/font-stable/trace.jsonl" >/dev/null
cmp -s "$TMP/font-warm/trace.jsonl" "$TMP/font-stable/trace.jsonl" || fail "repaired font cache changed trace output"

gltf_cache_file="$(find "$TMP/det-gltf-1/cache" -type f -name 'import-gltf-*' | sort | head -n 1)"
[ -n "$gltf_cache_file" ] || fail "glTF import did not populate the cache"
diff -r "$TMP/det-gltf-1/cache" "$TMP/det-gltf-2/cache" >/dev/null || fail "isolated glTF import caches differ"
cp "$gltf_cache_file" "$TMP/gltf-cache-good"
printf 'corrupt glTF import\n' > "$gltf_cache_file"
mkdir -p "$TMP/gltf-repair/captures" "$TMP/gltf-warm/captures" "$TMP/gltf-stable/captures"
"$RUNTIME" scenario --headless --path fixtures/stage4-gltf \
  --scenario conformance/scenarios/stage4-gltf.json \
  --cache-dir "$TMP/det-gltf-1/cache" --capture-dir "$TMP/gltf-repair/captures" \
  --fixed-fps 60 --seed 0 --trace "$TMP/gltf-repair/trace.jsonl" >/dev/null
cmp -s "$gltf_cache_file" "$TMP/gltf-cache-good" || fail "corrupt glTF cache entry was not rebuilt deterministically"
diff -r "$TMP/det-gltf-1/cache" "$TMP/det-gltf-2/cache" >/dev/null || fail "repaired glTF cache differs from an intact cache"
"$RUNTIME" scenario --headless --path fixtures/stage4-gltf \
  --scenario conformance/scenarios/stage4-gltf.json \
  --cache-dir "$TMP/det-gltf-2/cache" --capture-dir "$TMP/gltf-warm/captures" \
  --fixed-fps 60 --seed 0 --trace "$TMP/gltf-warm/trace.jsonl" >/dev/null
"$RUNTIME" scenario --headless --path fixtures/stage4-gltf \
  --scenario conformance/scenarios/stage4-gltf.json \
  --cache-dir "$TMP/det-gltf-1/cache" --capture-dir "$TMP/gltf-stable/captures" \
  --fixed-fps 60 --seed 0 --trace "$TMP/gltf-stable/trace.jsonl" >/dev/null
cmp -s "$TMP/gltf-warm/trace.jsonl" "$TMP/gltf-stable/trace.jsonl" || fail "repaired glTF cache changed trace output"

shared_import_cache="$TMP/shared-import-cache"
mkdir -p "$shared_import_cache"
import_pids=()
for i in 1 2 3 4; do
  mkdir -p "$TMP/import-conc-$i/captures"
  "$RUNTIME" scenario --headless --path fixtures/stage4-gltf \
    --scenario conformance/scenarios/stage4-gltf.json \
    --cache-dir "$shared_import_cache" --capture-dir "$TMP/import-conc-$i/captures" \
    --fixed-fps 60 --seed 0 --trace "$TMP/import-conc-$i/trace.jsonl" >/dev/null &
  import_pids+=("$!")
done
for pid in "${import_pids[@]}"; do
  wait "$pid" || fail "concurrent glTF import run failed"
done
for i in 1 2 3 4; do
  sed -E 's/"cache":"[^"]*"/"cache":"normalized"/g' "$TMP/import-conc-$i/trace.jsonl" > "$TMP/import-conc-$i/trace.norm"
done
for i in 2 3 4; do
  cmp -s "$TMP/import-conc-1/trace.norm" "$TMP/import-conc-$i/trace.norm" || fail "concurrent glTF import trace differs"
  diff -r "$TMP/import-conc-1/captures" "$TMP/import-conc-$i/captures" >/dev/null || fail "concurrent glTF import captures differ"
done
[ -n "$(find "$shared_import_cache" -type f -name 'import-gltf-*' | head -n 1)" ] || fail "concurrent glTF imports did not populate the shared cache"
mkdir -p "$TMP/import-warm/captures"
"$RUNTIME" scenario --headless --path fixtures/stage4-gltf \
  --scenario conformance/scenarios/stage4-gltf.json \
  --cache-dir "$shared_import_cache" --capture-dir "$TMP/import-warm/captures" \
  --fixed-fps 60 --seed 0 --trace "$TMP/import-warm/trace.jsonl" >/dev/null
if grep -q '"cache":"rebuilt"' "$TMP/import-warm/trace.jsonl"; then fail "warm shared glTF import cache was not reused"; fi

# Scripted CLI failure exit status must match the documented contract.
set +e
"$RUNTIME" run --headless --path fixtures/script-warnings-error >"$TMP/err-script.stdout" 2>"$TMP/err-script.stderr"
script_status=$?
"$RUNTIME" run --headless --path fixtures/physics-settings-unsupported >"$TMP/err-phys-u.stdout" 2>"$TMP/err-phys-u.stderr"
physics_unsupported_status=$?
"$RUNTIME" run --headless --path fixtures/physics-settings-invalid >"$TMP/err-phys-i.stdout" 2>"$TMP/err-phys-i.stderr"
physics_invalid_status=$?
"$RUNTIME" run --headless --path fixtures/ui-diagnostics-project-setting >"$TMP/err-ui-s.stdout" 2>"$TMP/err-ui-s.stderr"
ui_setting_status=$?
"$RUNTIME" run --headless --path fixtures/ui-diagnostics-theme-malformed >"$TMP/err-ui-t.stdout" 2>"$TMP/err-ui-t.stderr"
ui_theme_status=$?
ui_theme_stderr="$(cat "$TMP/err-ui-t.stderr")"
set -e
[ "$script_status" -eq 1 ] || fail "warnings-as-errors project exited $script_status, expected 1"
grep -q '^bloodot: script\.' "$TMP/err-script.stderr" || fail "scripted failure stderr missing script diagnostic"
[ "$physics_unsupported_status" -eq 3 ] || fail "unsupported physics setting exited $physics_unsupported_status, expected 3"
[ "$physics_invalid_status" -eq 1 ] || fail "invalid physics setting exited $physics_invalid_status, expected 1"
[ "$ui_setting_status" -eq 3 ] || fail "unsupported UI project setting exited $ui_setting_status, expected 3"
[ "$ui_theme_status" -eq 1 ] || fail "malformed UI theme exited $ui_theme_status, expected 1"
case "$ui_theme_stderr" in
  *"bloodot: ui.theme_malformed:"*) ;;
  *) fail "malformed UI theme stderr missing ui.theme_malformed" ;;
esac
# Nonfatal Stage 4 limit/unsupported diagnostics stay trace events with exit status 0.
run_scenario fixtures/stage4-lighting3d-limits conformance/scenarios/stage4-lighting3d-limits.json "$TMP/diag-stage4-limit"
grep -q '"code":"render3d.limit_exceeded"' "$TMP/diag-stage4-limit/trace.jsonl" || fail "Stage 4 limit diagnostic missing from trace"
run_scenario fixtures/fonts-bad conformance/scenarios/fonts-diagnostics.json "$TMP/diag-stage4-font"
grep -q '"code":"font.feature_unsupported"' "$TMP/diag-stage4-font/trace.jsonl" || fail "Stage 4 unsupported diagnostic missing from trace"

# Ranked post-1.0 surface-gap inventory stays in sync with the corpus.
"$ROOT/scripts/surface-gaps.sh" --bloodot "$RUNTIME" \
  --out "$TMP/surface-gaps.json" \
  --expected-report "$ROOT/.scratch/godot-port-stage-6/post-1.0-inventory.json"
# Offline real-project corpus release gate: P0 pass/determinism/immutability,
# P1 clean exit-3 classification, metadata/provenance checks, and report freshness.
"$ROOT/scripts/run-corpus.sh" --gate --bloodot "$RUNTIME" \
  --out "$TMP/corpus-report.json" --expected-report "$ROOT/corpus/report.json"
"$ROOT/scripts/test-corpus-gate.sh" "$RUNTIME"

status_after="$(git status --porcelain --untracked-files=all -- fixtures conformance core metadata corpus)"
[ "$status_before" = "$status_after" ] || fail "project fixture/conformance/corpus tree changed during tier-one gate"

echo "tier-one: ok ($os $arch)"
