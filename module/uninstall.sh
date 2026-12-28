#!/system/bin/sh
# 卸载由引擎自身核验并清理；核验不过就保留数据退出，绝不盲删。
MODDIR=${0%/*}
chmod go-w /data/adb 2>/dev/null
chown 0:0 /data/adb 2>/dev/null
BIN="$MODDIR/AD_Killer_By_NFQUEUE"
if [ -x "$BIN" ]; then
    "$BIN" --uninstall
    result=$?
    [ "$result" -eq 0 ] && exit 0
    echo "Ad Regulator 卸载未完成（退出码 $result），数据保留" >&2
    exit "$result"
fi
echo "引擎二进制缺失，无法核验清理，数据保留" >&2
exit 1
