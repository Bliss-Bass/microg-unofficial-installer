#!/system/bin/sh
# Grant the runtime permissions, overlay app-op, and battery exemption that
# microG Self-Check expects. Safe to run more than once. Needed because a
# store install happens after first boot, so default-permissions XML is not
# applied automatically.

wait_for_pkg() {
    pkg="$1"
    i=0
    while [ "$i" -lt 30 ]; do
        if pm path "$pkg" >/dev/null 2>&1; then
            return 0
        fi
        i=$((i + 1))
        sleep 1
    done
    return 1
}

grant_one() {
    pkg="$1"
    perm="$2"
    pm grant "$pkg" "$perm" >/dev/null 2>&1 || true
}

SDK="$(getprop ro.build.version.sdk)"
SDK="${SDK:-0}"

wait_for_pkg com.google.android.gms || exit 0
wait_for_pkg com.android.vending || true
wait_for_pkg com.aurora.store || true

for perm in \
    android.permission.ACCESS_COARSE_LOCATION \
    android.permission.ACCESS_FINE_LOCATION \
    android.permission.READ_EXTERNAL_STORAGE \
    android.permission.WRITE_EXTERNAL_STORAGE \
    android.permission.GET_ACCOUNTS \
    android.permission.READ_CONTACTS \
    android.permission.READ_PHONE_STATE \
    android.permission.RECEIVE_SMS \
    android.permission.CAMERA \
    android.permission.BODY_SENSORS
do
    grant_one com.google.android.gms "$perm"
done

grant_one com.android.vending android.permission.GET_ACCOUNTS
grant_one com.android.vending android.permission.ACCESS_COARSE_LOCATION

if [ "$SDK" -ge 29 ]; then
    grant_one com.google.android.gms android.permission.ACCESS_BACKGROUND_LOCATION
fi
if [ "$SDK" -ge 31 ]; then
    grant_one com.google.android.gms android.permission.BLUETOOTH_ADVERTISE
    grant_one com.google.android.gms android.permission.BLUETOOTH_CONNECT
    grant_one com.google.android.gms android.permission.BLUETOOTH_SCAN
fi
if [ "$SDK" -ge 33 ]; then
    grant_one com.google.android.gms android.permission.POST_NOTIFICATIONS
    grant_one com.android.vending android.permission.POST_NOTIFICATIONS
    grant_one com.aurora.store android.permission.POST_NOTIFICATIONS
    grant_one com.google.android.gms android.permission.READ_MEDIA_IMAGES
    grant_one com.google.android.gms android.permission.READ_MEDIA_VIDEO
    grant_one com.google.android.gms android.permission.READ_MEDIA_AUDIO
fi

appops set com.google.android.gms SYSTEM_ALERT_WINDOW allow >/dev/null 2>&1 || true
appops set com.aurora.store REQUEST_INSTALL_PACKAGES allow >/dev/null 2>&1 || true
dumpsys deviceidle whitelist +com.google.android.gms >/dev/null 2>&1 || true
dumpsys deviceidle whitelist +com.android.vending >/dev/null 2>&1 || true
dumpsys deviceidle whitelist +com.aurora.store >/dev/null 2>&1 || true

echo "microG runtime permissions granted"
