#!/bin/bash
set -eu
cd "$(dirname "$0")"
export CLANG_MODULE_CACHE_PATH="${TMPDIR:-/tmp}/chop-modules"
swiftc -target arm64-apple-macos14 -D TESTING Sources/*.swift Tests/*.swift -o "${TMPDIR:-/tmp}/chop-check"
"${TMPDIR:-/tmp}/chop-check"
