#!/system/bin/sh
# by dp：启动包装。
# 引擎的所有写操作（安装、保存来源、启停守护、卸载）前有一道安全门禁：
# /data/adb 必须归 root 且组/其他用户不可写。KernelSU 在 umask 0 下创建
# 该目录时可能带上组/其他写位，导致操作被拒绝（“运行目录或映像身份不可用”）。
# 每次调用前先修正权限，再原样转发参数和标准输入。
# 注意：本目录下的二进制文件名不可更改，守护进程识别依赖其文件名。
chmod go-w /data/adb 2>/dev/null
chown 0:0 /data/adb 2>/dev/null
exec /data/adb/modules/AD_Killer_By_NFQUEUE/AD_Killer_By_NFQUEUE "$@"
