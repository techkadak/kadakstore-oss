<div align="center">

<img src="docs/assets/hero-banner.jpg" alt="KadakStore OSS — Next-Gen Open-Source Android App Store" width="100%" />

<br />

# `✦ K A D A K S T O R E   O S S ✦`

### **`DISCOVER` · `VERIFY` · `INSTALL` · `MASTER`**

*A futuristic, transparent open-source Android app store, 120Hz motion theme studio, smart storage cleaner, and gamified daily tech learning platform — engineered with **Flutter 3**, native **Kotlin**, **Firebase**, and **Node.js + PostgreSQL**.*

<br />

[![Latest Release](https://img.shields.io/github/v/release/techkadak/kadakstore-oss?style=for-the-badge&logo=github&logoColor=060908&label=LATEST&color=9DFF00)](https://github.com/techkadak/kadakstore-oss/releases/latest)
[![APK Downloads](https://img.shields.io/github/downloads/techkadak/kadakstore-oss/total?style=for-the-badge&logo=android&logoColor=060908&label=DOWNLOADS&color=2CC56F)](https://github.com/techkadak/kadakstore-oss/releases)
[![Android API](https://img.shields.io/badge/Android-7.0%2B_(API_24--36)-10B981?style=for-the-badge&logo=android&logoColor=white)](app/android/app/build.gradle.kts)
[![Flutter 3](https://img.shields.io/badge/Flutter-3_·_Dart_3.10-0EA5E9?style=for-the-badge&logo=flutter&logoColor=white)](app/pubspec.yaml)
[![Kotlin Native](https://img.shields.io/badge/Kotlin-Native_Bridges-7F52FF?style=for-the-badge&logo=kotlin&logoColor=white)](app/android/app/src/main/kotlin/com/techkadak/kadakstore)
[![License: MIT](https://img.shields.io/badge/License-MIT-9DFF00?style=for-the-badge&labelColor=0B100E)](LICENSE)

[![Flutter CI](https://github.com/techkadak/kadakstore-oss/actions/workflows/flutter-ci.yml/badge.svg)](https://github.com/techkadak/kadakstore-oss/actions/workflows/flutter-ci.yml)
[![Backend CI](https://github.com/techkadak/kadakstore-oss/actions/workflows/backend-ci.yml/badge.svg)](https://github.com/techkadak/kadakstore-oss/actions/workflows/backend-ci.yml)
[![Daily Discovery](https://github.com/techkadak/kadakstore-oss/actions/workflows/daily-discovery.yml/badge.svg)](https://github.com/techkadak/kadakstore-oss/actions/workflows/daily-discovery.yml)
[![Release APK](https://github.com/techkadak/kadakstore-oss/actions/workflows/release.yml/badge.svg)](https://github.com/techkadak/kadakstore-oss/actions/workflows/release.yml)

<br />

[![Download Signed APK](https://img.shields.io/badge/⬇_Download_Latest_Signed_APK-v2.2.1-9DFF00?style=for-the-badge&labelColor=070C0A)](https://github.com/techkadak/kadakstore-oss/releases/latest)
[![YouTube @aakuop](https://img.shields.io/badge/YouTube-%40aakuop-FF0000?style=for-the-badge&logo=youtube&logoColor=white)](https://youtube.com/@aakuop?si=72BoeKCjpOrHItQH)
[![Instagram @techkadak](https://img.shields.io/badge/Instagram-%40techkadak-E4405F?style=for-the-badge&logo=instagram&logoColor=white)](https://www.instagram.com/techkadak?knvt=MTh3b2hnbzk4OTAwZg==)
[![Telegram @techkadak](https://img.shields.io/badge/Telegram-t.me%2Ftechkadak-229ED9?style=for-the-badge&logo=telegram&logoColor=white)](https://t.me/techkadak)

<br />

**Quick Navigation**

[`01 · Overview`](#overview) ·
[`02 · Storefront`](#storefront) ·
[`03 · Theme Studio`](#theme-studio) ·
[`04 · Cleaner & Guard`](#cleaner-guard) ·
[`05 · Streak & Audio`](#streak-audio) ·
[`06 · Architecture`](#architecture) ·
[`07 · Quick Start`](#quick-start) ·
[`08 · Community`](#community)

</div>

<br />
<img src="docs/assets/divider-neon.svg" alt="" width="100%" />
<br />

<div id="overview" align="center">
  <img src="docs/assets/sec-01-overview.svg" alt="01 · Ecosystem and Core Guarantees" width="100%" />
  <br /><br />
  <img src="docs/assets/features-bento.jpg" alt="KadakStore OSS 6 Core Feature Pillars" width="100%" />
</div>

<br />

Unlike closed APK mirrors or ad-injected app catalogs, **KadakStore OSS** (`com.techkadak.kadakstore`) combines verifiable direct-from-GitHub distribution with a deeply customizable 120Hz user interface, real native Android security inspection, an on-device storage cleaner, and a bilingual tech mastery system.

| Guarantee | How It Works Under the Hood |
| :--- | :--- |
| **Zero Fake Apps or Mock Links** | Every catalog entry (`90` verified apps in `catalog/daily-radar.json` across `9` categories) pulls real metadata, release tags, assets, and changelogs directly from official GitHub APIs, `38` curated OSS repos, and jsDelivr CDN / bundled offline snapshots. |
| **Pre-Install Cryptographic Guard** | Kotlin [`ApkInspector.kt`](app/android/app/src/main/kotlin/com/techkadak/kadakstore/ApkInspector.kt) computes real `SHA-256` hashes, inspects signing certificate fingerprints (`GET_SIGNING_CERTIFICATES`), detects signature conflicts with installed versions, flags `isDebuggable`, lists declared permissions, and scans bundled ABIs & tracker SDKs. |
| **System-Mediated Installs Only** | Every APK, split bundle (`.apks` / `.xapk`), and self-update passes cleanly through Android's `FileProvider` and official system `PackageInstaller` confirmation — never silent installs. |
| **Privacy-Safe Media Cleaning** | [`CleanerBridge.kt`](app/android/app/src/main/kotlin/com/techkadak/kadakstore/CleanerBridge.kt) operates exclusively through official `MediaStore`, `StorageStatsManager`, Storage Access Framework (`ACTION_OPEN_DOCUMENT_TREE`), and Android 13–16 user-confirmed `MediaStore.createDeleteRequest`. |
| **Dual Sync & Offline Resilience** | Browse completely offline via `sqflite` cache + bundled `daily-radar.json`, or sign in via Firebase Auth (`Email`, `Google`, `GitHub`) or custom **Node.js + PostgreSQL** (`JWT` + `AES-256-GCM`) to sync bookmarks, collections, streak state, and Theme Studio configs. |

<br />
<img src="docs/assets/divider-neon.svg" alt="" width="100%" />
<br />

<div id="storefront" align="center">
  <img src="docs/assets/sec-02-storefront.svg" alt="02 · Storefront and Navigation Shell" width="100%" />
</div>

<br />

### Six Dedicated Main Destinations + Floating Expandable Dock

KadakStore OSS organizes its entire suite cleanly across **6 main bottom navigation branches** paired with a morphing **`+` → `×`** expandable quick-action grid ([`expandable_dock_menu.dart`](app/lib/core/widgets/expandable_dock_menu.dart)) and a **Live Floating Download Pill**.

| Tab | Module | Key Capabilities |
| :---: | :--- | :--- |
| **`01`** | **Discover** (`/discover`) | Elastic radar splash & 4-stage interactive onboarding, 3D/Cinema spotlight carousel, **Today's 15 Fresh Drops**, Smart Grid vs Deck List toggle (`KadakSmartGridToggle`), 1-Tap **Update All**, Play Store vs Direct GitHub filter, **4 Starter Packs**, TechKadak Picks, and 3D flip Instagram/YouTube promo cards. |
| **`02`** | **Search** (`/search`) | Instant search with animated `KadakNeonBorderCard` glow focus ring, voice search (`speech_to_text`), search history, natural-language proprietary **Replacement Finder** *(e.g. searching YouTube, Spotify, CamScanner, or PDF suggests verified FOSS replacements)*, and multi-criteria filtering. |
| **`03`** | **Downloads** (`/downloads`) | Multi-queue download manager (`Dio`) with live speed & ETA telemetry, HTTP Range pause/resume, cancel/retry, **Auto-ABI Picker**, pre-install storage guard, **12 custom progress animations**, Local **APK Rollback Vault**, Auto APK Cleaner, and **Offline Wi-Fi P2P LAN Beam + QR Server** ([`lan_share_sheet.dart`](app/lib/core/widgets/lan_share_sheet.dart)). |
| **`04`** | **Hub & Settings** (`/settings`) | **Theme Studio** launcher, Custom GitHub Repo Watchlist, Setup Export/Restore, Download Speed Mirror selector, **Developer/Admin Console** (`/admin`), Firebase Cloud Sync, Rohit Saini founder card, and GitHub + Play Core Self-Updater (`/self-update`). |
| **`05`** | **Kira Cleaner** (`/cleaner`) | 12-screen intelligent Android storage & duplicate analyzer powered by the reactive **9-state 3D Anime Cleaner Mascot** (`KadakCleanerMascot`). |
| **`06`** | **Daily Streak** (`/streak`) | 14-screen bilingual tech learning platform powered by the **6-variant 3D Organic Blob Mascot**, Treasure Chests, Achievements, Leaderboard, and **60-asset Native Sound Engine**. |

#### `3×3` Blurred Expandable Quick-Action Grid (`+` Dock Trigger)

```text
┌───────────────────┬───────────────────┬───────────────────┐
│   ⚡ Pulse Feed   │   ⇄ Compare Apps  │  ◎ Orbital Vault  │
│  Live GitHub Feed │ Side-by-Side Spec │ 3D Orbit Favorites│
├───────────────────┼───────────────────┼───────────────────┤
│   🎲 Surprise Me  │   📊 Stats & XP   │    🎨 Themes      │
│   App Roulette    │ Explorer Analytics│  27 Preset Studio │
├───────────────────┼───────────────────┼───────────────────┤
│   ✨ App Tour     │   ⬆ App Update    │    👤 Account     │
│ 4-Step Showcase   │ SHA-256 Self-Upd  │ Firebase / API    │
└───────────────────┴───────────────────┴───────────────────┘
```

- **App Details (`/app/:id`):** 3D horizontal screenshot carousel (`KadakCarousel3D`) with pinch-to-zoom, inline video preview (`video_player`), structured **What's New** summarizer (*Features / Fixes / Security*), Markdown README renderer, version history, similar apps, real community reviews, and shareable branded poster + QR sheet (`AppPosterSheet`).
- **Home Screen Widget:** Native Android [`KadakWidgetProvider.kt`](app/android/app/src/main/kotlin/com/techkadak/kadakstore/KadakWidgetProvider.kt) for quick one-tap launch into Discover & daily updates.

<br />
<img src="docs/assets/divider-neon.svg" alt="" width="100%" />
<br />

<div id="theme-studio" align="center">
  <img src="docs/assets/sec-03-themes.svg" alt="03 · Theme Studio and 120Hz Motion" width="100%" />
  <br /><br />
  <img src="docs/assets/themes-studio-showcase.jpg" alt="KadakStore OSS 28 Full-UI Themes and Auto-Compacting Liquid Compact Pill Showcase" width="100%" />
</div>

<br />

### Engine Highlights (`app/lib/core/theme/` & `app/lib/core/animations/`)

1. **Global 120Hz Motion Engine ([`app/lib/core/animations/`](app/lib/core/animations/kadak_animations.dart)):**
   - `KadakNeonBorderCard`: Smooth rotating `SweepGradient` neon rim & bloom isolated inside `RepaintBoundary` (featured on Discover Spotlight, active Search Bar, and Today's Qualifying Streak Challenge).
   - `KadakPerspectiveRollItem`: 3D cylindrical `rotateX` perspective scroll physics on catalog feed cards and search results.
   - `KadakDeckOverlapItem`: Overlapping fanned tilt cards on the live Release Notes Pulse Feed.
   - `KadakCarousel3D` & `KadakWalletStack`: 3D horizontal stamp gallery on App Details and interactive expandable card wallet (`Protection & Streak Vault`).
   - `KadakBadgeShowcaseCard` & `KadakAnimatedRingProgress`: Rarity-aware grayscale locked states vs multi-stop glow + sparkle bursts when earned.
   - **Full Accessibility & Performance Scaling:** Every controller honors `MediaQuery.disableAnimations` and Theme Studio's `AnimationIntensity` (`Expressive 120Hz`, `Balanced`, `Subtle`, `Reduced / Off`).

2. **5 Customizable Bottom Navigation Dock Styles (`NavBarStyle`):**
   - **`Liquid Compact Pill` (`soRoyaPill`)** — Auto-compacting text-aware frosted dock where inactive tabs collapse cleanly into circular glass icon pills while the active tab dynamically morphs (`AnimatedSize` + `AnimatedContainer`) to fit its gradient icon badge, label, and indicator dot.
   - **`Floating Glass Pill`**, **`Capsule Dock`**, **`Neon Glow Bar`**, and **`Minimal Sleek Bar`** — with smooth spring-sliding active backdrop bubble (`Curves.easeOutBack`), optional Icons-Only mode, Startup Tab selector, Badge style selector, Haptics, and UI Sound FX.

3. **Deep Studio Controls (`theme_studio_screen.dart`):**
   - **Typography:** `Space Grotesk`, `Inter`, `JetBrains Mono`, `System Default` + Global UI Font Scale slider.
   - **Surfaces & Shapes:** `5` Card Appearances (`Liquid Glass`, `Elevated Depth`, `Crisp Outlined`, `Flat Minimal`, `Neo-Brutalist Ink`), Glass Blur / Border / Shadow sliders, `4` App Icon Shapes (`Squircle`, `Circle`, `Rounded`, `Tech Chamfer`), `3` Button Shapes, and Shareable Theme Codes (`KADAKTHEME:...`).
   - **Background & Motion Styles:** `4` Canvas Effects (`Aurora Mesh`, `Cyber Dot Grid`, `Glow Orbs`, `Pure Clean Matte` with continuous 14s ambient drift in [`KadakGradientScaffold`](app/lib/core/widgets/glass_surface.dart)), `4` Spotlight Motions (`3D Rotating Cube`, `Cinema 3D Stack`, `Editorial Deck`, `Classic Parallax`), and `4` Page Transitions (`Cinema Hero Zoom`, `3D Card Flip`, `Smooth Slide`, `Crisp Fade`).

<details>
<summary><strong>▸ Expand Full Catalog: All 28 Theme Studio Presets & 12 Custom Download Progress Visualizers</strong></summary>

<br />

#### Complete Registry of 28 Built-In Full-UI Themes (`ThemePresetId`)

| # | Theme Name | Aesthetic Direction | # | Theme Name | Aesthetic Direction |
| :---: | :--- | :--- | :---: | :--- | :--- |
| `01` | **Liquid Glass** | Translucent liquid layers & ambient light | `15` | **Bauhaus Dotted Studio** | Mustard dotted canvas & sharp studio pills |
| `02` | **Dark AMOLED** | Pure `#000000` OLED canvas with razor clarity | `16` | **StudyBloom Lavender** | Soft lilac-cream pastels & dreamy rounded UI |
| `03` | **Light Minimal** | Crisp editorial surfaces & airy whitespace | `17` | **Berry Cream Velvet** | Warm blush cream, deep plum velvet & peach pills |
| `04` | **Nothing OS Inspired** | Monochrome modularity with crimson dot pulse | `18` | **Volt Olive Obsidian** | Deep olive-black canvas with electric volt lime deck |
| `05` | **iOS-Inspired Glass** | Soft frosted surfaces & refined pill depth | `19` | **Mirage Desert Glass** | Frosted sand-taupe glass with amber & aqua accents |
| `06` | **Cyberpunk** | Electric yellow & neon cyan over void slate | `20` | **Frosted Mint Wellness** | Misty eucalyptus glass & crisp spruce pill dock |
| `07` | **Neon Tech** | Bioluminescent emerald & cyber indigo glow | `21` | **Neo-Tactile Glass** | Slate frost glass, glowing cyan rings & royal blue pills |
| `08` | **Material You** | Dynamic wallpaper-reactive tonal palette | `22` | **Pastel Editorial** | Blush cream canvas, lavender sky cards & editorial serif |
| `09` | **Midnight Purple** | Deep ultraviolet obsidian & orchid glow | `23` | **Rose Glass Noir** | Translucent rose-tinted glass over deep obsidian bloom |
| `10` | **Aurora** | Northern-lights teal & violet gradient mesh | `24` | **Arc Dial Minimal** | Clean porcelain white with pastel orbital ring accents |
| `11` | **Minimal Black & White** | Pure monochrome high-contrast focus | `25` | **Focus Aurora Glass** | Indigo-to-peach liquid aurora with frosted bento cards |
| `12` | **Premium Dynamic** | Time-adaptive horizon tones & sheen | `26` | **Warm Clay 3D** | Warm porcelain glow cards over soft 3D sky clay |
| `13` | **Neo-Brutalist Lime** | Cream cards, `2px` ink borders & neon lime pop | `27` | **SoRoya Liquid Frost** | Icy lavender-pink liquid glass & auto-compact pill dock |
| `14` | **Retro Folder Bento** | Folder-tab cards, hard shadows & vibrant icons | `28` | **Noor Ramadan Gold** | Warm cream & gold by day, deep evening brown & gold by night |

#### 12 Animated Downloading Progress Visualizers (`DownloadAnimStyle`)
`Liquid Wave` · `Neon Cyber Pulse` · `Orbital Radar` · `Pixel Equalizer` · `DNA Helix Stream` · `Nitro Speed Gauge` · `Kinetic Dot Wave` · `Data Packet Beam` · `Silk Ribbon` · `Rocket Thrust` · `Brutalist Ink` · `Pulse EKG`

</details>

<br />
<img src="docs/assets/divider-neon.svg" alt="" width="100%" />
<br />

<div id="cleaner-guard" align="center">
  <img src="docs/assets/sec-04-cleaner.svg" alt="04 · Kira 3D Cleaner and Native APK Security Guard" width="100%" />
</div>

<br />

| **Kira 3D Smart Storage Cleaner (`12` Screens)** | **Native APK Security & Installer Engine** |
| :--- | :--- |
| • **`KadakCleanerMascot`:** 3D-shaded animated companion reacting across `9` live states (`idle`, `welcome`, `scanning`, `searching`, `thinking`, `cleaning`, `success`, `warning`, `permission`). | • **Cryptographic Integrity ([`ApkInspector.kt`](app/android/app/src/main/kotlin/com/techkadak/kadakstore/ApkInspector.kt)):** Real `SHA-256` digest check against upstream GitHub release checksums. |
| • **Storage Telemetry & Trends:** Real Android `StorageStatsManager` & `MediaStore` breakdown with bezier storage history charts (`sqflite`). | • **Deep Archive Audit:** Parses `minSdk`, `targetSdk`, declared permissions, `isDebuggable`, signing cert `SHA-256`, installed signature conflict status, bundled ABIs, and embedded tracker SDK signatures. |
| • **Multi-Algorithm Duplicate Engines:** Byte-level exact duplicates via `SHA-256`, visually similar photo clustering via **perceptual `dHash`**, and blurry shot detection via **Laplacian variance scoring** — with safe side-by-side manual selection before deletion. | • **Split-APK & Modern Installer ([`ApkInstaller.kt`](app/android/app/src/main/kotlin/com/techkadak/kadakstore/ApkInstaller.kt)):** Full `.apk`, `.apks`, and `.xapk` `PackageInstaller` session support with Android 13–16 broadcast status streaming. |
| • **Cleaners & Utility Toolkits (`6` Tools):** Junk Cleaner, Large Files Manager, Empty Folder Finder, Old Downloads Manager, Screenshots Organizer, Blurry Photos, Unused Media, and APK File Finder. | • **Rollback & Beam:** Local **APK Rollback Vault** for keeping trusted older releases alongside **Offline Wi-Fi P2P APK Beam + QR Server**. |

<br />
<img src="docs/assets/divider-neon.svg" alt="" width="100%" />
<br />

<div id="streak-audio" align="center">
  <img src="docs/assets/sec-05-streak.svg" alt="05 · Daily Streak, Mascots and Native Audio Engine" width="100%" />
  <br /><br />
  <img src="docs/assets/streak-cleaner-audio.jpg" alt="Tech Kadak 3D Mascot, Kira Cleaner and 60-Asset Native Audio Engine" width="100%" />
</div>

<br />

### Gamified Learning & Companion Architecture (`14` Dedicated Screens)

- **3D Organic Blob Mascot Family ([`kadak_mascot_widget.dart`](app/lib/features/streak/widgets/kadak_mascot_widget.dart)):** Soft frosted 3D creature across **`6` color variants** (`Green Mint`, `Sunny Gold`, `Cosmic Grape`, `Sky Azure`, `Blaze Coral`, `Blossom Berry`) and **`15` animation states** (`Idle Breathing`, `Blinking`, `Happy Bounce`, `Excited Jump`, `Thinking`, `Curious`, `Dancing`, `Running`, `Celebrating`, `Sleeping`, `Sad`, `Surprised`, `Fire Form`, `Victory`, `Treasure Joy`), plus unlockable skins & profile frames.
- **Bilingual Tech Curriculum (`12` Categories — English & Hinglish):** Interactive cards and scored quizzes across *Android Tips & Tricks*, *New Android Apps*, *Open-Source Apps*, *AI Tools*, *AI Technology*, *Smartphone Features*, *Productivity*, *GitHub Projects*, *Cybersecurity*, *Technology Trends*, *Useful Software*, and *Hidden Android Features*.
- **Full-Screen Flame Celebrations & 5-Rarity Treasure Chests:** Animated `N → N+1` digit flip takeover celebration, shareable milestone cards, interactive shaking Treasure Chest reveals (`Common`, `Rare`, `Epic`, `Legendary`, `MEGA`) awarding `2x XP` boosts, bonus XP, **Streak Freezes**, and cosmetics.
- **Deep Progression & Fair Server Validation:**
  - **11 Permanent Milestone Titles:** `Beginner (1d)` · `Curious Mind (3d)` · `Tech Explorer (7d)` · `Digital Learner (14d)` · `Knowledge Seeker (21d)` · `Tech Warrior (30d)` · `Tech Master (50d)` · `Innovation Expert (75d)` · `Tech Legend (100d)` · `Elite Innovator (180d)` · `Ultimate Tech Legend (365d)`.
  - **16 Achievements** with rarity sparkles (`Common` → `Legendary`), **Level `1`–`100` XP Curve**, interactive Monthly Streak Calendar, Public/Private Leaderboard Profile, `AlarmManager` + FCM reminders, atomic Cloud Functions v2 validation (`completeLearningActivity`), and hardened [`firestore.rules`](firebase/firestore.rules).

### Native Studio Sound System (`v2.1.0`)

Powered natively by Kotlin [`StreakAudioEngine.kt`](app/android/app/src/main/kotlin/com/techkadak/kadakstore/StreakAudioEngine.kt) using preloaded zero-latency Android **`SoundPool`** (SFX) + **`Media3 ExoPlayer`** (BGM) with automatic `AudioFocus`, silent-mode & telephony call awareness, haptic sync, cooldown anti-replay, and **Dedicated Audio Control Center (`/streak/sound`)**.

<details>
<summary><strong>▸ Expand Full Audio Matrix: All 60 Studio-Normalized Vorbis (<code>.ogg</code>) Sound Assets</strong></summary>

<br />

| Category | Asset Count | Highlights (`app/assets/audio/`) |
| :--- | :---: | :--- |
| **UI Interactions** | `10` | `ui_tap`, `ui_card_select`, `ui_toggle_on`, `ui_toggle_off`, `ui_tab_switch`, `ui_popup_open`, `ui_popup_close`, `ui_progress_complete`, `ui_success`, `ui_error` |
| **Daily Streak Core** | `8` | `streak_signature`, `streak_activity_complete`, `streak_increase`, `streak_fire_ignition`, `streak_fire_transformation`, `streak_counter_tick`, `streak_daily_goal`, `streak_perfect_day` |
| **Milestone Fanfares** | `8` | Progressively richer orchestral fanfares for `3d`, `7d`, `14d`, `21d`, `30d`, `50d`, `100d`, and `365d` |
| **Mascot Reactions** | `10` | `mascot_happy`, `excited`, `curious`, `thinking`, `surprised`, `victory`, `sad`, `sleep`, `laughing`, `celebrating` |
| **Mascot Voice Phrases** | `6` | Separately mutable optional voice clips: *"Yay!"*, *"Amazing!"*, *"You did it!"*, *"Seven days! Fantastic!"*, *"Keep learning!"*, *"New badge unlocked!"* |
| **Rewards & Chests** | `14` | `badge_unlock`, `rare`/`legendary` unlocks, `title_unlock`, `xp_reward`, `level_up`, `reward_collected`, plus 7-stage chest timeline (`appear` → `shake` → `charge` → `unlock` → `open` → `rare`/`legendary reveal`) |
| **Optional BGM Loops** | `4` | Off by default: `bgm_streak_celebration`, `bgm_learning_session`, `bgm_achievement_screen`, `bgm_treasure_chest` |

</details>

<br />
<img src="docs/assets/divider-neon.svg" alt="" width="100%" />
<br />

<div id="architecture" align="center">
  <img src="docs/assets/sec-06-architecture.svg" alt="06 · System Architecture and Repository Layout" width="100%" />
</div>

<br />

```mermaid
flowchart TB
    classDef ui fill:#0d1712,stroke:#9DFF00,stroke-width:1.5px,color:#f3fff7
    classDef native fill:#121324,stroke:#7F52FF,stroke-width:1.5px,color:#f3fff7
    classDef cloud fill:#0f1824,stroke:#0EA5E9,stroke-width:1.5px,color:#f3fff7
    classDef github fill:#141a14,stroke:#2CC56F,stroke-width:1.5px,color:#f3fff7

    subgraph FLUTTER["Flutter 3 Android App (app/lib/)"]
        direction LR
        NAV["KadakBottomNav + Liquid Compact Pill + 3x3 Dock"]:::ui
        ENGINE["Theme Studio (28 Presets) + 120Hz Motion Engine"]:::ui
        MODULES["Discover · Search · Downloads · Kira Cleaner · Daily Streak"]:::ui
        STORAGE["sqflite Cache + SecureStorage + Dio Queue"]:::ui
    end

    subgraph KOTLIN["Native Kotlin Bridges (com.techkadak.kadakstore)"]
        direction LR
        INSPECT["ApkInspector.kt + ApkInstaller.kt (SHA-256 / Split APK)"]:::native
        CLEAN["CleanerBridge.kt (MediaStore / dHash / SAF / StorageStats)"]:::native
        AUDIO["StreakAudioEngine.kt (SoundPool + Media3 ExoPlayer)"]:::native
        SYS["InstalledApps · SelfUpdate · Shizuku · AppWidget · Reminders"]:::native
    end

    subgraph INFRA["Cloud, Firebase & CI Automation"]
        direction LR
        FB["Firebase Auth + Firestore Rules + Functions v2 + FCM"]:::cloud
        API["Node.js Express + PostgreSQL + JWT + AES-256-GCM (backend/)"]:::cloud
        GH["GitHub Actions: Dual Daily Radar (90 Apps) & Signed Releases"]:::github
    end

    FLUTTER -->|MethodChannel & EventChannels| KOTLIN
    FLUTTER -->|Auth / Streaks / Theme Sync| FB
    FLUTTER -->|Custom API / Reviews / Catalog| API
    FLUTTER -->|Direct Releases / jsDelivr Mirror| GH
    GH -->|Daily Radar Sync Webhook| API
```

### Tech Stack Overview

| Layer | Technologies |
| :--- | :--- |
| **Mobile UI & State** | Flutter `3.x` (`Dart ^3.10.0`), `flutter_riverpod`, `go_router`, `flutter_markdown_plus`, `cached_network_image`, `video_player`, `speech_to_text`, `app_links` |
| **Local Storage & Net** | `dio`, `sqflite`, `shared_preferences`, `flutter_secure_storage`, `crypto`, `path` |
| **Native Android** | Kotlin (`compileSdk 36`, `targetSdk 35`, `minSdk 24`, Java 17), `SoundPool`, `Media3 ExoPlayer`, `PackageInstaller`, `StorageStatsManager`, `MediaStore`, `AppUpdateManager`, `Shizuku API`, `AppWidgetProvider` |
| **Firebase Stack** | `firebase_core`, `firebase_auth`, `cloud_firestore` (hardened rules), `firebase_messaging`, Cloud Functions v2 (Node.js) |
| **Optional Backend** | Node.js `>=20`, Express `4`, PostgreSQL (`pg`), `helmet`, `express-rate-limit`, `jsonwebtoken`, `zod`, `node-cron`, `node --test` |
| **Automation & CI/CD** | `.github/workflows/flutter-ci.yml`, `backend-ci.yml`, `daily-discovery.yml` (`03:15` & `15:15 UTC`), `release.yml` (signed APK + SHA-256 + CHANGELOG extractor) |

<details>
<summary><strong>▸ Expand Full Repository Structure Tree</strong></summary>

```text
kadakstore-oss/
├── .github/
│   ├── ISSUE_TEMPLATE/                  # app_submission.yml, bug_report.yml, feature_request.yml
│   ├── PULL_REQUEST_TEMPLATE.md
│   └── workflows/                       # flutter-ci.yml, backend-ci.yml, daily-discovery.yml, release.yml
├── app/
│   ├── android/app/src/main/kotlin/com/techkadak/kadakstore/
│   │   ├── ApkInspector.kt              # SHA-256, certs, signature conflict, ABIs & tracker scan
│   │   ├── ApkInstaller.kt              # FileProvider & Split-APK PackageInstaller sessions
│   │   ├── CleanerBridge.kt             # MediaStore, StorageStatsManager, dHash, Laplacian & SAF
│   │   ├── InstalledAppsBridge.kt       # Package enumeration & launcher bridge
│   │   ├── KadakWidgetProvider.kt       # Android Home Screen widget
│   │   ├── MainActivity.kt              # Flutter MethodChannel & EventChannel router
│   │   ├── NotificationHelper.kt        # Native download & streak notification channels
│   │   ├── SelfUpdateBridge.kt          # GitHub sideload vs Play Core In-App Update bridge
│   │   ├── ShizukuBridge.kt             # rikka.shizuku binder & permission handler
│   │   ├── StreakAudioEngine.kt         # SoundPool SFX + Media3 ExoPlayer BGM engine
│   │   └── StreakReminderReceiver.kt    # AlarmManager daily & streak-at-risk reminders
│   ├── assets/
│   │   ├── audio/                       # 60 normalized .ogg assets (bgm, mascot, milestones, rewards, streak, ui)
│   │   ├── images/                      # kadakstore_logo.png, banner_instagram.png, banner_youtube.png
│   │   └── daily-radar.json             # Offline snapshot of 90 verified OSS Android apps
│   ├── lib/
│   │   ├── core/animations/             # Global 120Hz animation engine (6 files)
│   │   ├── core/config/                 # AppConfig, categories & seed repos
│   │   ├── core/models/                 # StoreApp, ReleaseInfo, Review, DownloadTask models
│   │   ├── core/network/                # GitHubApiService, BackendApiService, FirebaseService
│   │   ├── core/platform/               # AndroidPlatformService native channel wrapper
│   │   ├── core/providers/              # Riverpod state providers
│   │   ├── core/router/                 # GoRouter shell, page transitions & dock orchestration
│   │   ├── core/services/               # Starter Packs, Changelog summarizer & power features
│   │   ├── core/storage/                # LocalDatabase (sqflite) & SettingsController
│   │   ├── core/theme/                  # 28 presets, KadakDesignTokens & Material You theme engine
│   │   ├── core/widgets/                # GlassSurface, KadakBottomNav, DownloadAnimations, LAN Beam
│   │   └── features/                    # admin, app_details, auth, cleaner, compare, discover,
│   │                                    # downloads, pulse, search, settings, splash_onboarding,
│   │                                    # streak (14 screens + mascots + audio), theme_studio, updater
│   └── test/                            # 34 tests across 6 Flutter test suites
├── backend/
│   ├── src/                             # Express API, AuthService (scrypt/JWT/AES-256-GCM), PostgreSQL & Sync
│   └── test/                            # api.test.js, discovery.test.js, schema.test.js
├── catalog/
│   ├── categories.json                  # 9 catalog categories
│   ├── curated_repos.json               # 38 curated flagship open-source repos
│   ├── daily-radar.json                 # Twice-daily synced 90-app live manifest
│   └── discovery_queries.json           # Automated GitHub discovery search criteria
├── docs/
│   ├── assets/                          # Custom 16:9 showcase banners & SVG section headers
│   ├── ARCHITECTURE.md                  # Detailed v2.2.1 system design documentation
│   ├── BACKEND_DEPLOYMENT.md            # Neon / Render / Railway deployment & OAuth guide
│   └── SIGNING_AND_RELEASES.md          # Keystore setup & GitHub Actions signing guide
├── firebase/
│   ├── firebase.json
│   ├── firestore.rules                  # Strict owner & streak validation security rules
│   └── functions/index.js               # Atomic Cloud Functions v2 + FCM reminders
├── scripts/
│   ├── generate_daily_radar.mjs         # Live GitHub API discovery snapshot script
│   └── generate_keystore.sh             # Interactive release signing keystore helper
├── CHANGELOG.md
├── CONTRIBUTING.md
├── LICENSE                              # MIT License
└── SECURITY.md                          # Security guarantees & vulnerability disclosure policy
```

</details>

<br />
<img src="docs/assets/divider-neon.svg" alt="" width="100%" />
<br />

<div id="quick-start" align="center">
  <img src="docs/assets/sec-07-quickstart.svg" alt="07 · Installation, Build and Tests" width="100%" />
</div>

<br />

### Option A — Install Pre-Built Signed APK (Recommended)

1. Download **`KadakStore-OSS-v2.2.1.apk`** and **`KadakStore-OSS-v2.2.1.apk.sha256`** from the [**Latest GitHub Release**](https://github.com/techkadak/kadakstore-oss/releases/latest).
2. *(Optional)* Verify cryptographic integrity before installing:
   ```bash
   sha256sum -c KadakStore-OSS-v2.2.1.apk.sha256
   ```
3. Install on Android `7.0+` (`API 24+`). Subsequent updates from in-app notifications preserve the `com.techkadak.kadakstore` signing identity seamlessly.

---

### Option B — Build & Verify From Source

#### 1. Flutter Android Client (`app/`)
```bash
cd app
flutter pub get
flutter analyze          # Must report 0 issues
flutter test             # Runs all 34 tests across 6 suites
flutter build apk --debug
```

To create a release build with a persistent keystore (or configure optional Firebase / custom backend URL):
```bash
./scripts/generate_keystore.sh
cd app
flutter build apk --release --dart-define="KADAKSTORE_BACKEND_URL=https://your-api.example.com"
```
> See [docs/SIGNING_AND_RELEASES.md](docs/SIGNING_AND_RELEASES.md) for configuring `KEYSTORE_BASE64` and `GOOGLE_SERVICES_JSON_B64` in GitHub Actions.

#### 2. Optional Backend API & Discovery Worker (`backend/`)
```bash
cd backend
cp .env.example .env
pnpm install
pnpm test                # Runs schema, discovery & API integration tests
pnpm migrate             # Applies PostgreSQL schema & category seeds
pnpm sync                # Runs GitHub discovery + curated catalog sync
pnpm start               # Starts Express API server
```
> See [docs/BACKEND_DEPLOYMENT.md](docs/BACKEND_DEPLOYMENT.md) for Neon / Supabase / Render / Railway setup.

<br />
<img src="docs/assets/divider-neon.svg" alt="" width="100%" />
<br />

<div id="community" align="center">
  <img src="docs/assets/sec-08-community.svg" alt="08 · Changelog, Developer and License" width="100%" />
</div>

<br />

### Recent Release Highlights

- **`v2.2.1`** — Added **7 Reference UI Themes** (`Neo-Tactile Glass`, `Pastel Editorial`, `Rose Glass Noir`, `Arc Dial Minimal`, `Focus Aurora Glass`, `Warm Clay 3D`, `SoRoya Liquid Frost` — **27 total**) + Auto-Compacting Text-Aware **`Liquid Compact Pill`** (`NavBarStyle.soRoyaPill`).
- **`v2.2.0`** — Built the **Global 120Hz Animation Engine** (`KadakNeonBorderCard`, `KadakPerspectiveRollItem`, `KadakDeckOverlapItem`, `KadakCarousel3D`, `KadakSmartGridToggle`, `KadakWalletStack`, `KadakBadgeShowcaseCard`, ambient canvas drift).
- **`v2.1.0`** — Shipped the **Native Android `SoundPool` + `Media3 ExoPlayer` Engine** (`StreakAudioEngine.kt`) with **60 studio-normalized `.ogg` audio assets** & `/streak/sound`.
- **`v2.0.0`** — Launched **Tech Kadak Daily Streak**, **6-variant 3D Organic Blob Mascots**, **12 Bilingual Categories**, **5-Rarity Treasure Chests**, and hardened **Firebase Cloud Functions v2 + `firestore.rules`**.
- **`v1.0.0` → `v1.7.0`** — Delivered **Discover & Daily GitHub Radar**, **Kira 3D Anime Phone Cleaner**, **APK Security Inspector + Split-APK Installer**, **Offline Wi-Fi P2P LAN Beam**, **3D Community Promo Popups**, and **Node.js + PostgreSQL Backend**.

> View every milestone note in full inside [`CHANGELOG.md`](CHANGELOG.md).

---

<div align="center">

<a href="https://youtube.com/@aakuop?si=72BoeKCjpOrHItQH">
  <img src="docs/assets/developer-footer.jpg" alt="Crafted by Rohit Saini — TechKadak Open Source" width="100%" />
</a>

<br /><br />

### Connect & Contribute

| Channel | Link | Role |
| :---: | :--- | :--- |
| **Founder & Maintainer** | **Rohit Saini (`TechKadak`)** | Product, Flutter UI, Kotlin Security & Motion Architecture |
| **YouTube** | [@aakuop](https://youtube.com/@aakuop?si=72BoeKCjpOrHItQH) | Free apps, open-source tutorials, setups & reviews |
| **Instagram** | [@techkadak](https://www.instagram.com/techkadak?knvt=MTh3b2hnbzk4OTAwZg==) | Daily FOSS spotlights, UI themes & tips |
| **Telegram** | [t.me/techkadak](https://t.me/techkadak) | Release alerts, direct community support & feedback |
| **Contributions** | [`CONTRIBUTING.md`](CONTRIBUTING.md) · [`SECURITY.md`](SECURITY.md) | Submit verified FOSS repos, UI refinements, or bug reports |

<br />

Released under the **[MIT License](LICENSE)** · Crafted with precision for open-source Android enthusiasts.

</div>
