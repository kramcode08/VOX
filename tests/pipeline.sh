#!/bin/bash
set -eu
swiftc -parse-as-library tests/Editor.swift -o .build/editor
swiftc native/{Capture,Shortcut,Insertion,Stream,Recognizer,HUD}.swift tests/Pipeline.swift -o .build/pipeline
.build/editor pipeline &
pid=$!
sleep 1
.build/pipeline "$1" "${2:-.build/vox-asr}" "$pid"
wait "$pid"
