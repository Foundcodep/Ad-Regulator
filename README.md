# Ad Regulator（by dp）

KernelSU / Magisk / APatch 通用的系统级去广告模块。基于 Linux 内核 NFQUEUE 的
流量拦截引擎，配合**完全重写的 WebUI 与安装脚本**，开箱即用。

## 它做什么

- **域名拦截**：通过 iptables mangle OUTPUT + NFQUEUE 检查 53/80/443 端口流量，
  解析 DNS 查询、TLS SNI、HTTP Host，命中规则直接丢弃，全局生效
- **阻止 QUIC**：默认接管并拒绝 UDP 443，防止广告流量绕过
- **应用名单**：全局 + 名单放行，或仅拦截名单内应用（按 UID，共享 UID 一起生效）
- **规则源订阅**：默认 14 个强力来源（1Hosts Xtra、HaGeZi Pro++、oisd Big、
  AdGuard DNS / Mobile Ads / Tracking、AdRules、anti-AD、EasyList China、
  StevenBlack、AWAvenue、乘风、CJX、banad），实测去重后约 128 万条规则；
  可增删、单源测试、内容预览，规则页还提供「强力预设」一键载入
- **内置 HaGeZi 处理**：WebUI 隐藏内置 HaGeZi 条目，保存来源时自动写入
  `# disabled: builtin:hagezi-pro`，不再下载 Pro/Fake 差集
- **自定义黑白规则**：支持域名与 AdGuard 网络过滤语法，保存即热重载
- **开机自启 / 手动暂停**：策略跨重启保留；默认装完即用
- **安装不限权限**：安装与每次调用前自动修正 `/data/adb` 权限，
  不会再出现「运行目录或映像身份不可用」

## 安装

1. 刷入 `dist/Ad_Regulator.zip`（用 `scripts/make_zip.py` 打包生成），重启
2. 全新安装会自动：写入强力规则源、开启开机自启、关闭 DNS 日志、
   后台同步一次规则（最多等 3 分钟），**同步成功后自动启用拦截**
3. 之后到管理器打开 WebUI 查看状态；所有设置都能在 WebUI 修改
4. 升级安装会保留原有规则源与设置；若来源仍是旧版默认 12 源且未做改动，
   会自动迁移到强力预设

要求：arm64-v8a，Android 12（API 31）及以上。

## 与上游的差异

本项目fork自 [fengwenhua/AD_Killer_By_NFQUEUE](https://github.com/fengwenhua/AD_Killer_By_NFQUEUE)（MIT），
并做了以下重写与修改（by dp）：

| 部分 | 说明 |
| --- | --- |
| WebUI | 完全重写：单文件、零依赖、原生 JS，四页（概览/规则/应用/设置）；命中统计按 `metrics.status/owner_verified` 显示，未知显示 `—`，并显示 DNS/TLS 包计数 |
| 安装脚本 | 完全重写：权限自动修正、全新安装强力规则源、安装时后台同步；升级时若仍是旧版默认 12 源则自动迁移到强力预设 |
| 开机/卸载脚本 | 完全重写：权限兜底、fail-closed 自启策略 |
| 启动包装 `adk.sh` | 新增：每次调用引擎前修正 `/data/adb` 权限 |
| 引擎二进制 | **未改动**，仍为上游 v1.2.17（MIT，见 `module/LICENSE`） |

模块 id、数据目录、二进制文件名保持 `AD_Killer_By_NFQUEUE` 不变
（引擎内部硬编码了这些路径，改名会破坏守护进程识别与升级）。

## 使用要点

- **同步期间不要保存来源**：规则同步或单源测试运行时，保存会被拒绝，
  等概览显示同步完成后再保存
- **来源需全部校验通过才发布**：任一启用的来源下载失败都会保留整份旧规则
- **内置 HaGeZi 项**：引擎仍会保留该条目（只能禁用），
  但 WebUI 已隐藏，保存来源时自动停用；「强力预设」默认写入停用的
  `builtin:hagezi-pro`，不再下载 Pro/Fake 差集
- **强力预设**：规则页「强力预设」会替换为 14 个默认来源，保留你手动添加的
  其他来源；保存后到概览同步即可生效
- **命中统计**：只展示已核实的当前守护数据；缺失/未核实/过期显示 `—` 或
  保留上次记录并标注，不再把未知显示成 0。概览同时显示 DNS/TLS 已检查包数，
  方便判断是规则未命中还是流量没进入引擎
- **DNS 查询日志**默认关闭；需要排查时在设置里打开，会记录判定过的域名（仅本机）

## v1.2.18 更新

- 默认规则源升级为 14 源强力组合：1Hosts Xtra、HaGeZi Pro++、oisd Big、
  AdGuard DNS/Mobile/Tracking、AdRules、anti-AD、EasyList China、StevenBlack、
  AWAvenue、乘风、CJX、banad；实测去重后约 128 万条规则（2026-12-28）。
- 内置 HaGeZi Pro − Fake 从 WebUI 隐藏，保存来源时自动停用；全新安装默认
  写入停用的 `builtin:hagezi-pro`。
- 升级安装时，如果来源仍是旧版默认 12 源且全部启用、没有额外来源，会自动
  迁移到强力预设；自定义过来源则保持不变。
- 修复命中统计显示：校验 `metrics.status`、`owner_verified`、`owner_pid`，
  未知显示 `—`；新增 DNS/TLS 包计数与“流量未进入引擎”的提示。
- 引擎二进制保持上游 v1.2.17 不变。

## 构建

```sh
python3 scripts/make_zip.py            # 产出 dist/Ad_Regulator.zip
```

## 许可

- NFQUEUE 引擎二进制与其原始实现：© fengwenhua，MIT（见 `module/LICENSE`）
- 本仓库的 WebUI 与脚本：by dp，MIT

模块仅在本机处理流量，不联网上报任何数据；规则源列表见 WebUI「规则」页。
