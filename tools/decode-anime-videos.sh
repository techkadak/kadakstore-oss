#!/usr/bin/env bash
# Anime theme videos repo mein base64 hisso mein rakhi hain (snapshot push
# sirf text leta hai). Build se pehle asal MP4 wapas banao — byte-ba-byte
# wahi video, koi compress/resize nahi.
set -euo pipefail
cd "$(dirname "$0")/../app"
mkdir -p assets/videos/anime_themes
for part in assets/videos/anime_themes_b64/*.part01; do
  base="$(basename "$part" .part01)"   # jaise jujutsu_gojo.mp4.b64
  out="assets/videos/anime_themes/${base%.b64}"
  cat assets/videos/anime_themes_b64/"$base".part* | base64 --decode > "$out"
  echo "$out $(stat -c%s "$out") bytes"
done
