#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p .build
brand="${BROWSER_APP:-Brave Browser}"
case "$brand" in "Brave Browser"|"Google Chrome") ;; *) exit 2 ;; esac
swiftc native/{Capture,Shortcut,Insertion}.swift tests/Browser.swift -o .build/browser
run_test() (
  profile=$(mktemp -d "$PWD/.build/browser.XXXXXXXX")
  cp tests/Browser.html "$profile/composer.html"
  page=$(python3 -c 'import pathlib,sys;print(pathlib.Path(sys.argv[1]).as_uri())' "$profile/composer.html")
  page_arg="--app=$page#$1"
  if [[ "$1" == tab ]]; then page_arg="$page#$1"; fi
  "/Applications/$brand.app/Contents/MacOS/$brand" --user-data-dir="$profile" \
    --no-first-run --no-default-browser-check --disable-sync --disable-extensions \
    --disable-background-networking "$page_arg" >"$profile/log" 2>&1 &
  pid=$!
  trap 'kill -TERM "$pid" 2>/dev/null || :; wait "$pid" || :; /usr/bin/trash "$profile"' EXIT
  sleep 3.1
  .build/browser "$pid" "$1"
)
if [[ $# == 0 ]]; then set -- rich paragraph plain selection password move; fi
for mode in "$@"; do run_test "$mode"; done
