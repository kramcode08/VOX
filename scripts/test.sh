#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
model="${1:?Pass a path to a verified multilingual ggml-large-v3-turbo-q8_0.bin}"
swiftc -typecheck native/*.swift
swiftc native/{Capture,Shortcut,Insertion}.swift tests/LineBreak.swift -o .build/lineBreak
.build/lineBreak
swiftc native/HUD.swift tests/Bar.swift -o .build/bar
.build/bar
swiftc native/HUD.swift tests/Drag.swift -o .build/drag
.build/drag
swiftc native/Shortcut.swift tests/Keys.swift -o .build/keys
.build/keys
swiftc native/{Writing,Models,Shortcut,Preferences,RomanText}.swift tests/Styles.swift -o .build/styles
.build/styles
swiftc native/{Capture,Models,Stream,SpokenList,Recognizer}.swift tests/Privacy.swift -o .build/privacy
.build/privacy "$model"
python3 tests/benchmark.py "$model"
for test in Lists Boundaries StreamTest; do
 swiftc native/{Capture,Stream,SpokenList,Recognizer}.swift "tests/$test.swift" -o ".build/$test"
 ".build/$test" "$model"
done
