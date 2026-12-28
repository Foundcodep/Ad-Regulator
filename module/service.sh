#!/system/bin/sh
# AD Killer（by dp）开机自启脚本
# 策略：默认不自启；仅当 autostart=true 且 enabled=true 且未手动暂停时启动。
# 任何字段缺失或值异常都视为不启动（fail-closed），不接管网络。

MODDIR=${0%/*}

# 权限门禁兜底：开机最早修正 /data/adb 写位
chmod go-w /data/adb 2>/dev/null
chown 0:0 /data/adb 2>/dev/null

# 软重启场景下先与旧实例和解，失败则放弃本次接管
"$MODDIR/AD_Killer_By_NFQUEUE" --prepare-reboot >/dev/null 2>&1 || exit 1

STATE_CONF=/data/adb/AD_Killer_By_NFQUEUE/state.conf
should_autostart() {
    v_autostart=$(sed -n 's/^autostart=//p' "$STATE_CONF" 2>/dev/null) || return 1
    case "$v_autostart" in true|1) ;; *) return 1 ;; esac
    v_enabled=$(sed -n 's/^enabled=//p' "$STATE_CONF" 2>/dev/null) || return 1
    case "$v_enabled" in true|1) ;; *) return 1 ;; esac
    v_manual=$(sed -n 's/^manual_stop=//p' "$STATE_CONF" 2>/dev/null) || return 1
    case "$v_manual" in ''|false|0) return 0 ;; *) return 1 ;; esac
}

should_autostart || exit 0

# 等待 Android 启动完成，最多 180 秒
i=0
until [ "$(getprop sys.boot_completed)" = "1" ]; do
    sleep 1
    i=$((i + 1))
    [ "$i" -ge 180 ] && exit 0
done

# 等待期间设置可能被 WebUI 改动，启动前再核对一次
should_autostart || exit 0

chmod 755 "$MODDIR/AD_Killer_By_NFQUEUE"
"$MODDIR/AD_Killer_By_NFQUEUE" --start-boot >/dev/null 2>&1
