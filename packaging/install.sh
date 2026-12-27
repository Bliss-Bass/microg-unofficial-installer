#!/system/bin/sh
# Install the unofficial microG backend APKs as priv-apps.
# Keep the original NOGAPPS / ale5000 signatures.
set -e

SRC="$(cd "$(dirname "$0")" && pwd)"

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

install_etc() {
    src_name="$1"
    dest_dir="$2"
    mkdir -p "/system/etc/$dest_dir"
    chmod 755 "/system/etc/$dest_dir"
    cp -f "$SRC/$src_name" "/system/etc/$dest_dir/$src_name"
    chmod 644 "/system/etc/$dest_dir/$src_name"
}

remount_rw
install_priv GmsCore GmsCore.apk
install_priv FakeStore FakeStore.apk
install_priv GsfProxy GsfProxy.apk
install_etc privapp-permissions-GmsCore.xml permissions
install_etc privapp-permissions-FakeStore.xml permissions
install_etc default-permissions-GmsCore.xml default-permissions
install_etc default-permissions-FakeStore.xml default-permissions
sync
echo "App Store Backend installed; reboot to finish package scan"
