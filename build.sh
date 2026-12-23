#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build dist
temp=$(mktemp -d "$PWD/build/release.XXXXXX")
trap 'rm -r "$temp"' EXIT
app="$temp/homerea.app"
mkdir -p "$app/Contents/"{MacOS,Resources}
cp Resources/Info.plist "$app/Contents/"
cp Resources/homerea.icns "$app/Contents/Resources/"
plutil -lint "$app/Contents/Info.plist"
for arch in arm64 x86_64; do
    xcrun swiftc -swift-version 5 -O -target "$arch-apple-macos13.0" Sources/*.swift -o "$temp/$arch"
done
bin="$app/Contents/MacOS/homerea"
xcrun lipo -create "$temp/arm64" "$temp/x86_64" -output "$bin"
identity="${SIGNING_IDENTITY:-$(git config --local --get homerea.signingIdentity 2>/dev/null || true)}"
codesign --force --timestamp=none --sign "${identity:--}" "$app"
codesign --verify --strict "$app"
"$bin" --test
ditto -c -k --keepParent --norsrc "$app" "$temp/homerea-macOS.zip"
mv "$temp/homerea-macOS.zip" dist/
ditto "$app" build/homerea.app
(cd dist && shasum -a 256 homerea-macOS.zip > SHA256SUMS)
echo 'Ready: build/homerea.app and dist/homerea-macOS.zip'
