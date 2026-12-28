#!/bin/bash
set -eu
swiftc -parse-as-library tests/Editor.swift -o .build/editor
swiftc native/{Capture,Shortcut,Insertion}.swift tests/InsertTest.swift -o .build/insert
for mode in multi single select; do
 .build/editor "$mode" &
 pid=$!
 sleep 1
 .build/insert "$pid" "$mode"
 wait "$pid"
done
