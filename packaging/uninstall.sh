#!/system/bin/sh
# Remove the store-installed microG priv-apps and permission extras.
set -e

remount_rw() {
    mount -o remount,rw / 2>/dev/null || true
    mount -o remount,rw /system 2>/dev/null || true
    mount -o remount,rw /system_ext 2>/dev/null || true
    mount -o remount,rw /product 2>/dev/null || true
}

remount_rw
rm -rf /system/priv-app/GmsCore /system/priv-app/FakeStore /system/priv-app/GsfProxy
rm -rf /system/app/AuroraStore
pm uninstall com.aurora.store >/dev/null 2>&1 || true
rm -f /system/etc/permissions/privapp-permissions-GmsCore.xml
rm -f /system/etc/permissions/privapp-permissions-FakeStore.xml
rm -f /system/etc/default-permissions/default-permissions-GmsCore.xml
rm -f /system/etc/default-permissions/default-permissions-FakeStore.xml
rm -f /system/etc/sysconfig/google.xml
rm -f /system/etc/microg/grant.sh
rmdir /system/etc/microg 2>/dev/null || true
rm -f /system/etc/init/microg_store.rc
sync
echo "App Store Backend uninstalled; reboot to finish package scan"
