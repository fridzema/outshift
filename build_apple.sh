#!/bin/sh
# Local development only. No account, upload, distribution signing or notarization.
set -eu
cd "$(dirname "$0")"
mkdir -p build/ios .godot/runtime artifacts
touch build/.gdignore
case "$(./run.sh --version)" in
  4.7.2.stable*) ;;
  *) echo "Use Godot 4.7.2 stable" >&2; exit 1 ;;
esac
archive=.godot/runtime/templates.tpz
if [ ! -f "$archive" ]; then
  curl -fLSs --retry 2 https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz -o "$archive.part"
  mv "$archive.part" "$archive"
fi
echo "f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011  $archive" | shasum -a 256 -c -
unzip -oq "$archive" templates/macos.zip templates/ios.zip -d .godot/runtime
run_export() {
  log="artifacts/$1.log"
  shift
  ./run.sh --headless "$@" >"$log" 2>&1 || { tail -30 "$log"; exit 1; }
  if grep 'ERROR:' "$log"; then exit 1; fi
}
run_export apple-import --import
run_export macos --export-debug macOS build/OUTSHIFT.app
codesign --verify --deep --strict build/OUTSHIFT.app
file build/OUTSHIFT.app/Contents/MacOS/OUTSHIFT
if [ "${1:-}" = macos ]; then exit 0; fi
project=build/ios/OUTSHIFT.xcodeproj
run_export ios --export-debug iOS "$project"
# The exporter inserts the inherited setting unquoted. Leave the team unset.
sed -i '' '/DevelopmentTeam = $(inherited);/d; /DEVELOPMENT_TEAM = $(inherited);/d' "$project/project.pbxproj"
plutil -lint "$project/project.pbxproj"
plist=build/ios/OUTSHIFT/OUTSHIFT-Info.plist
for name in NSMicrophoneUsageDescription NSCameraUsageDescription NSPhotoLibraryUsageDescription; do
  if [ -z "$(plutil -extract "$name" raw "$plist" 2>/dev/null || true)" ]; then
    plutil -remove "$name" "$plist" 2>/dev/null || true
  fi
done
xcodebuild -project "$project" -scheme OUTSHIFT -configuration Debug \
  -destination 'generic/platform=iOS' -derivedDataPath "$PWD/build/DerivedData" \
  CODE_SIGNING_ALLOWED=NO build >build/xcode.log 2>&1 || { tail -40 build/xcode.log; exit 1; }
grep 'BUILD SUCCEEDED' build/xcode.log
