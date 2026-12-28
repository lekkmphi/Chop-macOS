#!/bin/bash
set -eu
cd "$(dirname "$0")"
export CLANG_MODULE_CACHE_PATH="${TMPDIR:-/tmp}/chop-modules"
out=Chop.app/Contents
mkdir -p "$out"/{MacOS,Resources}
cp LICENSE "$out/Resources/LICENSE.txt"
cp Info.plist "$out/"
swiftc -target arm64-apple-macos14 -O Sources/*.swift -o "$out/MacOS/Chop"
if [ -f Chop.icns ]; then cp Chop.icns "$out/Resources/"; fi
codesign --force --sign - Chop.app
codesign --verify --strict Chop.app
