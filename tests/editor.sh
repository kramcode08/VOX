#!/bin/bash
set -eu
swiftc -parse-as-library tests/Editor.swift -o .build/editor
swiftc native/{Capture,Shortcut,Insertion}.swift tests/InsertTest.swift -o .build/insert
for mode in multi single select cancel move; do
 .build/editor "$mode" &
 pid=$!
 sleep 1
 .build/insert "$pid" "$mode"
 wait "$pid"
done
swiftc -parse-as-library tests/ChatEditor.swift -o .build/chatEditor
for mode in chatPlain chatDigits chat chatDelay chatBlur chatRefresh chatDismiss chatPartial chatBlocked; do
 .build/chatEditor "$mode" &
 pid=$!
 sleep 1.2
 .build/insert "$pid" "$mode"
 wait "$pid"
done
