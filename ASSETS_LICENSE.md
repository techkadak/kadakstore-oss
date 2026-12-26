# Assets License / Provenance

## Winter Frozen art (`app/assets/images/winter/`, v3.11.0)

Saari winter art **AI-generated** hai (Tech Kadak ke liye khaas banayi
gayi, 2026-12-26) — koi dusra brand, logo, icon ya text inme nahi hai.
Original generated files ko resize/compress karke WebP mein bundle
kiya gaya hai:

| File | Size | Source (generated) | Use |
|---|---|---|---|
| `frost_texture.webp` | 512×512 | Seamless frost texture overlay (generated `0eda7d4f`) | Frozen card/nav frost layer |
| `ice_cracks.webp` | 512×512 | Cracked blue ice texture (generated `a61df2dd`) | Ice Block cracks / Ice Raised nav |
| `winter_bg.webp` | 720×1280 | Winter night aurora background (generated `5def82c3`) | Winter background scene |
| `icicle_strip.webp` | 640×225 | Row of icicles on black (generated `d98f744e`), black se alpha nikala | Winter nav icicles |

Reference UI images (design mood ke liye) app mein asset ki tarah
nahi lagi hain — sirf in chaar generated texture/background files ka
istemal hua hai.

## Winter opening sound (v3.12.0)

Intro winter sound (`intro_winter_frost.ogg`, base64-embedded in
`app/lib/features/splash_onboarding/intro_sound.dart`) **fully
procedural** hai — koi sample, sample library ya AI music nahi.
Offline generator script `tools/generate_winter_intro_sound.py`
(Python + numpy, seed `20261226`, 2026-12-26) frost crackle
(granular band-passed noise bursts), ice chime (inharmonic sine
partials 1 / 2.76 / 5.4 / 8.93) aur resolve tail synthesise karke
2.4s OGG Vorbis mono 44.1kHz render karta hai (18,145 bytes, peak
-6.0 dBFS, ffmpeg volumedetect se measured). Script dobara chalane
par wahi sound banti hai. Frost-fern/crystal/sparkle opening art
painter-drawn hai (seeded Dart code, `winter_opening.dart`) aur
logo app ka asal `kadakstore_logo.webp` hai — reference preview
image asset ki tarah istemal nahi hui.
