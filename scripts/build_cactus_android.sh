#!/usr/bin/env bash
set -euo pipefail

# Build the exact Cactus engine revision used by cactus_ffi.dart.
readonly CACTUS_REVISION="11df05f10796132dc700c30fc41d874ea987db5f"
readonly CACTUS_REPOSITORY="https://github.com/cactus-compute/engine.git"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
readonly DEST_DIR="$PROJECT_ROOT/android/app/src/main/jniLibs/arm64-v8a"
readonly LICENSE_FILE="$PROJECT_ROOT/third_party/cactus-engine/LICENSE"

for tool in git cmake; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Error: '$tool' is required to build Cactus." >&2
    exit 1
  fi
done

if [[ ! -f "$LICENSE_FILE" ]]; then
  echo "Error: bundled Cactus license notice is missing: $LICENSE_FILE" >&2
  exit 1
fi

BUILD_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/aves-cactus.XXXXXX")"
trap 'rm -rf "$BUILD_ROOT"' EXIT

SOURCE_DIR="$BUILD_ROOT/engine"

echo "Fetching Cactus engine revision $CACTUS_REVISION..."
git clone --quiet --no-checkout "$CACTUS_REPOSITORY" "$SOURCE_DIR"
git -C "$SOURCE_DIR" checkout --quiet --detach "$CACTUS_REVISION"

if ! cmp -s "$LICENSE_FILE" "$SOURCE_DIR/LICENSE"; then
  echo "Error: Cactus license differs from the vendored notice." >&2
  echo "Review the license change before updating the pinned engine." >&2
  exit 1
fi

echo "Building Cactus for Android arm64-v8a..."
"$SOURCE_DIR/android/build.sh"

BUILT_LIBRARY="$SOURCE_DIR/android/libcactus_engine.so"
if [[ ! -s "$BUILT_LIBRARY" ]]; then
  echo "Error: Cactus build did not produce $BUILT_LIBRARY" >&2
  exit 1
fi

mkdir -p "$DEST_DIR"
TEMP_LIBRARY="$DEST_DIR/libcactus_engine.so.tmp"
cp "$BUILT_LIBRARY" "$TEMP_LIBRARY"
mv "$TEMP_LIBRARY" "$DEST_DIR/libcactus_engine.so"

echo "Cactus native library installed at:"
echo "  $DEST_DIR/libcactus_engine.so"
echo "Only arm64-v8a is built by the pinned upstream Android build script."
