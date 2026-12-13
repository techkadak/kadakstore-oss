# KadakStore OSS — System Architecture (`v2.2.1`)

## Overview
**KadakStore OSS** (`com.techkadak.kadakstore`) is an Android-only, privacy-first **Open-Source App Store**, **Device Utility Suite**, and **Gamified Tech Learning Companion** built with **Flutter 3**, backed by native **Kotlin Android Platform Bridges**, **Firebase Auth / Firestore / Cloud Functions v2**, an optional **Node.js (Express) + PostgreSQL** API, and **GitHub Actions** automation.

---

## Architectural Layers

### 1. Flutter Client (`app/lib/`)

#### Core Foundations (`app/lib/core/`)
- **`animations/` (Global 120Hz Motion Engine):**
  - `kadak_motion_tokens.dart`: `KadakMotion`, `KadakSpringButton`, `KadakAnimatedProgressBar` (reduced-motion & intensity scaled).
  - `kadak_neon_border.dart`: `KadakNeonBorderCard` (`SweepGradient` rotating neon rim + bloom wrapped in `RepaintBoundary`).
  - `kadak_scroll_effects.dart`: `KadakScrollReveal`, `KadakPerspectiveRollItem`, `KadakDeckOverlapItem`, `KadakCarousel3D`, and `KadakSmartGridToggle`.
  - `kadak_wallet_stack.dart`: Interactive `KadakWalletStack` & `KadakWalletCardItem`.
  - `kadak_badge_unlock_fx.dart`: Rarity-aware `KadakBadgeShowcaseCard` + `KadakAnimatedRingProgress`.
- **`theme/` (Theme Studio Engine):**
  - `theme_models.dart`, `theme_presets.dart`, `kadak_theme.dart`: **27 full-UI presets** (`ThemePresetId`), `KadakDesignTokens`, Material You dynamic palette support, **5 bottom nav styles** (`Floating Glass Pill`, `Liquid Compact Pill` / `soRoyaPill`, `Capsule Dock`, `Neon Glow Bar`, `Minimal Sleek Bar`), **5 card appearances**, **4 spotlight motions** (`3D Rotating Cube`, `Cinema 3D Stack`, `Editorial Deck`, `Classic Parallax`), **4 page transitions**, **4 canvas background effects**, **12 download progress visualizers** (`DownloadAnimStyle`), custom shareable theme codes (`KADAKTHEME:...`), and global typography/radius/blur sliders.
- **`network/`:**
  - `github_api_service.dart`: Direct GitHub REST API client with ETag caching, rate-limit header tracking, GitHub Release APK & SHA-256 parsing, Fastlane/README media resolution, and bundled offline + jsDelivr CDN catalog fallback (`daily-radar.json`).
  - `backend_api_service.dart`: JWT access + rotating refresh client for custom Node.js deployments, cloud sync, reviews, and Developer/Admin APIs.
  - `firebase_service.dart`: Firebase Auth (Email/Password, Google OAuth, GitHub sign-in), Firestore sync, FCM token registration, and Cloud Functions calls.
- **`storage/`:**
  - `local_database.dart`: `sqflite` local persistence for app catalog cache, search history, download queue/history, guest favorites, APK rollback metadata, and Kira Cleaner history.
  - `settings_controller.dart`: `SharedPreferences` + `FlutterSecureStorage` state management.
- **`widgets/` & `services/`:**
  - `KadakGradientScaffold` (ambient aurora/glow orb drift), `KadakBottomNav` (sliding pill + expandable `ExpandableDockMenuOverlay` 3×3 quick-action grid), `LanShareSheet` (offline Wi-Fi P2P APK beam & QR server), `AppPosterSheet` (shareable app posters), `OrbitalBookmarksSheet`, `SocialPromoPopup` (3D flip Instagram/YouTube banners), and `kadak_power_features.dart` (Starter Packs, changelog summarizer, smart natural-language replacement search).

#### Feature Modules (`app/lib/features/`)
- **Storefront:** `splash_onboarding`, `discover` (90 verified apps across 9 categories), `search`, `app_details`, `downloads`, `pulse` (Release Notes Pulse Feed), `compare` (Side-by-Side Compare), `settings`, `theme_studio`, `self_update`, `auth`, `admin`.
- **Kira 3D Cleaner (`cleaner/`):** 12-screen workflow powered by `KadakCleanerMascot` (9 animated states), live scan stream, junk cleaner, exact (`SHA-256`) + similar (`dHash`) + blurry (`Laplacian`) photo finder, duplicate files, large files manager, storage analyzer, APK/empty-folder/old-download/screenshot/unused-media toolkits, SAF permissions manager, and cleanup history.
- **Tech Kadak Daily Streak & Audio (`streak/`):** 14-screen gamification suite featuring `KadakMascotWidget` (6 color variants, 15 animation states), 12 bilingual English/Hinglish learning & quiz categories, calendar, **11 Milestone Titles** (`1d`–`365d`), **16 Achievements**, **5-Rarity Treasure Chests**, Streak Freeze protection, XP Level `1`–`100` roadmap, notifications & sound settings (`/streak/sound`), and `StreakSoundManager` controlling **60 normalized `.ogg` Vorbis assets**.

---

### 2. Native Android Layer (`app/android/app/src/main/kotlin/com/techkadak/kadakstore/`)
MethodChannel `com.techkadak.kadakstore/platform` plus dedicated EventChannels and Android Broadcast/AppWidget components:
- `MainActivity.kt`: Registers platform channels (`platform`, `install_events`, `cleaner_events`) and routes calls to native bridges.
- `ApkInspector.kt`: Computes real SHA-256 digests, parses `PackageArchiveInfo` (`minSdk`, `targetSdk`, permissions, `isDebuggable`), extracts signing certificate SHA-256, checks signature conflicts against installed apps, detects bundled ABIs and embedded tracker SDK signatures.
- `ApkInstaller.kt`: Manages `REQUEST_INSTALL_PACKAGES`, `FileProvider` APK install intents, Split-APK (`.apks` / `.xapk`) `PackageInstaller` sessions, and package install event streams.
- `CleanerBridge.kt`: Real `MediaStore`, `StorageStatsManager`, Storage Access Framework (`ACTION_OPEN_DOCUMENT_TREE`), `dHash` image similarity, Laplacian blur scoring, thumbnail decoding, and Android 13–16 scoped `MediaStore.createDeleteRequest` execution.
- `StreakAudioEngine.kt`: Preloaded low-latency Android `SoundPool` for UI/Streak/Mascot/Reward SFX paired with `Media3 ExoPlayer` for optional BGM loops, Android `AudioFocus` management, silent-mode & telephony call awareness, and synchronized tactile haptics.
- `InstalledAppsBridge.kt`: Enumerates installed catalog packages and launches installed apps.
- `SelfUpdateBridge.kt`: Detects installer source (`com.android.vending` vs GitHub sideload) and integrates Google Play Core In-App Updates.
- `NotificationHelper.kt` & `StreakReminderReceiver.kt`: Native download progress/completion channels and `AlarmManager` daily/streak-at-risk reminder notifications.
- `KadakWidgetProvider.kt`: Android Home Screen AppWidget (`R.layout.kadak_widget`).
- `ShizukuBridge.kt`: Official `dev.rikka.shizuku` binder & permission state bridge.

---

### 3. Firebase Backend (`firebase/`)
- `firestore.rules`: Strict owner-only access rules with bounded field validation (`currentStreak`, `totalXP`, `streakFreezes`, `unlockedTitles`, `unlockedCosmetics`) and opt-in public streak profiles.
- `functions/index.js`: Cloud Functions v2 callable `completeLearningActivity` for atomic timezone-aware server validation (`Asia/Kolkata` + civil-date diffs), XP level calculations (`1`–`100`), freeze consumption, and scheduled streak reminders via Firebase Cloud Messaging (FCM).

---

### 4. Node.js REST API & Catalog Automation (`backend/`, `catalog/`, `scripts/`)
- **Backend (`backend/src/`):** Express + PostgreSQL (`schema.sql`, `pool.js`, `repository.js` + `InMemoryRepository` for isolated `node --test` suites), `AuthService` (`scrypt`, rotating JWT refresh tokens, AES-256-GCM encrypted GitHub OAuth tokens), and `GitHubDiscoveryService` + `scheduler.js`.
- **Daily GitHub Radar (`catalog/` & `.github/workflows/`):**
  - Runs twice daily (`03:15 UTC` & `15:15 UTC`) via `.github/workflows/daily-discovery.yml` (`scripts/generate_daily_radar.mjs`) across 9 categories (`tools`, `productivity`, `ai`, `customization`, `education`, `security`, `photography`, `music`, `utilities`), committing `catalog/daily-radar.json` (`90` verified apps including `15` daily drops) and `app/assets/daily-radar.json`.
  - Release pipeline (`.github/workflows/release.yml`) runs `flutter analyze`, `flutter test`, signs APKs using permanent GitHub Secrets (`com.techkadak.kadakstore`), generates `.sha256` checksums, and extracts matching `CHANGELOG.md` notes.
