#!/system/bin/sh

MODDIR=${0%/*}
if [ ! -f "$MODDIR/module.prop" ]; then
    MODDIR=/data/adb/modules/pgem10_palette_manual
fi

STATE="$MODDIR/state"
[ -f "$STATE" ] || exit 0
[ "$(cat "$STATE" 2>/dev/null)" = "on" ] || exit 0

n=0
while [ $n -lt 30 ] && [ ! -d /odm/etc/camera ]; do
    sleep 1
    n=$((n + 1))
done

sh "$MODDIR/action.sh" on >/dev/null 2>&1
