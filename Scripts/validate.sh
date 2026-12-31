#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

echo "Running DroidBox iOS static validation..."
python3 "${SCRIPT_DIR}/validate_project.py" "${PROJECT_ROOT}"

echo "Checking shell script syntax..."
bash -n "${SCRIPT_DIR}/setup.sh"
bash -n "${SCRIPT_DIR}/build.sh"
bash -n "${SCRIPT_DIR}/validate.sh"

if command -v plutil >/dev/null 2>&1; then
  echo "Running Apple plutil lint..."
  plutil -lint "${PROJECT_ROOT}/DroidBox-iOS/Info.plist"
  plutil -lint "${PROJECT_ROOT}/DroidBox-iOS/DroidBox-iOS.entitlements"
else
  echo "plutil not installed (expected outside macOS); XML plist syntax already validated via Python plistlib."
fi

if command -v xcodebuild >/dev/null 2>&1; then
  echo "xcodebuild detected — listing schemes:"
  xcodebuild -list -project "${PROJECT_ROOT}/DroidBox-iOS.xcodeproj"
else
  echo "XCODE BUILD NOT EXECUTED — REQUIRES MACOS/XCODE VERIFICATION"
fi
