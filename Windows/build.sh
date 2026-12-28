#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p dist res
cp ../LICENSE dist/LICENSE.txt
version=$(sed -n 's/.*name="version" content="\([0-9.]*\)".*/\1/p' ui/index.html)
build=$(sed -n 's/.*name="build" content="\([0-9]*\)".*/\1/p' ui/index.html)
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && "$build" =~ ^[0-9]+$ ]] || { echo "Invalid Windows version" >&2; exit 1; }
go run ./resources "$version" "$build"
go test ./...
export GOOS=windows GOARCH=amd64 CGO_ENABLED=0
go vet -tags production ./...
go build -trimpath -tags production -ldflags="-s -w -H windowsgui" -o dist/Chop.exe .
{
  cat ui/lucide-license.txt
  cat ui/ocr/NOTICE ui/ocr/LICENSE
  go list -deps -tags production -f '{{if .Module}}{{if not .Module.Main}}{{.Module.Path}} {{.Module.Version}} {{.Module.Dir}}{{end}}{{end}}' . | sort -u |
    while read -r mod version dir; do
      printf '\n\n%s %s\n' "$mod" "$version"
      for license in LICENSE LICENSE.md LICENSE.txt LICENSE-MIT LICENSE-MIT.txt COPYING; do
        if [ -f "$dir/$license" ]; then cat "$dir/$license"; break; fi
      done
    done
} > dist/THIRD-PARTY.txt
makensis -V2 "-DVERSION=$version" "-DBUILD=$build" setup.nsi
(
  cd dist
  portable="Chop-$version-Windows-x64-Portable.zip"
  setup="Chop-$version-Windows-x64-Setup.exe"
  zip -q -X -j -FS "$portable" Chop.exe LICENSE.txt THIRD-PARTY.txt ../HUONG-DAN.txt
  if command -v sha256sum >/dev/null; then
    sha256sum "$setup" "$portable" Chop.exe > SHA256SUMS.txt
  else
    shasum -a 256 "$setup" "$portable" Chop.exe > SHA256SUMS.txt
  fi
)
