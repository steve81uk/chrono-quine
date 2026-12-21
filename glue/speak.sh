#!/usr/bin/env bash
set -uo pipefail
in="$1"; out="$2"
[ -x ./piper-cache/piper/piper ] || { echo "piper missing"; exit 0; }
head -c 600 "$in" | ./piper-cache/piper/piper --model "piper-cache/${VOICE}.onnx" --output_file out/voice.wav >/dev/null 2>&1 || exit 0
ffmpeg -loglevel error -y -i out/voice.wav -c:a libopus -b:a 32k "$out" || true
