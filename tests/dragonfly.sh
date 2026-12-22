#!/usr/bin/env bash
set -e
mkdir -p out
node glue/dragonfly.js out/t_df 64 2 calm 1 0
head -c 8 out/t_df.png | od -An -tx1 | grep -q "89 50 4e 47"
echo "dragonfly render ok"
