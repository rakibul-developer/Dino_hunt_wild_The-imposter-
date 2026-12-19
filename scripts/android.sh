#!/usr/bin/env bash
# Build the arm64 test app. Configure Godot Android export before running.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
sdk=${ANDROID_HOME:?Set ANDROID_HOME}
tools="$sdk/build-tools/${BUILD_TOOLS_VERSION:-36.1.0}"
jar="$sdk/platforms/android-36/android.jar"
out="$root/build"
mkdir -p "$out"/{classes,dex}
python3 scripts/grid.py
javac --release 8 -cp "$jar" -d "$out/classes" android/dino/*.java
"$tools/d8" --lib "$jar" --min-api 24 --output "$out/dex" "$out/classes/dino/"*.class
cp "$out/dex/classes.dex" "$out/classes2.dex"
godot --headless --path godot --import
godot --headless --path godot --export-release Android "$out/raw.apk"
if unzip -Z1 "$out/raw.apk" | grep -Fx classes2.dex; then
  echo 'Template contains classes2.dex. Choose a free dex index.' >&2
  exit 1
fi
zip -q -0 -j "$out/raw.apk" "$out/classes2.dex"
"$tools/zipalign" -f -P 16 4 "$out/raw.apk" "$out/unsigned.apk"
if [[ -z "${KEYSTORE:-}" ]]; then
  echo "Unsigned build at $out/unsigned.apk. Set KEYSTORE to sign."
  exit 0
fi
"$tools/apksigner" sign --ks "$KEYSTORE" --out "$out/DinoHunt.apk" "$out/unsigned.apk"
"$tools/apksigner" verify --verbose "$out/DinoHunt.apk"
"$tools/zipalign" -c -P 16 4 "$out/DinoHunt.apk"
