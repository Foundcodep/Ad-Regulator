#!/system/bin/sh
# 升级保留数据；卸载由二进制验证后删除数据目录。
MODDIR="${0%/*}"
BIN="$MODDIR/adk_mvp"
if [ -x "$BIN" ]; then
    "$BIN" --uninstall
    result=$?
    if [ "$result" -eq 0 ]; then exit 0; fi
    echo "ADK_MVP 卸载未完成，数据可能保留。请检查上方诊断。" >&2
    if [ "$result" -ne 126 ] && [ "$result" -ne 127 ]; then exit "$result"; fi
fi
echo "ADK_MVP 二进制缺失或无法执行，保留数据并返回失败，请重新安装匹配版本后重试卸载。" >&2
if command -v timeout >/dev/null 2>&1; then
    for tb in iptables ip6tables; do
        echo "[$tb] 只读路由诊断" >&2
        timeout 3 "$tb" -w 1 -t mangle -S 2>&1 || echo "[$tb] 查询失败，状态未知" >&2
    done
fi
exit 1
