# Ad Regulator（by dp）

KernelSU / Magisk / APatch 通用的系统级去广告模块。基于 Linux 内核 NFQUEUE 的
流量拦截引擎，配合**完全重写的 WebUI 与安装脚本**，开箱即用。

## 它做什么

- **域名拦截**：通过 iptables mangle OUTPUT + NFQUEUE 检查 53/80/443 端口流量，
  解析 DNS 查询、TLS SNI、HTTP Host，命中规则直接丢弃，全局生效
- **阻止 QUIC**：默认接管并拒绝 UDP 443，防止广告流量绕过
- **应用名单**：全局 + 名单放行，或仅拦截名单内应用（按 UID，共享 UID 一起生效）
- **规则源订阅**：默认 12 个互补来源（AdGuard DNS / Mobile Ads / Tracking、
  EasyList China、oisd small、AdRules、CJX、乘风、anti-AD、AWAvenue、
  HaGeZi Light、banad），可增删、单源测试、内容预览
- **自定义黑白规则**：支持域名与 AdGuard 网络过滤语法，保存即热重载
- **开机自启 / 手动暂停**：策略跨重启保留；默认装完即用
- **安装不限权限**：安装与每次调用前自动修正 `/data/adb` 权限，
  不会再出现「运行目录或映像身份不可用」

## 安装

1. 刷入 `dist/Ad_Regulator.zip`（用 `scripts/make_zip.py` 打包生成），重启
2. 全新安装会自动：写入精简规则源、开启开机自启、关闭 DNS 日志、
   后台同步一次规则（最多等 3 分钟），**同步成功后自动启用拦截**
3. 之后到管理器打开 WebUI 查看状态；所有设置都能在 WebUI 修改
4. 升级安装会完整保留原有规则源与设置

要求：arm64-v8a，Android 12（API 31）及以上。

## 与上游的差异

本项目fork自 [fengwenhua/AD_Killer_By_NFQUEUE](https://github.com/fengwenhua/AD_Killer_By_NFQUEUE)（MIT），
并做了以下重写与修改（by dp）：

| 部分 | 说明 |
| --- | --- |
| WebUI | 完全重写：单文件、零依赖、原生 JS，四页（概览/规则/应用/设置） |
| 安装脚本 | 完全重写：权限自动修正、全新安装默认设置、安装时后台同步 |
| 开机/卸载脚本 | 完全重写：权限兜底、fail-closed 自启策略 |
| 启动包装 `adk.sh` | 新增：每次调用引擎前修正 `/data/adb` 权限 |
| 引擎二进制 | **未改动**，仍为上游 v1.2.17（MIT，见 `module/LICENSE`） |

模块 id、数据目录、二进制文件名保持 `AD_Killer_By_NFQUEUE` 不变
（引擎内部硬编码了这些路径，改名会破坏守护进程识别与升级）。

## 使用要点

- **同步期间不要保存来源**：规则同步或单源测试运行时，保存会被拒绝，
  等概览显示同步完成后再保存
- **来源需全部校验通过才发布**：任一启用的来源下载失败都会保留整份旧规则
- **内置 HaGeZi 项**：不可删除，只能开关和换配方。「完整 Pro」只下载 Pro
  列表；「兼容旧版」额外下载 Fake（假冒/诈骗站点列表）并做差集
- **DNS 查询日志**默认关闭；需要排查时在设置里打开，会记录判定过的域名（仅本机）

## 构建

```sh
python3 scripts/make_zip.py            # 产出 dist/Ad_Regulator.zip
```

## 许可

- NFQUEUE 引擎二进制与其原始实现：© fengwenhua，MIT（见 `module/LICENSE`）
- 本仓库的 WebUI 与脚本：by dp，MIT

模块仅在本机处理流量，不联网上报任何数据；规则源列表见 WebUI「规则」页。
