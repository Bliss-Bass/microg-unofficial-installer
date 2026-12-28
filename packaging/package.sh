#!/bin/bash
# Stage the unofficial microG installer APK set as an App Store Backend zip.
# Keep the original NOGAPPS / ale5000 signatures. Do not platform-sign these APKs.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${OUT_DIR:-$ROOT/packaging/out}"
ORIGIN="$ROOT/zip-content/origin"
STAGE="$OUT_DIR/stage"
ZIP="$OUT_DIR/com.google.android.gms.zip"
AAPT="${AAPT:-/bbd041/Projects/artcraft-android/android-sdk/build-tools/37.0.0/aapt}"

need() {
    if [ ! -f "$1" ]; then
        echo "[microg] ERROR: missing $1" >&2
        exit 1
    fi
}

AURORA_APK="$ROOT/packaging/prebuilts/AuroraStore.apk"
if [ "${FETCH_AURORA_STORE:-1}" = "1" ] || [ ! -f "$AURORA_APK" ]; then
    bash "$ROOT/packaging/fetch_aurora_store.sh" "$AURORA_APK"
fi

need "$ORIGIN/priv-app/GmsCore.apk"
need "$ORIGIN/priv-app/FakeStore.apk"
need "$ORIGIN/priv-app/GsfProxyA5K.apk"
need "$AURORA_APK"
need "$ORIGIN/etc/permissions/privapp-permissions-GmsCore.xml"
need "$ORIGIN/etc/permissions/privapp-permissions-FakeStore.xml"
need "$ORIGIN/etc/default-permissions/default-permissions-GmsCore.xml"
need "$ORIGIN/etc/default-permissions/default-permissions-FakeStore.xml"
need "$ORIGIN/etc/sysconfig/google.xml"
need "$ROOT/packaging/grant.sh"
need "$ROOT/packaging/microg_store.rc"
need "$ROOT/packaging/uninstall.sh"

BADGING="$("$AAPT" dump badging "$ORIGIN/priv-app/GmsCore.apk")"
PACKAGE="$(printf '%s\n' "$BADGING" | awk -F"'" '/package: name=/{print $2; exit}')"
VERSION_CODE="$(printf '%s\n' "$BADGING" | awk -F"'" '/versionCode=/{print $4; exit}')"
VERSION_NAME="$(printf '%s\n' "$BADGING" | awk -F"'" '/versionName=/{print $6; exit}')"
if [ "$PACKAGE" != "com.google.android.gms" ]; then
    echo "[microg] ERROR: GmsCore.apk is $PACKAGE" >&2
    exit 1
fi

rm -rf "$STAGE"
mkdir -p "$STAGE" "$OUT_DIR"
cp -f "$ROOT/packaging/install.sh" "$STAGE/install.sh"
cp -f "$ROOT/packaging/uninstall.sh" "$STAGE/uninstall.sh"
cp -f "$ROOT/packaging/grant.sh" "$STAGE/grant.sh"
chmod 755 "$STAGE/install.sh" "$STAGE/uninstall.sh" "$STAGE/grant.sh"
cp -f "$ROOT/packaging/microg_store.rc" "$STAGE/microg_store.rc"
cp -f "$ORIGIN/priv-app/GmsCore.apk" "$STAGE/GmsCore.apk"
cp -f "$ORIGIN/priv-app/FakeStore.apk" "$STAGE/FakeStore.apk"
cp -f "$ORIGIN/priv-app/GsfProxyA5K.apk" "$STAGE/GsfProxy.apk"
cp -f "$AURORA_APK" "$STAGE/AuroraStore.apk"
cp -f "$ORIGIN/etc/permissions/privapp-permissions-GmsCore.xml" "$STAGE/"
cp -f "$ORIGIN/etc/permissions/privapp-permissions-FakeStore.xml" "$STAGE/"
cp -f "$ORIGIN/etc/default-permissions/default-permissions-GmsCore.xml" "$STAGE/"
cp -f "$ORIGIN/etc/default-permissions/default-permissions-FakeStore.xml" "$STAGE/"
cp -f "$ORIGIN/etc/sysconfig/google.xml" "$STAGE/google.xml"

python3 - "$ROOT/packaging/catalog.json" "$OUT_DIR/com.google.android.gms.json" "$VERSION_CODE" "$VERSION_NAME" <<'PY'
import json, sys
src, dest, version_code, version_name = sys.argv[1:]
meta = json.loads(open(src, encoding="utf-8").read())
gms_code = int(version_code)
pack_code = int(meta.get("version_code") or 0)
meta["version_code"] = max(gms_code, pack_code)
if version_name:
    meta["version_name"] = version_name
open(dest, "w", encoding="utf-8").write(json.dumps(meta, indent=2) + "\n")
PY

rm -f "$ZIP"
(
    cd "$STAGE"
    zip -qr "$ZIP" .
)
echo "[microg] staged zip: $ZIP"
