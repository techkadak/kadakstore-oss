#!/usr/bin/env bash
# KadakStore OSS v3.14.0 — New Year celebration track mix.
#
# Rohit ke bheje hue teen sounds (2026-12-28, repo mein nahi hain,
# sirf unki machine par hain — isliye ye script unhi paths se
# chalti hai):
#   1. ny-11_firework_boom_2_n5um.mp3  (3.5s, firework boom)
#   2. ny-12_firework_whistle_boom_3_cl0z.mp3 (4s, whistle+boom)
#   3. ny-voice-happy-new-year_0_022g.mp3 (1.88s, "Happy New Year")
#   4. ny-voice-naya-saal_1_8j75.mp3      (2.36s, dusri voice)
# Dono firework sounds bari-bari bajte hain: boom, whistle, boom,
# whistle finale.
#
# Native player ek samay par ek hi file bajata hai, isliye sab ek
# 9.5s track mein mix hai: patakhe bed ki tarah neeche (ducked),
# pehle Happy New Year voice, phir dusri voice, aakhir mein finale
# boom. Output OGG Vorbis mono 44.1kHz + base64 Dart literals,
# jo app/lib/core/widgets/new_year_sound.dart mein embed hain
# (repo text-only push hai, binary nahi jaata).
set -euo pipefail

BOOM="${1:-$HOME/workspace/user/files/ny-11_firework_boom_2_n5um.mp3}"
VOICE1="${2:-$HOME/workspace/user/files/ny-voice-happy-new-year_0_022g.mp3}"
VOICE2="${3:-$HOME/workspace/user/files/ny-voice-naya-saal_1_8j75.mp3}"
WHISTLE="${4:-$HOME/workspace/user/files/ny-12_firework_whistle_boom_3_cl0z.mp3}"
OUT_DIR="${5:-.}"

ffmpeg -y -v error \
  -i "$BOOM" -i "$VOICE1" -i "$VOICE2" -i "$WHISTLE" \
  -filter_complex "\
[0:a]aresample=44100,pan=mono|c0=0.5*c0+0.5*c1,volume=0.85[boom0];\
[3:a]aresample=44100,pan=mono|c0=0.5*c0+0.5*c1,volume=0.45,adelay=2300[whistle1];\
[0:a]aresample=44100,pan=mono|c0=0.5*c0+0.5*c1,volume=0.72,adelay=4700[boom2];\
[3:a]aresample=44100,pan=mono|c0=0.5*c0+0.5*c1,volume=0.5,adelay=6800[whistle2];\
[1:a]aresample=44100,pan=mono|c0=0.5*c0+0.5*c1,volume=1.2,adelay=700[v1];\
[2:a]aresample=44100,pan=mono|c0=0.5*c0+0.5*c1,volume=1.35,adelay=2950[v2];\
[boom0][whistle1][boom2][whistle2][v1][v2]amix=inputs=6:normalize=0,\
alimiter=limit=0.7,afade=t=out:st=8.9:d=0.6[mix]" \
  -map "[mix]" -t 9.5 -c:a libvorbis -q:a 3 \
  "$OUT_DIR/new_year_celebration.ogg"

python3 - "$OUT_DIR" <<'PYEOF'
import base64, os, sys
out = sys.argv[1]
data = open(os.path.join(out, "new_year_celebration.ogg"), "rb").read()
encoded = base64.b64encode(data).decode()
with open(os.path.join(out, "new_year_celebration_base64.txt"), "w") as f:
    for i in range(0, len(encoded), 76):
        f.write(f"      '{encoded[i:i+76]}'\n")
print(f"new_year_celebration.ogg {len(data)} bytes, base64 {len(encoded)} chars")
PYEOF
