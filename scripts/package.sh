#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export MACOSX_DEPLOYMENT_TARGET=14.0
[[ -f .build/engine/src/libwhisper.a ]] || bash scripts/engine.sh
bash scripts/worker.sh
npm run tauri -- build --bundles app
app="${CARGO_TARGET_DIR:-src-tauri/target}/release/bundle/macos/VOX.app"
cp .build/vox-asr "$app/Contents/MacOS/vox-asr"
python3 scripts/notices.py
cp .build/Open-source-notices.txt "$app/Contents/Resources/"
codesign --force --sign - "$app/Contents/MacOS/vox-asr"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
ditto -c -k --keepParent "$app" .build/VOX-macOS.zip
