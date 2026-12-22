#!/usr/bin/env bash
# /face  draws Glyphwake now. /face <mood> picks a mood: calm happy sleepy stormy rainy lonely
touch state/want_pet
m=$(printf '%s' "${1:-}" | tr 'A-Z' 'a-z')
case "$m" in calm|happy|sleepy|stormy|rainy|lonely) echo "$m" > state/mood_force ;; esac
echo "🐉 Glyphwake is being painted. The picture and a little flying clip arrive with the next heartbeat (within 30 minutes)."
