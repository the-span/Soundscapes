#!/bin/zsh
set -euo pipefail
umask 022
cd "${0:A:h}"
out="${1:-build}"
mkdir -p "$out"
out="${out:A}"
app="$out/Soundscapes.app"
[[ ! -e "$app" && ! -L "$app" ]] || { echo 'Choose an empty output directory.' >&2; exit 1; }
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
contents="$app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources" "$scratch/Soundscapes.iconset"
cp Info.plist "$contents/"
cp LICENSE "$contents/Resources/LICENSE.txt"
cp Assets/{river,wind,bell,rain,fire,pages,pencil,clock,keys,birds,dock,night}.wav Assets/Plate{1,2}.png "$contents/Resources"
mkdir "$contents/Resources/Seasons"
for plate in Assets/Seasons/P{1,2}S{0,1,2,3}T{0,1,2,3}.png; do
  cp "$plate" "$contents/Resources/Seasons/"
done
export MACOSX_DEPLOYMENT_TARGET=14.0
xcrun clang -std=c11 -O3 -Wall -Werror -c Sources/Mixer.c -o "$scratch/Mixer.o"
xcrun swiftc -swift-version 5 -O Sources/*.swift -import-objc-header Sources/Mixer.h "$scratch/Mixer.o" -o "$contents/MacOS/SpanCommonsAudio"
xcrun swift Tools/Icon.swift "$scratch/Soundscapes.iconset"
iconutil -c icns -o "$contents/Resources/Soundscapes.icns" "$scratch/Soundscapes.iconset"
signer="$HOME/projects/life/outputs/Signing/The Span/sign.py"
if [[ -f "$signer" ]]; then
  /usr/bin/python3 -IB "$signer" sign "$app"
  /usr/bin/python3 -IB "$signer" verify "$app"
else
  [[ -n "${SIGNING_IDENTITY:-}" && "$SIGNING_IDENTITY" != "-" ]] || { echo 'Set SIGNING_IDENTITY to your own signing identity.' >&2; exit 1; }
  /usr/bin/codesign --force --timestamp=none --sign "$SIGNING_IDENTITY" "$app"
fi
/usr/bin/codesign --verify --deep --strict "$app"
echo "$app"
