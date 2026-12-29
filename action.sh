#!/system/bin/sh

MODDIR=${0%/*}
if [ ! -f "$MODDIR/module.prop" ]; then
    MODDIR=/data/adb/modules/pgem10_palette_manual
fi

PAYLOAD="$MODDIR/payload"
STATE="$MODDIR/state"
CAM=com.oplus.camera
BT=/odm/etc/camera/basictone
CFG=/odm/etc/camera/config/oplus_camera_config
FEATURE=/odm/etc/camera/config/camera_unit_feature_config.protobuf
LUT=/odm/etc/camera/meishe_lut
LUT_CTX=u:object_r:vendor_configs_file:s0

is_on() {
    grep -q " $BT " /proc/self/mountinfo 2>/dev/null \
        && grep -q " $FEATURE " /proc/self/mountinfo 2>/dev/null
}

unmount_all() {
    n=0
    while [ $n -lt 16 ]; do
        umount "$BT" 2>/dev/null || break
        n=$((n + 1))
    done
    n=0
    while [ $n -lt 8 ]; do
        umount "$CFG" 2>/dev/null || break
        n=$((n + 1))
    done
    n=0
    while [ $n -lt 8 ]; do
        umount "$FEATURE" 2>/dev/null || break
        n=$((n + 1))
    done
    n=0
    while [ $n -lt 8 ]; do
        umount "$LUT" 2>/dev/null || break
        n=$((n + 1))
    done
}

mount_all() {
    chcon -R "$LUT_CTX" "$PAYLOAD/basictone" "$PAYLOAD/config/oplus_camera_config" "$PAYLOAD/config/camera_unit_feature_config.protobuf" "$PAYLOAD/meishe_lut" 2>/dev/null
    mount -t none -o bind "$PAYLOAD/basictone" "$BT" || return 1
    mount -t none -o bind "$PAYLOAD/config/oplus_camera_config" "$CFG" || return 1
    mount -t none -o bind "$PAYLOAD/config/camera_unit_feature_config.protobuf" "$FEATURE" || return 1
    mount -t none -o bind "$PAYLOAD/meishe_lut" "$LUT" || return 1
    return 0
}

mode="$1"
if [ -z "$mode" ]; then
    if is_on; then
        mode=off
    else
        mode=on
    fi
fi

case "$mode" in
    status)
        if is_on; then
            echo "调色盘：已开启"
        else
            echo "调色盘：已关闭"
        fi
        exit 0
        ;;
    on)
        am force-stop "$CAM" 2>/dev/null
        unmount_all
        if mount_all; then
            echo on > "$STATE"
            am force-stop "$CAM" 2>/dev/null
            echo "调色盘：已开启（重新打开相机生效）"
            exit 0
        else
            echo off > "$STATE"
            unmount_all
            echo "调色盘：挂载失败，已回滚"
            exit 1
        fi
        ;;
    off)
        am force-stop "$CAM" 2>/dev/null
        unmount_all
        echo off > "$STATE"
        echo "调色盘：已关闭（已恢复 X6 原版，重新打开相机生效）"
        exit 0
        ;;
    *)
        echo "用法: action.sh [on|off|status]"
        exit 2
        ;;
esac
