#!/system/bin/sh
ui_print " "
ui_print "======================================"
ui_print "   Ad Regulator MVP (Ad Killer 引擎)   "
ui_print "======================================"
ui_print " "

[ "$ARCH" = "arm64" ] || abort "Ad Regulator MVP requires arm64-v8a"
case "$API" in
    ''|*[!0-9]*) abort "Cannot determine Android API level" ;;
esac
[ "$API" -ge 31 ] || abort "Ad Regulator MVP requires Android 12 (API 31) or newer"

# 上游写入租约要求数据目录父级不可被组/其他用户写入。
# 部分管理器刷入时会把 /data/adb 临时放开为 777，仅移除写位而不改属主。
chmod go-w /data/adb 2>/dev/null

chmod 755 "$MODPATH/adk_mvp" "$MODPATH/adk.sh" "$MODPATH/service.sh" \
    "$MODPATH/emulated-soft-reboot.sh" "$MODPATH/uninstall.sh" 2>/dev/null
chmod 644 "$MODPATH/module.prop" "$MODPATH/webroot/index.html" \
    "$MODPATH/default_sources.txt" "$MODPATH/default_whitelist.txt" 2>/dev/null

DATA_DIR=/data/adb/ADK_MVP
mkdir -p "$DATA_DIR/config" "$DATA_DIR/rules" "$DATA_DIR/run" \
    "$DATA_DIR/logs" "$DATA_DIR/jobs" "$DATA_DIR/tmp" 2>/dev/null
chmod 700 "$DATA_DIR" "$DATA_DIR/config" "$DATA_DIR/rules" "$DATA_DIR/run" \
    "$DATA_DIR/logs" "$DATA_DIR/jobs" "$DATA_DIR/tmp" 2>/dev/null
chown 0:0 "$DATA_DIR" "$DATA_DIR/config" "$DATA_DIR/rules" "$DATA_DIR/run" \
    "$DATA_DIR/logs" "$DATA_DIR/jobs" "$DATA_DIR/tmp" 2>/dev/null

# 首次安装写入默认来源；保留旧版已有来源列表。
if [ ! -s "$DATA_DIR/config/update_sources.txt" ] && [ -s "$MODPATH/default_sources.txt" ]; then
    cp -f "$MODPATH/default_sources.txt" "$DATA_DIR/config/update_sources.txt" 2>/dev/null
fi
# 首次安装写入配置；source_defaults_version=3 阻止上游 --install 注入额外默认来源。
if [ ! -f "$DATA_DIR/config/state.conf" ]; then
    printf 'version=2\nsource_defaults_version=3\nsync_concurrency=10\nsync_interval_minutes=720\nsync_retries=5\nmode=1\nscope=0\ndev_mode=true\nblock_quic=true\nautostart=true\nenabled=true\nmanual_stop=false\nupdated_at=0\n' \
        > "$DATA_DIR/config/state.conf" 2>/dev/null
    chmod 600 "$DATA_DIR/config/state.conf" 2>/dev/null
    chown 0:0 "$DATA_DIR/config/state.conf" 2>/dev/null
fi

# 运行安装核心：创建子目录并迁移旧版 MVP 数据（含 rules.txt -> gzip）。
"$MODPATH/adk_mvp" --install
EXIT_CODE=$?
if [ "$EXIT_CODE" -ne 0 ]; then
    abort "install failed ($EXIT_CODE)"
fi

# 首次安装写入默认登录白名单；已有自定义规则保持不变。
if [ ! -s "$DATA_DIR/config/custom_rules.txt" ] && [ -s "$MODPATH/default_whitelist.txt" ]; then
    cp -f "$MODPATH/default_whitelist.txt" "$DATA_DIR/config/custom_rules.txt" 2>/dev/null
fi
for name in custom_rules.txt app_whitelist.txt app_intercept.txt; do
    [ -f "$DATA_DIR/config/$name" ] || : > "$DATA_DIR/config/$name" 2>/dev/null
    chmod 600 "$DATA_DIR/config/$name" 2>/dev/null
    chown 0:0 "$DATA_DIR/config/$name" 2>/dev/null
done

ui_print "Ad Regulator MVP (Ad Killer 引擎) 已安装。"
ui_print "数据目录: $DATA_DIR (config/rules/run/logs/jobs/tmp)"
ui_print "原版完整 WebUI 已启用；请勿同时启用上游 AD_Killer_By_NFQUEUE 模块。"
