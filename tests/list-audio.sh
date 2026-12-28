#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode="${3:-list}"
if [[ "$mode" == chat* ]]; then editor=ChatEditor; else editor=Editor; fi
swiftc -parse-as-library "tests/$editor.swift" -o ".build/$editor"
swiftc tests/SpeechFixture.swift -o .build/speechFixture
swiftc native/{Capture,Shortcut,Insertion,Stream,SpokenList,Recognizer,HUD,Writing,Preferences,Models,RomanText}.swift tests/SpokenAudio.swift -o .build/spokenAudio
".build/$editor" "$mode" &
pid=$!
sleep 1
.build/speechFixture "$mode" | ffmpeg -loglevel error -f f32le -ar 22050 -i pipe:0 -ar 16000 -f f32le pipe:1 | .build/spokenAudio "$1" "${2:-.build/vox-asr}" "$pid" "$mode"
wait "$pid"
