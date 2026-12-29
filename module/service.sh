#!/system/bin/sh
# 开机自启脚本；state.conf 的 autostart / enabled / manual_stop 决定是否启动。
MODDIR=${0%/*}
DATA_DIR=${ADK_MVP_DATA_DIR:-/data/adb/ADK_MVP}
STATE_CONF="$DATA_DIR/config/state.conf"

# 重启后同样收紧数据目录父级写权限，确保同步/保存等写入租约可用。
chmod go-w /data/adb 2>/dev/null

"$MODDIR/adk_mvp" --prepare-reboot >/dev/null 2>&1 || exit 1

should_autostart() {
    boot_autostart=$(sed -n 's/^autostart=//p' "$STATE_CONF" 2>/dev/null) || return 1
    case "$boot_autostart" in
        true|1) ;;
        *) return 1 ;;
    esac
    boot_enabled=$(sed -n 's/^enabled=//p' "$STATE_CONF" 2>/dev/null) || return 1
    case "$boot_enabled" in
        true|1) ;;
        *) return 1 ;;
    esac
    boot_manual_stop=$(sed -n 's/^manual_stop=//p' "$STATE_CONF" 2>/dev/null) || return 1
    case "$boot_manual_stop" in
        ''|false|0) return 0 ;;
        *) return 1 ;;
    esac
}

should_autostart || exit 0

i=0
until [ "$(getprop sys.boot_completed)" = "1" ]; do
    sleep 1
    i=$((i + 1))
    [ "$i" -ge 180 ] && exit 0
done

should_autostart || exit 0

chmod 755 "$MODDIR/adk_mvp"
"$MODDIR/adk_mvp" --start-boot >/dev/null 2>&1
