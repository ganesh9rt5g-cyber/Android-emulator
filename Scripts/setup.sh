#!/usr/bin/env bash
set -euo pipefail

# DroidBox iOS — macOS build host dependency bootstrap
# Run this script on macOS (Xcode 16+ installed). Not executable on Windows 11.

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "ERROR: setup.sh requires macOS with Xcode installed."
  echo "Windows 11 users: see Documentation/BUILD_GUIDE.md."
  exit 1
fi

command -v xcodebuild >/dev/null 2>&1 || { echo "ERROR: Xcode CLI tools missing. Install Xcode from the App Store."; exit 1; }
command -v brew >/dev/null 2>&1 || { echo "ERROR: Homebrew missing. Visit https://brew.sh"; exit 1; }

echo "Installing host build tools via Homebrew..."
brew install meson ninja pkg-config python3 gettext autoconf automake libtool cmake

mkdir -p Vendor Frameworks

if [[ ! -d "Vendor/qemu" ]]; then
  echo "Cloning utmapp/qemu (iOS-patched QEMU fork)..."
  git clone --depth 1 https://github.com/utmapp/qemu.git Vendor/qemu
else
  echo "Vendor/qemu already exists."
fi

if [[ ! -f "Vendor/libslirp-v4.9.9.tar.bz2" ]]; then
  echo "Downloading libslirp 4.9.9..."
  curl -fsSL -o Vendor/libslirp-v4.9.9.tar.bz2 \
    "https://gitlab.freedesktop.org/slirp/libslirp/-/archive/v4.9.9/libslirp-v4.9.9.tar.bz2"
fi

echo "Setup complete. Next step: run ./Scripts/build.sh --mode tci (or --mode jit)"
