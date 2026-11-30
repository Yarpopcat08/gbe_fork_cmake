#!/usr/bin/env bash
set -euo pipefail

function help_page() {
  cat <<'EOF'
Usage: ./build_linux.sh [options]

Options:
  --preset <name>   CMake configure/build preset (default: linux-x64-release)
  --target <name>   Build one target instead of the whole preset
  --deps            Build the third-party dependencies first
  --no-deps         Do not build dependencies (they must already exist)
  --j <count>       Parallel build jobs (default: 70% of CPU cores)
  --list            List available presets
  --help            Show this page

Examples:
  ./build_linux.sh
  ./build_linux.sh --preset linux-x64-debug
  ./build_linux.sh --preset linux-x64-release --target api_regular
  ./build_linux.sh --deps
EOF
}

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

PRESET="linux-x64-release"
TARGET=""
BUILD_DEPS=""
BUILD_JOBS=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --preset)
      PRESET="${2:?missing value for --preset}"
      shift 2
      ;;
    --target)
      TARGET="${2:?missing value for --target}"
      shift 2
      ;;
    --deps)
      BUILD_DEPS="ON"
      shift
      ;;
    --no-deps)
      BUILD_DEPS="OFF"
      shift
      ;;
    --j)
      BUILD_JOBS="${2:?missing value for --j}"
      shift 2
      ;;
    --list)
      cmake --list-presets
      exit 0
      ;;
    --help|-h)
      help_page
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      help_page >&2
      exit 1
      ;;
  esac
done

if ! command -v cmake >/dev/null 2>&1; then
  echo "cmake was not found in PATH" >&2
  exit 1
fi

if [[ -z "$BUILD_JOBS" ]]; then
  cpu_count="$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)"
  BUILD_JOBS=$(( cpu_count * 70 / 100 ))
  [[ "$BUILD_JOBS" -lt 1 ]] && BUILD_JOBS=1
fi

CONFIGURE_ARGS=("--preset" "$PRESET")
if [[ -n "$BUILD_DEPS" ]]; then
  CONFIGURE_ARGS+=("-DGBE_BUILD_DEPS=$BUILD_DEPS")
fi

echo "==> Configuring preset: $PRESET"
cmake "${CONFIGURE_ARGS[@]}"

BUILD_ARGS=("--build" "--preset" "$PRESET" "--parallel" "$BUILD_JOBS")
if [[ -n "$TARGET" ]]; then
  BUILD_ARGS+=("--target" "$TARGET")
elif [[ "$BUILD_DEPS" == "ON" ]]; then
  BUILD_ARGS+=("--target" "gbe_deps")
fi

echo "==> Building"
cmake "${BUILD_ARGS[@]}"

if [[ "$BUILD_DEPS" == "ON" && -z "$TARGET" ]]; then
  echo "==> Building emulator targets"
  cmake --build --preset "$PRESET" --parallel "$BUILD_JOBS"
fi
