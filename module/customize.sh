#!/system/bin/sh
# Ad Regulator（by dp）安装脚本
# 特性：
#   - 安装前自动修正 /data/adb 权限，任何设备直接可装
#   - 全新安装应用默认设置（精简规则源、开机自启、关闭 DNS 日志、12 小时同步）
#   - 安装时后台同步一次规则，同步成功自动启用拦截
#   - 升级安装完整保留原有来源与设置

ui_print " "
ui_print "======================================"
ui_print "    Ad Regulator（by dp）流量拦截引擎"
ui_print "======================================"
ui_print " "

[ "$ARCH" = "arm64" ] || abort "仅支持 arm64-v8a 设备"
case "$API" in ''|*[!0-9]*) abort "无法确定 Android API 版本" ;; esac
[ "$API" -ge 31 ] || abort "需要 Android 12（API 31）或更高版本"

BIN="$MODPATH/AD_Killer_By_NFQUEUE"
DATA=/data/adb/AD_Killer_By_NFQUEUE

# 是否全新安装（已有 state.conf 说明是升级，保留用户设置）
FRESH=1
[ -f "$DATA/state.conf" ] && FRESH=0

ui_print "- 赋予执行权限..."
chmod 755 "$BIN" "$MODPATH/adk.sh" "$MODPATH/service.sh" \
    "$MODPATH/emulated-soft-reboot.sh" "$MODPATH/uninstall.sh" \
    "$MODPATH/post-fs-data.sh" 2>/dev/null

# 权限门禁修正：/data/adb 需归 root 且组/其他不可写。
# 本来就正确的设备上这是空操作。
ui_print "- 运行目录权限: $(stat -c '%a %u:%g' /data/adb 2>/dev/null)"
chown 0:0 /data/adb 2>/dev/null
chmod go-w /data/adb 2>/dev/null
ui_print "- 修正后权限:   $(stat -c '%a %u:%g' /data/adb 2>/dev/null)"

ui_print "- 初始化数据目录..."
"$BIN" --install 2>&1
if [ "$?" -ne 0 ]; then
    ui_print "✗ 初始化失败，诊断信息："
    ui_print "  /data/adb: $(stat -c '%a %u:%g' /data/adb 2>/dev/null)"
    ui_print "  /proc/self/exe: $(readlink /proc/self/exe 2>/dev/null)"
    abort "install failed"
fi

if [ "$FRESH" = "1" ]; then
    ui_print "- 应用默认设置（全新安装）..."

    # 默认规则源：12 个互补来源；内置 HaGeZi（完整 Pro）默认停用
    SAVE_OUT=$(cat <<'SOURCES' | "$BIN" --sources-save 2>&1
# AdGuard DNS filter
https://adguardteam.github.io/AdGuardSDNSFilter/Filters/filter.txt
# AdGuard Mobile Ads filter
https://adguardteam.github.io/AdguardFilters/MobileFilter/sections/adservers.txt
# AdGuard Tracking Protection filter
https://filters.adtidy.org/extension/ublock/filters/3.txt
# EasyList China
https://easylist-downloads.adblockplus.org/easylistchina.txt
# oisd small
https://small.oisd.nl/abp
# AdRules DNS List
https://adrules.top/dns.txt
# CJX's Annoyance List
https://raw.githubusercontent.com/cjx82630/cjxlist/master/cjx-annoyance.txt
# 乘风 视频过滤规则
https://raw.githubusercontent.com/xinggsf/Adblock-Plus-Rule/master/mv.txt
# anti-AD for AdGuard
https://anti-ad.net/adguard.txt
# AWAvenue Ads Rule
https://raw.githubusercontent.com/TG-Twilight/AWAvenue-Ads-Rule/main/AWAvenue-Ads-Rule.txt
# HaGeZi Light DNS Blocklist
https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/light.txt
# 轻量广告拦截规则
https://raw.githubusercontent.com/damengzhu/banad/main/jiekouAD.txt
# disabled: builtin:hagezi-pro
SOURCES
)
    case "$SAVE_OUT" in *'"status":"ok"'*) ;; *) ui_print "  ! 保存默认来源失败: $SAVE_OUT" ;; esac

    # 开机自启 / 关闭 DNS 查询日志 / 同步：并发 6、间隔 12 小时、重试 2 次
    "$BIN" --autostart on >/dev/null 2>&1
    "$BIN" --dev off >/dev/null 2>&1
    "$BIN" --sync-options 6 720 2 >/dev/null 2>&1

    # 安装时同步一次规则（最多等 3 分钟；未完成则转入后台，成功后自动启用）
    ui_print "- 正在同步规则..."
    rm -f "$DATA/install_sync.rc"
    SYNC_SH='rc=0; "$0" --update > "$1" 2>&1 || rc=$?; if [ "$rc" = 0 ]; then sed -i "s/^enabled=false$/enabled=true/; s/^manual_stop=true$/manual_stop=false/" "$3" 2>/dev/null; fi; echo "$rc" > "$2"'
    if command -v setsid >/dev/null 2>&1; then
        setsid sh -c "$SYNC_SH" "$BIN" "$DATA/install_sync.log" "$DATA/install_sync.rc" "$DATA/state.conf" </dev/null >/dev/null 2>&1 &
    else
        sh -c "$SYNC_SH" "$BIN" "$DATA/install_sync.log" "$DATA/install_sync.rc" "$DATA/state.conf" </dev/null >/dev/null 2>&1 &
    fi
    i=0
    while [ ! -f "$DATA/install_sync.rc" ] && [ "$i" -lt 90 ]; do
        sleep 2
        i=$((i + 1))
    done
    if [ -f "$DATA/install_sync.rc" ]; then
        if [ "$(cat "$DATA/install_sync.rc")" = "0" ]; then
            ui_print "  · 规则同步完成，已启用拦截：重启后自动启动"
        else
            ui_print "  · 规则同步失败；重启后到 WebUI 同步规则并启动守护"
        fi
        rm -f "$DATA/install_sync.rc"
    else
        ui_print "  · 规则仍在后台下载（期间不要在 WebUI 保存来源）"
        ui_print "  · 下载完成后会自动启用；重启即可自动启动"
    fi
else
    ui_print "- 升级安装：保留现有规则源与设置"
fi

ui_print "✅ 模块安装完成!"
ui_print "👉 重启后生效；所有设置都能在 WebUI 里改"
