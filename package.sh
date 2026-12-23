#!/bin/bash
set -eu
cd "$(dirname "$0")"
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
work=$(mktemp -d)
mkdir "$work/root"
ditto Chop.app "$work/root/Chop.app"
codesign --verify --strict "$work/root/Chop.app"
pkgbuild --analyze --root "$work/root" "$work/components.plist"
plutil -replace 0.BundleIsRelocatable -bool NO "$work/components.plist"
pkg="Chop-$version-macOS.pkg"
pkgbuild --root "$work/root" --component-plist "$work/components.plist" \
  --install-location /Applications --identifier vn.mrtommy.chop.pkg --version "$version" "$pkg"
pkgutil --expand-full "$pkg" "$work/check"
codesign --verify --strict "$work/check/Payload/Chop.app"
cmp Chop.app/Contents/MacOS/Chop "$work/check/Payload/Chop.app/Contents/MacOS/Chop"
ditto -c -k --keepParent Chop.app Chop-macOS.zip
unzip -tq Chop-macOS.zip
