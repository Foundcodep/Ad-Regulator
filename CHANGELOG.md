# v1.3.12

- 引擎防火墙接管 SingBox eBPF 劫持的回环监听端口（UDP 53/37529/36621 → DNS 队列，TCP 37529/36621/12306 → TLS/HTTP 队列），被拦域名在 fakeip 应答产生前即由引擎 NXDOMAIN 终结
- DNS 快速响应支持非 53 目的端口（回复源端口与请求目的端口一致）
- SingBox 不再承担任何去广告职责：只保留代理分流与免流；彻底移除其“广告拦截”规则集与残留 DNS 拦截
- 同步移除 SingBox 配置中的“我不免流”分支（仅保留免流与全局模式）

# v1.3.11

- 自定义黑白名单优先级最高：自定义白名单 > 自定义黑名单 > 来源自带 @@ 白名单 > 来源黑名单
- 手动加入黑名单的广告域不再被来源自带 @@ 放行规则覆盖（例如 anti-AD 放行的 ad.10010.com、app.adjust.com、log.mmstat.com 等）
- 规则统计新增 custom_black / custom_white 计数，规则页可区分自定义层与来源层

# v1.3.10

- 默认规则源新增 2 个国内来源：anti-AD AdGuard 版、AWAvenue Only.Ads，均使用引擎原生 AdGuard 后辍格式
- 随包附带默认登录/认证白名单 `default_whitelist.txt`，首次安装时写入自定义规则，避免 anti-AD / AWAvenue 误拦微信、QQ、抖音、支付宝、运营商和 hCaptcha 验证码域名
- 旧用户升级时保留现有来源与自定义规则，不覆盖已有配置
- 来源自带的 @@ 白名单继续随同步自动合并

# v1.3.9

- 修复在线更新“更新状态待核实、无法下载”：同版本稳定版被后端明确拒绝时不再被误判为“后台任务结果未知”，不再锁死更新入口
- 当前已是最新版本时点击更新会给出明确提示，不再派发无效任务
- 保留 v1.3.8 的 HaGeZi 内置来源彻底移除与来源 @@ 白名单自动合并

# v1.3.8

- 彻底移除内置 HaGeZi Pro / HaGeZi Pro − Fake 来源：不再出现在来源列表、WebUI 和同步流程
- 默认安装来源与内置规则配方改为 6 个保守规则源（StevenBlack、AdGuard DNS / Mobile Ads / Tracking、EasyList China、乘风视频规则）
- 来源自带的 @@ 白名单继续随同步合并进统一规则库；新增来源白名单计数（规则页显示“当前生效白名单 N 条，其中来源 M 条”）
- 修复构建脚本、发布元数据、校验脚本与测试中残留的旧模块名

# v1.3.7

- WebUI 设置页新增“模块更新”入口：可检查 GitHub Release、下载并校验安装包、交由根管理器安装
- 在线更新源指向本仓库 Foundcodep/Ad-Regulator，安装包资产名为 ADK_MVP-v<版本>.zip
- 支持稳定版（update.json）与预览版（GitHub Releases API）两种检查通道
- 默认安装来源与推荐来源改为 6 个保守规则源，避免激进列表误拦微信/QQ/抖音/支付宝等登录与认证域名
- 补齐 module.prop 的 updateJson（Foundcodep/Ad-Regulator），发布脚本/包名校验统一为 ADK_MVP
- 修正前端与发布契约测试中残留的旧模块名

# v1.3.6

- 单一 Hosts 模式：删除 AdGuard 分类与双模式切换，Hosts / AdGuard 格式来源统一归一化为唯一规则库（黑 129 万条量级、后缀匹配与 @@ 白名单保留）
- 适配 SingBox eBPF 假 IP 回环：mangle 主链新增 127.0.0.2–127.255.255.254 的 DNS / TLS / HTTP 拦截规则，保留 127.0.0.1 本机服务，不改动 SingBox 配置
- 修复规则 generation 解析路径、假 IP DNS 快速响应告警、IPv6 链不支持 IPv4 假 IP 规则导致的启动失败
- 移除 WebUI 品牌文案与规则模式说明；同步更新主链校验器与 iptables 测试
- 体积优化：-Os -flto --gc-sections -s，二进制约 1.9MB，安装包约 989KB；安装包不再携带默认规则种子

**升级保留规则、来源、应用名单和设置。** 安装后请软重启，再在 WebUI 同步一次规则并启动守护。
