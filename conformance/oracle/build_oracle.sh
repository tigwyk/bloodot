#!/bin/sh
# Build the pinned render-capable Godot oracle (macOS arm64, Metal) from pinned source.
set -eu

PINNED_COMMIT=b729a56c899680fdc5093270d727c5c8f31479a9
PINNED_VERSION=4.9.dev.custom_build.b729a56c8
PINNED_BLAKE3=282864e86dcec6d9f780a86273855ddcfada706255419ba6477ad4dc0d2d551e

usage() {
    cat <<EOF
usage: conformance/oracle/build_oracle.sh [godot-source-dir]

Builds the pinned render-capable Godot oracle from an existing Godot source checkout at
commit $PINNED_COMMIT using the exact command:

  scons platform=macos target=template_debug arch=arm64 metal=yes vulkan=no opengl3=no disable_path_overrides=no

godot-source-dir defaults to \$GODOT_SOURCE or /tmp/godot-pinned. The checkout must already
exist; this script does not clone or fetch anything. SCons must be installed locally and on
PATH, or passed via \$SCONS (for example: python3 -m pip install scons).

Output binary: <godot-source-dir>/bin/godot.macos.template_debug.arm64
Pinned oracle version: $PINNED_VERSION
Recorded canonical oracle BLAKE3 (provenance): $PINNED_BLAKE3
EOF
}

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
    usage
    exit 0
fi
if [ "$#" -gt 1 ]; then
    usage >&2
    exit 2
fi

SOURCE="${1:-${GODOT_SOURCE:-/tmp/godot-pinned}}"
if [ ! -f "$SOURCE/SConstruct" ]; then
    echo "build_oracle.sh: '$SOURCE' is not a Godot source checkout (missing SConstruct)" >&2
    echo "Check out Godot at commit $PINNED_COMMIT first, then pass that directory or set GODOT_SOURCE." >&2
    exit 1
fi
if ! command -v git >/dev/null 2>&1; then
    echo "build_oracle.sh: git is required to verify the source commit $PINNED_COMMIT" >&2
    exit 1
fi
ACTUAL_COMMIT=$(git -C "$SOURCE" rev-parse HEAD 2>/dev/null || true)
if [ -z "$ACTUAL_COMMIT" ]; then
    echo "build_oracle.sh: '$SOURCE' is not a git checkout; cannot verify pinned commit $PINNED_COMMIT" >&2
    exit 1
fi
if [ "$ACTUAL_COMMIT" != "$PINNED_COMMIT" ]; then
    echo "build_oracle.sh: '$SOURCE' is at commit $ACTUAL_COMMIT, expected pinned commit $PINNED_COMMIT" >&2
    echo "Check out the pinned commit (git -C '$SOURCE' checkout $PINNED_COMMIT) and retry." >&2
    exit 1
fi

SCONS_BIN="${SCONS:-scons}"
if ! command -v "$SCONS_BIN" >/dev/null 2>&1; then
    echo "build_oracle.sh: SCons not found ('$SCONS_BIN')." >&2
    echo "Install SCons locally (for example: python3 -m pip install scons) or set SCONS=/path/to/scons." >&2
    echo "This script performs no network access and does not clone Godot." >&2
    exit 1
fi

echo "build_oracle.sh: building pinned Godot oracle from '$SOURCE' at $PINNED_COMMIT" >&2
(
    cd "$SOURCE"
    "$SCONS_BIN" platform=macos target=template_debug arch=arm64 metal=yes vulkan=no opengl3=no disable_path_overrides=no
)

BINARY="$SOURCE/bin/godot.macos.template_debug.arm64"
if [ ! -x "$BINARY" ]; then
    echo "build_oracle.sh: build finished but '$BINARY' is missing or not executable" >&2
    exit 1
fi

VERSION=$("$BINARY" --version)
if [ "$VERSION" != "$PINNED_VERSION" ]; then
    echo "build_oracle.sh: built binary reports version '$VERSION', expected '$PINNED_VERSION'" >&2
    exit 1
fi

echo "build_oracle.sh: built $BINARY"
echo "build_oracle.sh: version $VERSION"
if command -v b3sum >/dev/null 2>&1; then
    DIGEST=$(b3sum "$BINARY" | awk '{print $1}')
    echo "build_oracle.sh: BLAKE3 $DIGEST"
    if [ "$DIGEST" != "$PINNED_BLAKE3" ]; then
        echo "build_oracle.sh: note: this rebuild's digest differs from the recorded canonical oracle digest $PINNED_BLAKE3 (digests vary across hosts/compilers; recorded provenance only; --oracle accepts any pinned-version render-capable Metal/Forward+ build verified by a capability probe)." >&2
    fi
else
    echo "build_oracle.sh: b3sum not found; recorded canonical oracle BLAKE3 is $PINNED_BLAKE3" >&2
fi
