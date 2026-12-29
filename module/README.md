# Ad Regulator MVP 模块

模块 ID `ADK_MVP`，使用完整 Ad Killer NFQUEUE 引擎，原版 WebUI 位于 `webroot/index.html`。

- 数据目录：`/data/adb/ADK_MVP`
- 配置：`config/`
- 规则：`rules/`（`hosts_rules.gz`、`adguard_rules.gz`、`rulesets/`、`rules.current`）
- 运行文件：`run/`
- 日志：`logs/`（`engine.log`、`dns_query.log`）
- 任务：`jobs/`
- 临时文件：`tmp/`

安装脚本会调用 `adk_mvp --install` 自动迁移旧版 MVP 数据并生成默认配置。请勿与上游
`AD_Killer_By_NFQUEUE` 同时启用。
