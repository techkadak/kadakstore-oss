# Android Signing & GitHub Release Pipeline

KadakStore OSS enforces **consistent package ID** (`com.techkadak.kadakstore`) and a **single permanent upload/release keystore** across every build so users can install in-app updates directly over existing installations without uninstalling.

## Local Keystore Setup
Run the generator once (already gitignored):
```bash
./scripts/generate_keystore.sh
```
This creates:
- `app/android/upload-keystore.jks`
- `app/android/key.properties`

> **Never commit `.jks` or `key.properties` to Git.**

## GitHub Actions Secrets
Add these 4 repository secrets under **Settings → Secrets and variables → Actions** for automated signed GitHub Releases (`.github/workflows/release.yml`):
1. `KEYSTORE_BASE64`: `base64 -w 0 app/android/upload-keystore.jks`
2. `KEYSTORE_PASSWORD`: `storePassword` from `app/android/key.properties`
3. `KEY_ALIAS`: `keyAlias` from `app/android/key.properties` (`kadakstore`)
4. `KEY_PASSWORD`: `keyPassword` from `app/android/key.properties`

## Publishing a Release
1. Update `version:` in `app/pubspec.yaml` (e.g. `1.1.0+2`).
2. Add release notes in `CHANGELOG.md`.
3. Commit, push to `main`, and push a matching tag `v1.1.0`:
   ```bash
   git tag v1.1.0 && git push origin v1.1.0
   ```
4. GitHub Actions builds the signed APK (`KadakStore-OSS-v1.1.0.apk`), computes `KadakStore-OSS-v1.1.0.apk.sha256`, and publishes the GitHub Release.
5. Installed KadakStore OSS apps automatically detect the new release and verify SHA-256 before prompting Android's package installer.
