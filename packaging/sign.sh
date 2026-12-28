#!/bin/bash
# Keep the unofficial microG installer signatures. Do not resign these APKs.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_DIR="${OUT_DIR:-$ROOT/packaging/out}"
ZIP="$OUT_DIR/com.google.android.gms.zip"
STAGE="$OUT_DIR/stage"
APKSIGNER="${APKSIGNER:-/bbd041/Projects/artcraft-android/android-sdk/build-tools/37.0.0/apksigner}"
EXPECTED_GMS=9bd06727e62796c0130eb6dab39b73157451582cbd138e86c468acc395d14165
EXPECTED_GSF=9411679b68682a20bd92b79cedb5555c4f872cec63d651f4e147363689be067f
EXPECTED_AURORA=5c83c7672b929955dc0a1db89a5e6ae4389e2eae7ec939956041694e5815f532

if [ ! -f "$ZIP" ]; then
    echo "[microg] ERROR: missing $ZIP (run packaging/package.sh first)" >&2
    exit 1
fi

check_digest() {
    apk="$1"
    expected="$2"
    digest="$("$APKSIGNER" verify --print-certs "$apk" | awk '/SHA-256 digest/{print $NF; exit}')"
    if [ "$digest" != "$expected" ]; then
        echo "[microg] ERROR: $apk digest $digest != $expected" >&2
        exit 1
    fi
    echo "[microg] keeping $apk signature $digest"
}

check_digest "$STAGE/GmsCore.apk" "$EXPECTED_GMS"
check_digest "$STAGE/FakeStore.apk" "$EXPECTED_GMS"
check_digest "$STAGE/GsfProxy.apk" "$EXPECTED_GSF"
check_digest "$STAGE/AuroraStore.apk" "$EXPECTED_AURORA"
echo "[microg] zip ready: $ZIP"
