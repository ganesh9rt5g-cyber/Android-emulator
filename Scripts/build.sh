#!/usr/bin/env bash
set -euo pipefail

# DroidBox iOS — macOS cross-compilation pipeline for QEMU (arm64-apple-ios)
# Produces Frameworks/QEMU.xcframework from Vendor/qemu and Vendor/libslirp-*.tar.bz2.
#
# Usage:
#   ./Scripts/build.sh --mode tci   (no-JIT interpreter, safe for standard sideloading)
#   ./Scripts/build.sh --mode jit   (TCG JIT, requires StikDebug/Xcode on iOS 26+ TXM)

MODE="tci"
IOS_MIN_VERSION="17.0"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode)
      MODE="${2:-tci}"
      shift 2
      ;;
    --min-ios)
      IOS_MIN_VERSION="${2:-17.0}"
      shift 2
      ;;
    *)
      echo "Unknown option: $1"
      exit 1
      ;;
  esac
done

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "XCODE BUILD NOT EXECUTED — REQUIRES MACOS/XCODE VERIFICATION"
  exit 1
fi

for tool in xcrun meson ninja pkg-config python3; do
  command -v "${tool}" >/dev/null 2>&1 || {
    echo "ERROR: Missing required tool '${tool}'. Run ./Scripts/setup.sh first."
    exit 1
  }
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
BUILD_ROOT="${PROJECT_ROOT}/build-qemu-${MODE}"
SYSROOT_PREFIX="${BUILD_ROOT}/sysroot"
SDK_PATH="$(xcrun --sdk iphoneos --show-sdk-path)"
CC="$(xcrun --sdk iphoneos --find clang)"
CXX="$(xcrun --sdk iphoneos --find clang++)"
AR="$(xcrun --sdk iphoneos --find ar)"
STRIP="$(xcrun --sdk iphoneos --find strip)"
JOBS="$(sysctl -n hw.ncpu)"

COMMON_CFLAGS="-arch arm64 -isysroot ${SDK_PATH} -mios-version-min=${IOS_MIN_VERSION} -O2 -fPIC"
COMMON_LDFLAGS="-arch arm64 -isysroot ${SDK_PATH} -mios-version-min=${IOS_MIN_VERSION}"

mkdir -p "${BUILD_ROOT}" "${SYSROOT_PREFIX}/lib" "${SYSROOT_PREFIX}/include" "${PROJECT_ROOT}/Frameworks"

if [[ ! -d "${PROJECT_ROOT}/Vendor/qemu" ]]; then
  echo "ERROR: Vendor/qemu missing. Run ./Scripts/setup.sh first."
  exit 1
fi

# 1. Write Meson cross-file for arm64-apple-ios
CROSS_FILE="${BUILD_ROOT}/ios-arm64.meson"
cat > "${CROSS_FILE}" << MESON
[binaries]
c = ['${CC}']
cpp = ['${CXX}']
ar = '${AR}'
strip = '${STRIP}'
pkgconfig = 'pkg-config'

[host_machine]
system = 'darwin'
cpu_family = 'aarch64'
cpu = 'arm64'
endian = 'little'

[built-in options]
c_args = ['-arch', 'arm64', '-isysroot', '${SDK_PATH}', '-mios-version-min=${IOS_MIN_VERSION}', '-O2']
cpp_args = ['-arch', 'arm64', '-isysroot', '${SDK_PATH}', '-mios-version-min=${IOS_MIN_VERSION}', '-O2']
c_link_args = ['-arch', 'arm64', '-isysroot', '${SDK_PATH}', '-mios-version-min=${IOS_MIN_VERSION}']
cpp_link_args = ['-arch', 'arm64', '-isysroot', '${SDK_PATH}', '-mios-version-min=${IOS_MIN_VERSION}']

[properties]
sys_root = '${SDK_PATH}'
pkg_config_libdir = '${SYSROOT_PREFIX}/lib/pkgconfig'
MESON

# 2. Build libslirp 4.9.9 (if tarball exists)
SLIRP_TAR="${PROJECT_ROOT}/Vendor/libslirp-v4.9.9.tar.bz2"
if [[ -f "${SLIRP_TAR}" ]]; then
  echo "Building libslirp 4.9.9 for arm64-apple-ios..."
  SLIRP_SRC="${BUILD_ROOT}/libslirp-v4.9.9"
  SLIRP_BUILD="${BUILD_ROOT}/libslirp-build"
  rm -rf "${SLIRP_SRC}" "${SLIRP_BUILD}"
  mkdir -p "${SLIRP_SRC}"
  tar -xjf "${SLIRP_TAR}" -C "${SLIRP_SRC}" --strip-components=1
  meson setup "${SLIRP_BUILD}" "${SLIRP_SRC}" \
    --cross-file "${CROSS_FILE}" \
    --prefix="${SYSROOT_PREFIX}" \
    --default-library=static \
    -Dbuildtype=release
  ninja -C "${SLIRP_BUILD}" -j "${JOBS}"
  ninja -C "${SLIRP_BUILD}" install
fi

# 3. Configure & build utmapp/qemu for aarch64-softmmu
TCG_FLAG=""
if [[ "${MODE}" == "tci" ]]; then
  TCG_FLAG="--enable-tcg-interpreter"
fi

QEMU_BUILD="${BUILD_ROOT}/qemu-build"
mkdir -p "${QEMU_BUILD}"
cd "${QEMU_BUILD}"

echo "Configuring utmapp/qemu (${MODE} mode) for arm64-apple-ios..."
env \
  CC="${CC}" \
  CXX="${CXX}" \
  CFLAGS="${COMMON_CFLAGS}" \
  LDFLAGS="${COMMON_LDFLAGS}" \
  PKG_CONFIG_LIBDIR="${SYSROOT_PREFIX}/lib/pkgconfig" \
  "${PROJECT_ROOT}/Vendor/qemu/configure" \
    --target-list=aarch64-softmmu \
    --cross-prefix="" \
    --host=aarch64-apple-ios \
    --prefix="${SYSROOT_PREFIX}" \
    --disable-kvm \
    --disable-hvf \
    --disable-xen \
    --disable-gtk \
    --disable-sdl \
    --disable-vnc-sasl \
    --disable-docs \
    --disable-tests \
    --enable-slirp \
    ${TCG_FLAG}

ninja -j "${JOBS}"

# 4. Package static library into Frameworks/QEMU.xcframework if produced
if [[ -f "${QEMU_BUILD}/libqemu-system-aarch64.a" ]]; then
  echo "Creating Frameworks/QEMU.xcframework..."
  rm -rf "${PROJECT_ROOT}/Frameworks/QEMU.xcframework"
  xcodebuild -create-xcframework \
    -library "${QEMU_BUILD}/libqemu-system-aarch64.a" \
    -headers "${PROJECT_ROOT}/DroidBox-iOS/Virtualization" \
    -output "${PROJECT_ROOT}/Frameworks/QEMU.xcframework"
  echo "SUCCESS: Frameworks/QEMU.xcframework created."
  echo "Next: add it to Xcode Target -> Frameworks, Libraries, and Embedded Content,"
  echo "and set DROIDBOX_HAVE_LIBQEMU=1 under Build Settings -> Preprocessor Macros."
else
  echo "Build finished. Check ${QEMU_BUILD} for the exact libqemu archive name produced by your utmapp/qemu revision."
  echo "Package it via: xcodebuild -create-xcframework -library <path/to/libqemu.a> -output Frameworks/QEMU.xcframework"
fi
