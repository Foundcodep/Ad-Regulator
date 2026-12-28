#!/system/bin/sh
# 开机最早阶段修正 /data/adb 权限：引擎所有写操作的安全门禁要求
# 该目录归 root 且组/其他用户不可写，KernelSU 在 umask 0 下创建时可能带写位。
chmod go-w /data/adb 2>/dev/null
chown 0:0 /data/adb 2>/dev/null
