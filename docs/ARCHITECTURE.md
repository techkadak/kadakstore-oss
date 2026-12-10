# KadakStore OSS — System Architecture

## Overview
KadakStore OSS (`com.techkadak.kadakstore`) is an Android-only Flutter Open Source App Store backed by a Node.js (Express) + PostgreSQL API and direct GitHub REST API integration.

## Layers
1. **Flutter Client (`app/lib/`)**
   - `core/theme`: 12 Theme Studio presets (`ThemePresetId`), `KadakDesignTokens`, `DynamicColorBuilder`, custom colors, card styles, nav bar styles, icon shapes, corner radii, typography, and motion scaling.
   - `core/network`: `GitHubApiService` (ETag caching, rate-limit header tracking, release APK & SHA-256 parsing, README/Fastlane media resolver) + `BackendApiService` (JWT auth, automatic refresh rotation, reviews, cloud sync, admin APIs).
   - `core/storage`: `LocalDatabase` (`sqflite` cache, search history, download queue/history, guest favorites) + `SettingsController` (`SharedPreferences` + `FlutterSecureStorage`).
   - `core/platform`: `AndroidPlatformService` wrapping native Kotlin channels.
   - `features/`: Splash/Onboarding, Discover Home, Search + Voice Search + Filters, App Details, Download Manager, Auth/Profile, Theme Studio, Settings, Self-Updater, and Admin Console.

2. **Native Android Layer (`app/android/.../com/techkadak/kadakstore/`)**
   - `ApkInspector.kt`: Computes real SHA-256, parses `PackageArchiveInfo`, extracts permissions, minSdk, and signing certificate SHA-256, and checks signature conflicts against already-installed packages.
   - `ApkInstaller.kt`: Handles `REQUEST_INSTALL_PACKAGES`, `FileProvider` install intent, and `PackageManager` broadcast stream.
   - `InstalledAppsBridge.kt`: Discovers installed catalog apps and launches apps.
   - `SelfUpdateBridge.kt`: Inspects installer source (`com.android.vending` vs GitHub sideload) and integrates Google Play In-App Updates (`AppUpdateManagerFactory`).
   - `NotificationHelper.kt`: Real Android download progress and completion notifications.

3. **Backend API & Worker (`backend/src/`)**
   - Express REST API + PostgreSQL (`schema.sql` + `PgRepository`), plus `InMemoryRepository` for isolated `node --test` integration tests.
   - `AuthService`: `scrypt` password hashing, JWT access + rotating refresh tokens, GitHub OAuth with AES-256-GCM token vault, and admin role guards.
   - `GitHubDiscoveryService`: Automated daily discovery (10–15 open-source Android apps/day) from GitHub Search + `catalog/curated_repos.json` + release APK/SHA-256 verification.
