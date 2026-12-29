# v1.3.6

- 单一 Hosts 模式：删除 AdGuard 分类与双模式切换，Hosts / AdGuard 格式来源统一归一化为唯一规则库（黑 129 万条量级、后缀匹配与 @@ 白名单保留）
- 适配 SingBox eBPF 假 IP 回环：mangle 主链新增 127.0.0.2–127.255.255.254 的 DNS / TLS / HTTP 拦截规则，保留 127.0.0.1 本机服务，不改动 SingBox 配置
- 修复规则 generation 解析路径、假 IP DNS 快速响应告警、IPv6 链不支持 IPv4 假 IP 规则导致的启动失败
- 移除 WebUI 品牌文案与规则模式说明；同步更新主链校验器与 iptables 测试
- 体积优化：-Os -flto --gc-sections -s，二进制约 1.9MB，安装包约 989KB；安装包不再携带默认规则种子

**升级保留规则、来源、应用名单和设置。** 安装后请软重启，再在 WebUI 同步一次规则并启动守护。
