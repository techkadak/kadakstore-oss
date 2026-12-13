# Security Policy — KadakStore OSS

KadakStore OSS (`com.techkadak.kadakstore`) is engineered around **verifiable binaries**, **on-device storage safety**, and **zero telemetry**.

## Built-in Protections
- **Cryptographic Verification (`ApkInspector.kt`):** Every downloaded APK is hashed (`SHA-256`) and checked against upstream GitHub release digests when provided, alongside `PackageArchiveInfo` manifest, permissions, and signing certificate comparison before launching Android's system package installer.
- **No Silent Installs:** Installations always pass through Android's system confirmation flow (`PackageInstaller` / `FileProvider`).
- **Scoped Media & SAF:** Phone Cleaner operations strictly use official `MediaStore` / `StorageStatsManager`, Storage Access Framework (`ACTION_OPEN_DOCUMENT_TREE`), and Android 13–16 user-confirmed `createDeleteRequest` prompts.
- **Firestore & Backend Hardening:** Client-side streak progression and XP mutations are bounded and validated server-side (`firebase/firestore.rules` + Cloud Functions v2), while backend OAuth tokens are encrypted at rest via `AES-256-GCM`.

## Reporting a Vulnerability
If you discover a security issue in the Flutter client, Kotlin native bridges, Firebase security rules, or Node.js backend:
1. **Do not** disclose sensitive exploit details in a public GitHub issue.
2. Contact **Rohit Saini (TechKadak)** directly via Telegram (`https://t.me/techkadak`) or open a minimal summary issue requesting a private security contact.
3. Include reproduction steps, affected component (`app/`, `backend/`, or `firebase/`), and version tag (`v2.2.1+`).

We aim to acknowledge reports promptly and ship verified, checksummed patch releases via signed GitHub Releases.
