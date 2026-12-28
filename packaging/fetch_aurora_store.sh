#!/bin/bash
# Download the latest F-Droid Aurora Store APK for the MicroG backend zip.
# Uses the F-Droid packages API, but picks the highest versionCode instead of
# suggestedVersionCode so the zip tracks the newest published build.
# Usage: packaging/fetch_aurora_store.sh [DEST_APK]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="${1:-$ROOT/packaging/prebuilts/AuroraStore.apk}"
ORIGIN_COPY="$ROOT/zip-content/origin/app/AuroraStore.apk"
AAPT="${AAPT:-/bbd041/Projects/artcraft-android/android-sdk/build-tools/37.0.0/aapt}"
APKSIGNER="${APKSIGNER:-/bbd041/Projects/artcraft-android/android-sdk/build-tools/37.0.0/apksigner}"
API_URL="https://f-droid.org/api/v1/packages/com.aurora.store"
REPO_URL="https://f-droid.org/repo"
EXPECTED_PACKAGE="com.aurora.store"
EXPECTED_CERT="5c83c7672b929955dc0a1db89a5e6ae4389e2eae7ec939956041694e5815f532"

need_cmd() {
    command -v "$1" >/dev/null 2>&1 || {
        echo "[microg] ERROR: required command not found: $1" >&2
        exit 1
    }
}

need_cmd curl
need_cmd python3
need_cmd "$AAPT"
need_cmd "$APKSIGNER"

mkdir -p "$(dirname "$DEST")" "$(dirname "$ORIGIN_COPY")"

META="$(curl -fsSL --retry 3 --retry-delay 2 "$API_URL")"
read -r VERSION_CODE VERSION_NAME <<<"$(printf '%s\n' "$META" | python3 -c '
import json, sys
data = json.load(sys.stdin)
packages = data.get("packages") or []
if not packages:
    raise SystemExit("no Aurora Store packages in F-Droid API response")
latest = max(packages, key=lambda item: int(item.get("versionCode") or 0))
print(int(latest["versionCode"]), latest.get("versionName") or "")
')"

if [ -z "${VERSION_CODE:-}" ] || [ "$VERSION_CODE" = "0" ]; then
    echo "[microg] ERROR: could not resolve latest Aurora Store version" >&2
    exit 1
fi

TMP="${DEST}.tmp"
URL="${REPO_URL}/${EXPECTED_PACKAGE}_${VERSION_CODE}.apk"
echo "[microg] downloading Aurora Store ${VERSION_NAME} (${VERSION_CODE})"
echo "[microg] $URL"
curl -fL --retry 3 --retry-delay 2 -o "$TMP" "$URL"

BADGING="$("$AAPT" dump badging "$TMP")"
PACKAGE="$(printf '%s\n' "$BADGING" | awk -F"'" '/package: name=/{print $2; exit}')"
GOT_CODE="$(printf '%s\n' "$BADGING" | awk -F"'" '/versionCode=/{print $4; exit}')"
GOT_NAME="$(printf '%s\n' "$BADGING" | awk -F"'" '/versionName=/{print $6; exit}')"
if [ "$PACKAGE" != "$EXPECTED_PACKAGE" ]; then
    rm -f "$TMP"
    echo "[microg] ERROR: downloaded APK is $PACKAGE" >&2
    exit 1
fi
if [ "$GOT_CODE" != "$VERSION_CODE" ]; then
    rm -f "$TMP"
    echo "[microg] ERROR: downloaded versionCode $GOT_CODE != $VERSION_CODE" >&2
    exit 1
fi

DIGEST="$("$APKSIGNER" verify --print-certs "$TMP" | awk '/SHA-256 digest/{print $NF; exit}')"
if [ "$DIGEST" != "$EXPECTED_CERT" ]; then
    rm -f "$TMP"
    echo "[microg] ERROR: Aurora Store cert $DIGEST != F-Droid $EXPECTED_CERT" >&2
    exit 1
fi

mv -f "$TMP" "$DEST"
cp -f "$DEST" "$ORIGIN_COPY"
echo "[microg] Aurora Store ${GOT_NAME} (${GOT_CODE}) -> $DEST"
