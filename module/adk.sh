#!/system/bin/sh
# 兼容包装脚本：直接转发到完整引擎。
MODDIR=${0%/*}
[ "$MODDIR" = "$0" ] && MODDIR=.
exec "$MODDIR/adk_mvp" "$@"
