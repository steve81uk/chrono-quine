#!/usr/bin/env bash
# /sky  sends tonight's Constellation drop now (Sky Song voice note + punched card)
if [ -z "${CONSTELLATION_URL:-}" ]; then echo "🌌 /sky needs the CONSTELLATION_URL repository variable (your published Constellation page)."; exit 0; fi
touch state/want_sky
echo "🌌 Fetching tonight's sky song and card. They arrive on the next run."
