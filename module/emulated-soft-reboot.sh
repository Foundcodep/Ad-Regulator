#!/system/bin/sh
# KernelSU 软重启前调用：释放本模块的队列与路由。不修改暂停或自启策略。
MODDIR=${0%/*}
chmod go-w /data/adb 2>/dev/null
chown 0:0 /data/adb 2>/dev/null
"$MODDIR/AD_Killer_By_NFQUEUE" --prepare-reboot
