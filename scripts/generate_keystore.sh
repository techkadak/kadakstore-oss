#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ANDROID_DIR="$ROOT_DIR/app/android"
KEYSTORE_PATH="$ANDROID_DIR/upload-keystore.jks"
KEY_PROPS_PATH="$ANDROID_DIR/key.properties"

mkdir -p "$ANDROID_DIR"

if [[ -f "$KEYSTORE_PATH" ]]; then
  echo "Keystore already exists at $KEYSTORE_PATH"
  exit 0
fi

STORE_PASS="${KADAK_STORE_PASSWORD:-$(openssl rand -hex 16 2>/dev/null || date +%s%N | sha256sum | cut -c1-24)}"
KEY_PASS="${KADAK_KEY_PASSWORD:-$STORE_PASS}"
KEY_ALIAS="${KADAK_KEY_ALIAS:-kadakstore}"

keytool -genkeypair \
  -v \
  -keystore "$KEYSTORE_PATH" \
  -alias "$KEY_ALIAS" \
  -keyalg RSA \
  -keysize 4096 \
  -validity 10000 \
  -storetype PKCS12 \
  -storepass "$STORE_PASS" \
  -keypass "$KEY_PASS" \
  -dname "CN=KadakStore OSS, OU=Mobile, O=TechKadak, L=Bengaluru, S=KA, C=IN"

cat > "$KEY_PROPS_PATH" <<EOF
storePassword=$STORE_PASS
keyPassword=$KEY_PASS
keyAlias=$KEY_ALIAS
storeFile=../upload-keystore.jks
EOF

echo "Generated keystore at $KEYSTORE_PATH and key.properties at $KEY_PROPS_PATH"
echo "IMPORTANT: Keep these files private (gitignored). Upload base64 to GitHub Secrets for CI releases."
