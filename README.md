# KadakStore OSS

A futuristic, open-source Android App Store built with **Flutter** and backed by **Node.js + PostgreSQL + GitHub APIs**, designed to discover, verify, download, and update open-source Android apps straight from GitHub Releases.

## Highlights
- **Original Futuristic UI:** Animated orbital splash screen, 4-step onboarding, parallax Spotlight carousel, skeleton loading states, micro-interactions, and customizable bottom navigation (`Floating Glass`, `Capsule Dock`, `Neon Glow`, `Minimal`).
- **Dedicated Theme Studio (12 Built-in Themes):** Liquid Glass, Dark AMOLED, Light Minimal, Nothing OS Inspired, iOS-Inspired Glass, Cyberpunk, Neon Tech, Material You (Android 12+ dynamic colors), Midnight Purple, Aurora, Minimal Black & White, and Premium Dynamic — with customizable colors, card appearance, nav style, icon shape, animation intensity, corner radius, typography, and light/dark/system modes.
- **Daily GitHub Radar & Live App Updates:** Twice-daily automated GitHub Actions discovery (`catalog/daily-radar.json`) + live GitHub Search discovery pulls 10–15 fresh open-source Android releases every day across 9 categories, checks installed & bookmarked apps for new GitHub Releases, and notifies users with one-tap **Update All**. Zero fabricated apps or fake links.
- **Download Manager & Native APK Security:** Concurrent queue, real-time speed & ETA, HTTP Range pause/resume, cancel/retry, download history, native notifications, and Kotlin `ApkInspector` verifying SHA-256 checksums, declared permissions, and signing certificate conflicts before Android's system installer launches.
- **Advanced App Details & Search:** Screenshot gallery with pinch-to-zoom, inline video preview (when available), Markdown README, What's New, version history, instant search, search history, voice search, and multi-criteria filtering.
- **Online Backend + Auth + Cloud Sync:** Node.js Express + PostgreSQL REST API supporting Guest browse mode, Email/Password + GitHub OAuth login, cloud-synced favorites, collections, reviews, download history, Theme Studio sync, and an in-app Developer/Admin Console.
- **GitHub-Based In-App Self-Updater:** Automatically detects new signed releases on `techkadak/kadakstore-oss`, verifies SHA-256, and delegates to Google Play In-App Updates API when Play-distributed.

## Repository Structure
```text
kadakstore-oss/
├── app/         # Flutter Android client + native Kotlin platform channels
├── backend/     # Node.js Express + PostgreSQL API + Daily Discovery worker
├── catalog/     # Git-managed categories, curated repos, and discovery queries
├── docs/        # Architecture, Backend Deployment, and Signing/Release guides
├── scripts/     # Keystore setup helper
└── .github/     # CI/CD workflows, Release pipeline, Daily cron, Issue/PR templates
```

## Build & Run

### 1. Backend (`backend/`)
```bash
cd backend
cp .env.example .env
pnpm install
pnpm test       # Runs unit & API integration tests
pnpm migrate    # Applies PostgreSQL schema & category seeds
pnpm sync       # Runs GitHub discovery & curated catalog sync
pnpm start      # Starts REST API server
```
See [docs/BACKEND_DEPLOYMENT.md](docs/BACKEND_DEPLOYMENT.md) for Neon / Render / Railway deployment details.

### 2. Flutter Android App (`app/`)
```bash
cd app
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```
To build a signed release APK (preserving `com.techkadak.kadakstore` signing identity):
```bash
./scripts/generate_keystore.sh
cd app && flutter build apk --release
```
See [docs/SIGNING_AND_RELEASES.md](docs/SIGNING_AND_RELEASES.md) for GitHub Actions signing secrets.

## License
Released under the [MIT License](LICENSE).
