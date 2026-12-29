# Ad Regulator MVP（完整 Ad Killer 引擎版）

模块 ID：`ADK_MVP`，数据目录：`/data/adb/ADK_MVP`。本版把 MVP 的简化后端替换为上游
`AD_Killer_By_NFQUEUE` 的完整引擎，并保留 ADK_MVP 的独立模块身份、数据目录和分区布局。

## 与上游对齐的能力

- 双 NFQUEUE 队列：queue 0 = DNS（TCP/UDP 53），queue 1 = HTTP/TLS（TCP 80/443）
- 解析 DNS QNAME、TLS ClientHello SNI、HTTP Host；支持 TCP 分片重组与 DNS over TCP
- `connmark` 连接级分类：首包判定后后续包直接 RETURN/DROP，避免重复入队
- 命中后快速返回 NXDOMAIN / TCP RST / QUIC ICMP 不可达，不等待静默丢包超时
- 不可变规则 generation（`rules/rulesets/` + `rules/rules.current`）与原子热切换
- 规则同步：并发、间隔、重试、单源校验、完整发布、来源缓存、任务状态与日志分页、来源预览/测试
- 应用名单、作用域切换（全局 / 仅名单应用）、自定义规则编辑、自动启动、DNS 日志
- `--prepare-reboot` 生命周期清理与卸载前安全校验
- 原版完整 Ad Killer WebUI（概览 / 应用名单 / 规则管理 / 设置）
- 完整模块 CLI：`--status`、`--start`、`--stop`、`--reload`、`--update*`、`--config-*`、
  `--apps-apply`、`--scope`、`--mode`、`--quic`、`--dev`、`--diagnose`、`--sync-*` 等
- 不设 UID 0 放行：上游引擎同样检查 root 进程（包括透明代理）出站的 DNS/TCP 流量

## 相对上游的适配与优化

- **单一 Hosts 模式**：删除 `Hosts + AdGuard` 模式切换与 AdGuard 分类文件的内容；
  同步时把 Hosts 格式与 AdGuard 格式来源的规范化域名规则合并进唯一
  `rules/hosts_rules.gz`，因此后缀匹配（`||domain^`）与 `@@` 白名单能力保留，
  规则量级不下降。`--mode 2` 会返回错误，`--mode 1` 兼容保留。
- `adguard_rules.gz` 仅作为兼容占位写入注释头，引擎不再加载它。
- 模块 ID、二进制名、守护进程名、锁名和安装/卸载校验改为 `ADK_MVP` / `adk_mvp` / `adk_mvpd`
- 数据目录改为分区布局，WebUI 与后端接口路径同步适配（见下）
- `--install` 自动迁移旧版 Ad Regulator MVP（v0.8.x）数据：
  - `rules.txt` 转换为 `rules/hosts_rules.gz` 与 `rules/adguard_rules.gz`
  - 配置迁移到 `config/`，日志迁移到 `logs/`，旧任务目录清理
  - 保留用户已有的 `update_sources.txt`，并写入 `source_defaults_version=3` 防止上游安装逻辑覆盖
- 内置默认来源 `default_sources.txt`；为对齐上游并控制体积，安装包不再携带默认规则种子，全新安装后需先同步一次规则再启动
- 设备无 libcurl/curl/GNU wget 时，规则下载与来源预览自动回退到 busybox wget
- 修复守护进程识别对二进制名的依赖，避免状态误报未运行

## 数据目录布局

```text
/data/adb/ADK_MVP/
├── config/     state.conf, adblock_mode.txt, update_sources.txt,
│               custom_rules.txt, app_whitelist.txt, app_intercept.txt
├── rules/      hosts_rules.gz, adguard_rules.gz, rules.current, rulesets/,
│               source_cache/, rule_stats.conf, source_stats.conf
├── run/        daemon.pid, runtime.state, metrics.conf, apply.state, locks
├── logs/       engine.log, dns_query.log
├── jobs/       同步与更新任务（update-*.state/.log/.lease/.progress）
└── tmp/        下载临时文件、规则生成 staging、模块更新临时目录
```

## 构建与打包

```sh
g++ -std=c++17 -Os -flto -fvisibility=hidden -ffunction-sections -fdata-sections \
  -Wl,--gc-sections -Wl,-s -pthread -Isrc \
  -DADK_MVP_DISABLE_LIBCURL \
  -DMODULE_VERSION='"1.3.6"' -DMODULE_VERSION_CODE=13806 \
  -DMODULE_RELEASE_CHANNEL='"stable"' -static \
  -o build/adk_mvp src/*.cpp -lz -ldl -lpthread

cd frontend && npm run build && cd ..
mkdir -p build/module_stage
cp -a module/. build/module_stage/
cp build/adk_mvp build/module_stage/adk_mvp
chmod 755 build/module_stage/adk_mvp build/module_stage/*.sh
python3 scripts/package_module.py build/module_stage build/adk_mvp_module.zip
```

## 与 eBPF 透明代理共存

SingBox 的 `ebpf-in` 在 socket 层把应用连接重定向到 127.x 回环假 IP，原有只在
TCP 80/443、UDP 53 上的 NFQUEUE 规则会被绕过，导致拦截失效。引擎现在在同一
mangle 主链中额外接管 `127.0.0.2-127.255.255.254` 的 UDP DNS 与 TCP TLS/HTTP，
并保持 `127.0.0.1` 本机服务不受影响；不需要修改 SingBox 配置。

## 体积说明

上游用 Android NDK clang 动态链接 bionic，并启用 `-static-libstdc++`、`--gc-sections`，二进制不足 1MB。
本环境没有 NDK，使用静态 glibc 构建，初始约 3.7MB；改用 `-Os -flto -ffunction-sections -fdata-sections --gc-sections -s`
并移除 595KB 默认规则种子后，二进制约 1.98MB，ZIP 约 1MB 以内。

## 注意事项

- 请勿与上游 `AD_Killer_By_NFQUEUE` 模块同时启用：两者都会挂载系统级 NFQUEUE 拦截链。
- 如果设备同时使用 SingBox eBPF 全局代理，完整引擎会检查代理自身出站流量；无需关闭透明代理。
- 本版模块自更新功能仍保留上游仓库检查逻辑；因模块 ID 不同，上游安装包不会通过本模块的
  包身份校验，不会覆盖 ADK_MVP。
- 首次升级后若旧版 MVP 在运行，请先停止旧进程，再通过模块安装器刷入本包或运行 `--install`。
- 完整引擎的写入租约要求 `/data/adb` 不被组或其他用户写入。部分管理器的 WebUI/安装流程
  会把该目录重置为 777，导致保存、同步报“运行目录或映像身份不可用”。本版除安装/开机脚本外，
  每条写入命令在租约失败时也会自动移除 `/data/adb` 的组/其他写位并重试一次，无需重新刷入或重启。
- 静态二进制在没有 `/etc/localtime` 的 Android 启动环境中默认使用 UTC；模块启动时会从
  系统 `date +%z` 读取设备当前时区偏移，设置固定偏移的 TZ，日志时间与手机本地时间一致。
- 引擎日志和 DNS 拦截日志采用固定文件名覆盖写入，达到 2 MiB 后清空重写，不再生成
  `.log.1` / `.log.2` 滚动副本。
- 同步任务记录只保留最近 1 份已完成记录，启动新同步前清理更早的历史任务文件。
