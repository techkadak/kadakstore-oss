<div align="center">

<img src="assets/banner.svg" alt="TECH KADAK — KadakStore OSS, open-source Android app store" width="100%" />

# KADAKSTORE OSS

### DISCOVER · VERIFY · INSTALL · MASTER

**A free, open-source Android app store by [TECH KADAK](https://techkadak.co.in/) — verified open-source apps direct from GitHub, 28 full-UI themes, a built-in browser, and in-app updates. Tech in Hinglish, made for everyone.**

[![Latest Release](https://img.shields.io/github/v/release/techkadak/kadakstore-oss?style=for-the-badge&logo=github&logoColor=9DFF00&label=Latest&color=9DFF00&labelColor=0B100E)](https://github.com/techkadak/kadakstore-oss/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/techkadak/kadakstore-oss/total?style=for-the-badge&logo=android&logoColor=9DFF00&color=9DFF00&labelColor=0B100E)](https://github.com/techkadak/kadakstore-oss/releases)
[![Stars](https://img.shields.io/github/stars/techkadak/kadakstore-oss?style=for-the-badge&logo=github&logoColor=9DFF00&color=9DFF00&labelColor=0B100E)](https://github.com/techkadak/kadakstore-oss/stargazers)
[![Forks](https://img.shields.io/github/forks/techkadak/kadakstore-oss?style=for-the-badge&logo=github&logoColor=9DFF00&color=9DFF00&labelColor=0B100E)](https://github.com/techkadak/kadakstore-oss/forks)
[![Issues](https://img.shields.io/github/issues/techkadak/kadakstore-oss?style=for-the-badge&logo=github&logoColor=9DFF00&color=9DFF00&labelColor=0B100E)](https://github.com/techkadak/kadakstore-oss/issues)
[![Pull Requests](https://img.shields.io/github/issues-pr/techkadak/kadakstore-oss?style=for-the-badge&logo=github&logoColor=9DFF00&color=9DFF00&labelColor=0B100E)](https://github.com/techkadak/kadakstore-oss/pulls)
[![License: MIT](https://img.shields.io/github/license/techkadak/kadakstore-oss?style=for-the-badge&logoColor=9DFF00&color=9DFF00&labelColor=0B100E)](LICENSE)
[![Android](https://img.shields.io/badge/Android-APK-9DFF00?style=for-the-badge&logo=android&logoColor=0B100E&labelColor=0B100E)](https://github.com/techkadak/kadakstore-oss/releases/latest)
[![Flutter](https://img.shields.io/badge/Flutter-Dart-9DFF00?style=for-the-badge&logo=flutter&logoColor=0B100E&labelColor=0B100E)](app/pubspec.yaml)
[![Flutter CI](https://github.com/techkadak/kadakstore-oss/actions/workflows/flutter-ci.yml/badge.svg)](https://github.com/techkadak/kadakstore-oss/actions/workflows/flutter-ci.yml)

[![Download Latest APK](https://img.shields.io/badge/Download-Latest_Signed_APK-9DFF00?style=for-the-badge&logo=android&logoColor=0B100E&labelColor=0B100E)](https://github.com/techkadak/kadakstore-oss/releases/latest)
[![Instagram @techkadak](https://img.shields.io/badge/Instagram-%40techkadak-9DFF00?style=for-the-badge&logo=instagram&logoColor=0B100E&labelColor=0B100E)](https://www.instagram.com/techkadak)
[![Telegram @techkadak](https://img.shields.io/badge/Telegram-%40techkadak-9DFF00?style=for-the-badge&logo=telegram&logoColor=0B100E&labelColor=0B100E)](https://t.me/techkadak)
[![Website techkadak.co.in](https://img.shields.io/badge/Website-techkadak.co.in-9DFF00?style=for-the-badge&logo=googlechrome&logoColor=0B100E&labelColor=0B100E)](https://techkadak.co.in/)

**[Overview](#overview) · [Features](#key-features) · [Gallery](#gallery) · [Install](#installation) · [Build](#build-from-source) · [Architecture](#architecture) · [Roadmap](#roadmap) · [Contributing](#contributing) · [Community](#community--support)**

</div>

---

## Overview

Unlike closed APK mirrors or ad-injected catalogs, **KadakStore OSS** (`com.techkadak.kadakstore`) pulls real open-source Android apps directly from their official GitHub releases, verifies every APK before install, and wraps it all in a fast, deeply customizable interface.

| Guarantee | How it works |
| :--- | :--- |
| **No fake apps or mock links** | Catalog entries come from official GitHub releases and a curated open-source repo list ([`catalog/`](catalog/)), with a bundled offline snapshot. |
| **Verified before install** | Native Kotlin inspection computes SHA-256, checks signing certificates and permissions, and flags signature conflicts before Android's installer opens. |
| **System-mediated installs only** | Every install and self-update goes through Android's official package installer confirmation — never silent installs. |
| **Same-key in-app updates** | New KadakStore versions arrive inside the app, signed with the same authorised key, so existing users update in place. |
| **Privacy-respecting tools** | The cleaner uses official Android media APIs with user-confirmed deletion; the browser blocks known ad/tracker domains. |

## Key Features

| | Feature | What you get |
| :---: | :--- | :--- |
| 🛍️ | **Discover & Search** | Curated open-source apps, categories, voice search, and a replacement finder for popular closed apps. |
| 🌐 | **Miku Browser** | Full in-app browser: tabs, private mode, bookmarks, history, downloads, ad/tracker blocking, reader mode, desktop mode. |
| 🎨 | **28 Full-UI Themes** | Theme Studio presets restyle the whole app — colours, cards, navigation, fonts, shapes — including liquid-glass and Noor Ramadan Gold. |
| 🫧 | **Liquid-Glass Home** | Glassy translucent surfaces with specular highlights, tuned to stay fast on budget phones. |
| 👆 | **Hold-Drag Navigation** | Auto-adjust pill nav: hold and slide, the droplet follows your finger, release to select. Landscape becomes a side rail. |
| 🎬 | **K Morph Intro** | Kinetic app-opening animation with sound, rendered natively in Flutter (tap to skip, can be turned off). |
| ⬇️ | **Download Manager** | Pause/resume, speed and ETA, categories, retry, and pre-install verification. |
| 🧹 | **Cleaner** | Storage analysis, duplicate and large-file finder, user-confirmed cleanup. |
| 🔥 | **Daily Streak** | Gamified bilingual tech learning with mascot, chests, badges, and sound effects. |
| ⚡ | **Performance Modes** | Auto / High Quality / Balanced / Maximum Performance — pick what suits your phone. |
| 📱 | **Responsive Everywhere** | Intelligent layout engine for small phones, large screens, landscape, and split-screen; icons never disappear on rotation. |
| 🔄 | **In-App Updates** | Stylish Hinglish update pop-up listing exactly what is new in every release. |

## Gallery

> Promotional artwork from the project's existing design assets, framed for the repository — not raw device screenshots. Install the app to see the real, live UI.

<div align="center">
<img src="docs/assets/features-bento.jpg" alt="KadakStore feature pillars" width="49%" />
<img src="docs/assets/themes-studio-showcase.jpg" alt="Theme Studio showcase" width="49%" />
<img src="docs/assets/streak-cleaner-audio.jpg" alt="Cleaner, streak and audio" width="49%" />
<img src="docs/assets/developer-footer.jpg" alt="TECH KADAK developer artwork" width="49%" />
</div>

## Technology Stack

| Layer | Technology |
| :--- | :--- |
| App | Flutter · Dart · Riverpod · go_router |
| Native Android | Kotlin bridges (APK inspection, cleaner, installer) |
| Browser | Android System WebView via `flutter_inappwebview` |
| Storage | SQLite (`sqflite`) · SharedPreferences · secure storage |
| Backend | Node.js discovery service ([`backend/`](backend/)) |
| Cloud | Firebase Auth · Firestore · Cloud Messaging ([`firebase/`](firebase/)) |
| Catalog | GitHub Releases API · curated JSON ([`catalog/`](catalog/)) |
| CI / Release | GitHub Actions — analyze, test, signed APK release |

## Architecture

<div align="center">
<img src="assets/architecture.svg" alt="KadakStore architecture diagram" width="100%" />
</div>

The Flutter app talks to the catalog and backend for discovery, uses Kotlin bridges for anything Android must verify or confirm, and syncs user data through Firebase when signed in. Full details: [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

## Installation

1. Open the [**latest release**](https://github.com/techkadak/kadakstore-oss/releases/latest).
2. Download `KadakStore-OSS-vX.Y.Z.apk` (and optionally its `.sha256` checksum).
3. Open the APK and allow installs from your browser/file manager when Android asks.
4. Confirm in Android's installer. Done — future updates arrive **inside the app**.

## Build From Source

Prerequisites: Flutter (stable), Android SDK, and a JDK supported by the project's Android Gradle Plugin.

```bash
git clone https://github.com/techkadak/kadakstore-oss.git
cd kadakstore-oss/app
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

Backend (optional, for discovery service development):

```bash
cd backend
pnpm install
pnpm test
```

Release builds are signed in CI from repository secrets and published by the
[Release workflow](.github/workflows/release.yml); see
[`docs/SIGNING_AND_RELEASES.md`](docs/SIGNING_AND_RELEASES.md). Never commit a keystore or signing secret.

## Configuration

- **App settings** live in-app: Theme Studio, performance mode, intro animation, navigation labels, browser search engine, and privacy toggles.
- **Backend** configuration is documented in [`backend/.env.example`](backend/.env.example) — copy it to `.env` locally; never commit real secrets.
- **Firebase** rules and functions live in [`firebase/`](firebase/); deployment notes are in [`docs/BACKEND_DEPLOYMENT.md`](docs/BACKEND_DEPLOYMENT.md).

## Project Structure

```text
kadakstore-oss/
├── app/                  # Flutter app (Dart + Kotlin bridges)
│   ├── lib/core/         # theme, router, responsive engine, widgets
│   ├── lib/features/     # discover, browser, cleaner, streak, settings…
│   └── android/          # native Android project
├── backend/              # Node.js discovery service
├── catalog/              # curated repos, categories, daily radar data
├── firebase/             # Firestore rules + Cloud Functions
├── docs/                 # architecture, signing, deployment docs
├── assets/               # repository banner, social preview, diagrams
├── screenshots/          # gallery artwork
├── scripts/              # catalog generation + keystore helpers
└── .github/              # CI, release workflow, issue/PR templates
```

## Roadmap

- [x] 28 full-UI themes with whole-app apply
- [x] Miku Browser with tabs, private mode, and ad/tracker blocking
- [x] Liquid-glass home + hold-drag navigation
- [x] Responsive engine, landscape rail, performance modes
- [ ] Richer browser storage (SQLite-backed history/bookmarks)
- [ ] More curated open-source apps and categories
- [ ] Community theme submissions

## Upcoming Features

Ideas are tracked openly in [Issues](https://github.com/techkadak/kadakstore-oss/issues) — star the repo and follow [@techkadak](https://www.instagram.com/techkadak) to see what ships next. Nothing here is promised until it lands in a signed release.

## Contributing

Contributions are welcome — code, catalog entries, docs, and design.

1. Read [`CONTRIBUTING.md`](CONTRIBUTING.md) and the [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md).
2. Fork, branch (`feat/...` or `fix/...`), and keep changes focused.
3. Run `flutter analyze && flutter test` in `app/` (and backend tests if touched).
4. Never add fake apps, mock APK links, hidden telemetry, or secrets.
5. Open a pull request using the template and describe your test results.

Found a security issue? Please follow [`SECURITY.md`](SECURITY.md) instead of posting details publicly.

## License

Released under the [MIT License](LICENSE) © 2026 TechKadak (KadakStore OSS Contributors).

## Credits & Acknowledgements

- **Creator:** Rohit (Aaku) — [TECH KADAK](https://www.instagram.com/techkadak), tech in simple Hinglish.
- **Open-source community:** every app developer whose verified releases power the catalog.
- **Built with:** Flutter, Kotlin, Firebase, Node.js, and GitHub Actions.

## Community & Support

<div align="center">

[![Instagram](https://img.shields.io/badge/Instagram-%40techkadak-9DFF00?style=for-the-badge&logo=instagram&logoColor=0B100E&labelColor=0B100E)](https://www.instagram.com/techkadak)
[![Telegram](https://img.shields.io/badge/Telegram-%40techkadak-9DFF00?style=for-the-badge&logo=telegram&logoColor=0B100E&labelColor=0B100E)](https://t.me/techkadak)
[![Issues](https://img.shields.io/badge/GitHub-Issues-9DFF00?style=for-the-badge&logo=github&logoColor=0B100E&labelColor=0B100E)](https://github.com/techkadak/kadakstore-oss/issues)

**TECH KADAK · Discover · Verify · Install · Master**

*Free AI tools, apps, and tech hacks in simple Hinglish — follow [@techkadak](https://www.instagram.com/techkadak).*

</div>
