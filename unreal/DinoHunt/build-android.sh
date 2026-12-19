#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
engine="${UE_ROOT:?Set UE_ROOT to the UE 5.6 installation}/Engine"
project="$PWD/DinoHunt.uproject"
signer="${ANDROID_HOME:?Set ANDROID_HOME}/build-tools/35.0.1/apksigner"
for tool in "$engine/Build/BatchFiles/Linux/Build.sh" "$engine/Binaries/Linux/UnrealEditor" "$engine/Build/BatchFiles/RunUAT.sh" "$signer" "${JAVA_HOME:?Set JAVA_HOME}/bin/javac"; do
  [[ -x "$tool" ]] || { echo "Missing executable $tool" >&2; exit 1; }
done
for tree in flora2 flora3; do
  [[ -s "Import/$tree.png" || -s "../../godot/art/$tree.png" ]] || { echo "Missing $tree.png" >&2; exit 1; }
done
"$engine/Build/BatchFiles/Linux/Build.sh" DinoHuntEditor Linux Development -Project="$project"
"$engine/Binaries/Linux/UnrealEditor" "$project" -unattended -nosplash -nullrhi -ExecutePythonScript="$PWD/Import/setup.py"
for asset in Hide Trees Ferns Earth Import/*.wav; do
  name=$(basename "$asset" .wav)
  [[ -s "Content/Generated/$name.uasset" ]] || { echo "Missing $name" >&2; exit 1; }
done
mkdir -p Saved
out=$(mktemp -d "$PWD/Saved/Android-XXXXXXXX")
"$engine/Build/BatchFiles/RunUAT.sh" BuildCookRun -project="$project" -nop4 -unattended \
  -platform=Android -cookflavor=ASTC -clientconfig=Development -map=/Engine/Maps/Entry \
  -build -cook -stage -pak -package -archive -archivedirectory="$out"
mapfile -t files < <(find "$out" -name '*.apk')
[[ ${#files[@]} == 1 ]] || { echo "Expected one APK under $out" >&2; exit 1; }
"$signer" verify --verbose --print-certs "${files[0]}"
echo "${files[0]}"
