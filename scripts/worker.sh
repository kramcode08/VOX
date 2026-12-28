#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
src=.build/whisper.cpp-1.9.5
clang++ -mmacosx-version-min=14.0 -std=c++17 -O3 -I"$src/include" -I"$src/ggml/include" native/worker.cpp $(find .build/engine -name 'lib*.a') -framework Metal -framework Accelerate -framework Foundation -framework MetalKit -o .build/vox-asr
