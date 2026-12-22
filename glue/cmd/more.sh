#!/usr/bin/env bash
echo "More commands you can send:"
for f in glue/cmd/*.sh; do b=$(basename "$f" .sh); echo "/$b"; done | paste -sd' ' -
