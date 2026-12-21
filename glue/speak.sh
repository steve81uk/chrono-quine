#!/usr/bin/env bash
set -uo pipefail
in="$1"; out="$2"
[ -x ./piper-cache/piper/piper ] || { echo "piper missing"; exit 0; }
grep -E '^(Glyphwake|last glyph|you said|cipher:|hyp )' "$in" | head -c 500 > out/_say.txt
[ -s out/_say.txt ] || exit 0
./piper-cache/piper/piper --model "piper-cache/${VOICE}.onnx" --output_file out/voice.wav < out/_say.txt > /dev/null 2> out/piper.log || { echo "piper failed:"; tail -n 5 out/piper.log; exit 0; }
ffmpeg -loglevel error -y -i out/voice.wav -c:a libopus -b:a 32k "$out" || true
exit 0
