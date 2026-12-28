#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
cd .build
version=1.9.5
if [[ ! -f whisper.tar.gz ]]; then
  curl -fLSs "https://codeload.github.com/ggml-org/whisper.cpp/tar.gz/refs/tags/v$version" -o whisper.tar.gz
fi
echo 'ff1a9053feb509ff9d7729703355541ae9690073a6b1c40eb692c962e0dc1720  whisper.tar.gz' | shasum -c -
src="whisper.cpp-$version"
[[ -d "$src" ]] || tar -xf whisper.tar.gz
cmake -S "$src" -B engine -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_DEPLOYMENT_TARGET=14.0 -DBUILD_SHARED_LIBS=OFF -DGGML_METAL_EMBED_LIBRARY=ON -DGGML_NATIVE=OFF -DGGML_OPENMP=OFF -DWHISPER_BUILD_EXAMPLES=OFF -DWHISPER_BUILD_TESTS=OFF -DGGML_CCACHE=OFF
cmake --build engine --target whisper --parallel 6
