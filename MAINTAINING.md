# 维护说明

本仓库是 `adguardhome` 与 `luci-app-adguardhome` 的独立维护仓库。上游更新不会直接覆盖本仓库；维护者按周审查上游提交，只把适用于当前架构的修复和改进合并进来。

## 架构不变量

- `adguardhome` 包独占：
  - `/etc/init.d/adguardhome`
  - `/etc/config/adguardhome`
  - `/etc/capabilities/adguardhome.json`
  - `/etc/sysctl.d/50-adguardhome.conf`
  - `/etc/uci-defaults/adguardhome`
  - `/usr/share/AdGuardHome/` 下的全部 helper
- `luci-app-adguardhome` 只安装 LuCI 界面、菜单、ACL、翻译和静态资源。它不得安装 init、UCI 配置、旧 YAML、helper 或 uci-defaults。
- 服务/UCI 命名保持小写 `adguardhome`。不要引入上游的 `/etc/init.d/AdGuardHome`、`/etc/config/AdGuardHome` 双服务/双配置结构。
- 保留本仓库的既有增强：redirect 四模式、旧配置迁移、hashpass、备份/恢复、开机与 IPv6 绑定、fw4/nftables 持久化、jail/capabilities、LuCI ACL，以及状态/开关/日志/手动配置相关修复。

## 上游来源

| 上游 | 分支 | 路径 | 用途 |
| --- | --- | --- | --- |
| [`kenzok8/small-package`](https://github.com/kenzok8/small-package) | `main` | `adguardhome/`、`luci-app-adguardhome/` | 应用包上游，关注 LuCI、init 与 helper 变动 |
| [`openwrt/packages`](https://github.com/openwrt/packages) | `master` | `net/adguardhome/` | 官方 OpenWrt 包，关注 procd/jail/capabilities、安全修复与版本升级 |
| [`rufengsuixing/luci-app-adguardhome`](https://github.com/rufengsuixing/luci-app-adguardhome) | `master` | 仓库根 | 原始 LuCI UI 参考，已停止更新（2020） |
| [`AdguardTeam/AdGuardHome`](https://github.com/AdguardTeam/AdGuardHome) | tags/releases | — | 核心版本、发布说明与安全公告 |

## 每周审查步骤

1. 读取 [UPSTREAM.md](UPSTREAM.md) 中记录的上次审查基线。
2. 获取上游对应路径自基线以来的提交与文件差异；只关注 `adguardhome`、`luci-app-adguardhome`、`net/adguardhome` 以及 AdGuardHome 新 Release。
3. 逐项对照架构不变量：能适配就合入，不适用则记录原因。不要整目录覆盖上游，尤其不要引入上游的双 init/双配置结构。
4. 合入后更新版本：
   - 修改 `adguardhome` 内容时递增 `PKG_RELEASE`；升级核心版本时同步 `PKG_VERSION`、`PKG_HASH`、`FRONTEND_HASH`，并检查 Go 版本要求。
   - 修改 `luci-app-adguardhome` 内容时按需递增 `PKG_RELEASE`。
5. 运行可执行的检查：
   - `git diff --check`
   - 用 `sh -n` 检查 `adguardhome` 的 init/helper 脚本
   - 对 LuCI 包运行 JS 静态检查
   - 涉及包版本、依赖或构建逻辑时，尽量在 OpenWrt 构建环境中做包级编译验证；不要启动完整固件构建
   - 不得把个人路径、内网地址、构建机信息或凭据提交到本仓库
6. 更新 [UPSTREAM.md](UPSTREAM.md) 的基线和审查日志。
7. 发布到 `main`。发布后确认 GitHub 仓库保留的是 `main` 的单个快照提交，而不是完整开发历史。

## 版本说明

版本号以各包 `Makefile` 为准。修改包内容时遵循 OpenWrt 的版本-发布号约定，并保持 `adguardhome` 与 `luci-app-adguardhome` 的依赖关系一致。
