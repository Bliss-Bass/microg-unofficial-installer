#!/system/bin/sh
# Install the unofficial microG backend APKs as priv-apps.
# Keep the original NOGAPPS / ale5000 signatures.
set -e

SRC="$(cd "$(dirname "$0")" && pwd)"
SDK="$(getprop ro.build.version.sdk)"
SDK="${SDK:-0}"

remount_rw() {
    mount -o remount,rw / 2>/dev/null || true
    mount -o remount,rw /system 2>/dev/null || true
    mount -o remount,rw /system_ext 2>/dev/null || true
    mount -o remount,rw /product 2>/dev/null || true
}

install_priv() {
    pkg_dir="$1"
    apk_name="$2"
    mkdir -p "/system/priv-app/$pkg_dir"
    chmod 755 "/system/priv-app/$pkg_dir"
    cp -f "$SRC/$apk_name" "/system/priv-app/$pkg_dir/$apk_name"
    chmod 644 "/system/priv-app/$pkg_dir/$apk_name"
    chown root:root "/system/priv-app/$pkg_dir/$apk_name" 2>/dev/null || true
}

install_app() {
    pkg_dir="$1"
    apk_name="$2"
    mkdir -p "/system/app/$pkg_dir"
    chmod 755 "/system/app/$pkg_dir"
    cp -f "$SRC/$apk_name" "/system/app/$pkg_dir/$apk_name"
    chmod 644 "/system/app/$pkg_dir/$apk_name"
    chown root:root "/system/app/$pkg_dir/$apk_name" 2>/dev/null || true
}

install_etc() {
    src_name="$1"
    dest_dir="$2"
    mkdir -p "/system/etc/$dest_dir"
    chmod 755 "/system/etc/$dest_dir"
    cp -f "$SRC/$src_name" "/system/etc/$dest_dir/$src_name"
    chmod 644 "/system/etc/$dest_dir/$src_name"
}

# The unofficial installer leaves API-gated permissions as XML comments.
# Expand them for this device before PackageManager reads the files.
expand_perm_placeholders() {
    file="$1"
    kind="$2"
    [ -f "$file" ] || return 0

    replace_placeholder() {
        token="$1"
        min_sdk="$2"
        [ "$SDK" -ge "$min_sdk" ] || return 0
        if [ "$kind" = "default-permissions" ]; then
            repl="<permission name=\"android.permission.${token}\" fixed=\"false\" />"
            if [ "$token" = "ACCESS_BACKGROUND_LOCATION" ]; then
                repl="<permission name=\"android.permission.${token}\" fixed=\"false\" whitelisted=\"true\" />"
            fi
        else
            repl="<permission name=\"android.permission.${token}\" />"
        fi
        sed -i "s|<!-- %${token}% -->|${repl}|g" "$file"
    }

    replace_placeholder ACCESS_BACKGROUND_LOCATION 29
    replace_placeholder BLUETOOTH_ADVERTISE 31
    replace_placeholder BLUETOOTH_CONNECT 31
    replace_placeholder BLUETOOTH_SCAN 31
    replace_placeholder POST_NOTIFICATIONS 33
    replace_placeholder FAKE_PACKAGE_SIGNATURE 23
}

remount_rw
install_priv GmsCore GmsCore.apk
install_priv FakeStore FakeStore.apk
install_priv GsfProxy GsfProxy.apk
install_app AuroraStore AuroraStore.apk

TMP_XML="/data/local/tmp/microg-perm-xml"
mkdir -p "$TMP_XML"
cp -f "$SRC/privapp-permissions-GmsCore.xml" "$TMP_XML/"
cp -f "$SRC/privapp-permissions-FakeStore.xml" "$TMP_XML/"
cp -f "$SRC/default-permissions-GmsCore.xml" "$TMP_XML/"
cp -f "$SRC/default-permissions-FakeStore.xml" "$TMP_XML/"
expand_perm_placeholders "$TMP_XML/privapp-permissions-GmsCore.xml" privapp-permissions
expand_perm_placeholders "$TMP_XML/privapp-permissions-FakeStore.xml" privapp-permissions
expand_perm_placeholders "$TMP_XML/default-permissions-GmsCore.xml" default-permissions
expand_perm_placeholders "$TMP_XML/default-permissions-FakeStore.xml" default-permissions

install_etc_from() {
    src_path="$1"
    dest_dir="$2"
    dest_name="$3"
    mkdir -p "/system/etc/$dest_dir"
    chmod 755 "/system/etc/$dest_dir"
    cp -f "$src_path" "/system/etc/$dest_dir/$dest_name"
    chmod 644 "/system/etc/$dest_dir/$dest_name"
}

install_etc_from "$TMP_XML/privapp-permissions-GmsCore.xml" permissions privapp-permissions-GmsCore.xml
install_etc_from "$TMP_XML/privapp-permissions-FakeStore.xml" permissions privapp-permissions-FakeStore.xml
install_etc_from "$TMP_XML/default-permissions-GmsCore.xml" default-permissions default-permissions-GmsCore.xml
install_etc_from "$TMP_XML/default-permissions-FakeStore.xml" default-permissions default-permissions-FakeStore.xml
rm -rf "$TMP_XML"

if [ -f "$SRC/google.xml" ]; then
    mkdir -p /system/etc/sysconfig
    chmod 755 /system/etc/sysconfig
    cp -f "$SRC/google.xml" /system/etc/sysconfig/google.xml
    chmod 644 /system/etc/sysconfig/google.xml
fi

mkdir -p /system/etc/microg /system/etc/init
chmod 755 /system/etc/microg /system/etc/init
cp -f "$SRC/grant.sh" /system/etc/microg/grant.sh
chmod 755 /system/etc/microg/grant.sh
cp -f "$SRC/microg_store.rc" /system/etc/init/microg_store.rc
chmod 644 /system/etc/init/microg_store.rc

# Reinstall / already-scanned packages can be granted immediately.
if [ -x /system/etc/microg/grant.sh ]; then
    /system/bin/sh /system/etc/microg/grant.sh || true
fi

sync
echo "App Store Backend installed; reboot to finish package scan and grants"
