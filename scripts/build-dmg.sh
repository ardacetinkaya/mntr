#!/bin/bash
# Build the same drag-to-Applications image locally and on GitHub Actions.
set -euo pipefail
cd "$(dirname "$0")/.."

version=${1:-}
if [[ $# -gt 1 || ( -n "$version" && ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ) ]]; then
    echo "Usage: $0 [major.minor.patch]" >&2
    exit 2
fi

work=$(mktemp -d "${TMPDIR:-/tmp}/mntr.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
buildArgs=(-project mntr.xcodeproj -scheme mntr -configuration Release
    -destination platform=macOS,arch=arm64 -derivedDataPath "$work/build")
if [[ -n "$version" ]]; then
    buildArgs+=("MARKETING_VERSION=$version" "CURRENT_PROJECT_VERSION=$version")
fi
xcodebuild "${buildArgs[@]}" -quiet build

app="$work/build/Build/Products/Release/mntr.app"
actual=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")
[[ "$actual" == "${version:-$actual}" ]]
lipo "$app/Contents/MacOS/mntr" -verify_arch arm64
codesign --verify --deep --strict "$app"

mkdir "$work/image"
ditto --noextattr --noqtn "$app" "$work/image/mntr.app"
ln -s /Applications "$work/image/Applications"
cp LICENSE "$work/image/LICENSE.txt"

file="mntr-$actual-arm64.dmg"
hdiutil create -quiet -volname mntr -srcfolder "$work/image" -fs HFS+ -format UDZO "$work/$file"
hdiutil verify -quiet "$work/$file"
mkdir -p dist
mv "$work/$file" "dist/$file"
(cd dist && shasum -a 256 "$file" > "$file.sha256")
echo "Created dist/$file and dist/$file.sha256"
