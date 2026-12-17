#!/bin/bash
# Build RMTweak.dylib (arm64, iOS 15+) with the Xcode toolchain.
# Runs on macOS (locally or GitHub Actions macos runner).
set -euo pipefail
cd "$(dirname "$0")"

SDK_PATH="$(xcrun --sdk iphoneos --show-sdk-path)"
mkdir -p build

# xcrun clang can fail to resolve on some runner images; use the toolchain
# binaries directly, falling back to PATH.
TOOLCHAIN_BIN="$(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain/usr/bin"
CLANG="$TOOLCHAIN_BIN/clang"
[ -x "$CLANG" ] || CLANG="$(command -v clang)"
LIPO="$TOOLCHAIN_BIN/lipo"
[ -x "$LIPO" ] || LIPO="$(command -v lipo)"
OTOOL="$TOOLCHAIN_BIN/otool"
[ -x "$OTOOL" ] || OTOOL="$(command -v otool)"
echo "Using clang: $CLANG"
"$CLANG" --version | head -1

"$CLANG" \
  -dynamiclib \
  -arch arm64 \
  -isysroot "$SDK_PATH" \
  -miphoneos-version-min=15.0 \
  -fobjc-arc \
  -O2 \
  -Wall \
  -framework UIKit \
  -framework Foundation \
  -framework CoreGraphics \
  -framework QuartzCore \
  -install_name @executable_path/RMTweak.dylib \
  -o build/RMTweak.dylib \
  src/RMTweak.m

# Ad-hoc sign so the dylib carries a valid signature structure;
# the signing tool re-signs everything with the real certificate anyway.
codesign --force --sign - build/RMTweak.dylib

echo "== file =="
file build/RMTweak.dylib
echo "== arch =="
"$LIPO" -info build/RMTweak.dylib
echo "== linked libraries =="
"$OTOOL" -L build/RMTweak.dylib
echo "== install name =="
"$OTOOL" -D build/RMTweak.dylib
ls -lh build/RMTweak.dylib
