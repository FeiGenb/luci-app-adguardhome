# luci-app-adguardhome

OpenWrt / ImmortalWrt 的 AdGuard Home LuCI 管理界面。

> 本仓库中的该包只负责 LuCI 界面。AdGuardHome 核心、`/etc/init.d/adguardhome`、`/etc/config/adguardhome`、`/etc/capabilities/adguardhome.json`、`/etc/sysctl.d/50-adguardhome.conf`、`/etc/uci-defaults/adguardhome` 以及 `/usr/share/AdGuardHome/` 下的辅助脚本，全部由同仓库的 `adguardhome` 包提供。请同时安装 `adguardhome`。

> 基于 [rufengsuixing/luci-app-adguardhome](https://github.com/rufengsuixing/luci-app-adguardhome) 与 kenzok8 small-package 的上游代码维护，并做了大量 UI 重构和 Bug 修复。

## 依赖

- `adguardhome`（必须是本仓库提供的版本；服务、配置与 helper 均来自该包）
- `luci-lua-runtime`
- 需要 Lua 兼容层的 LuCI 目标上还应提供 `luci-compat`

`curl`、`wget-ssl`、`ca-bundle` 等核心运行依赖由 `adguardhome` 包声明。

## 功能

- **概览面板**：服务状态、重定向模式、核心版本、一键启停 + Web 控制台快捷入口
- **基础设置**：启用开关、管理端口、核心更新、重定向模式（4 种）、路径配置、进程参数
- **工具与任务**：改密、sysupgrade 保留文件、关机备份、Crontab 计划任务
- **日志查看**：实时轮询、反向/本地时区切换、下载、清空
- **手动配置**：YAML 编辑器（CodeMirror 可选），保存前二次确认
- **核心自动更新**：GitHub/AdGuard 多源下载 → UPX 压缩 → 重启服务
- **UPX 压缩**：>8MB 二进制自动压缩（支持 x86_64 / arm64 / mips 等架构）
- **计划任务**：自动更新核心、切割日志、IPv6 hosts 同步
- **升级保护**：sysupgrade 保留文件 + 关机备份

## 安装

本仓库是一个 OpenWrt feed，包含 `adguardhome` 与 `luci-app-adguardhome` 两个包。请按仓库根目录 [README.md](https://github.com/FeiGenb/luci-app-adguardhome/blob/main/README.md) 的 feed 方式安装两个包；不要只克隆本目录，否则会缺少 `adguardhome` 提供的服务、配置与 helper。

## 重定向模式

重定向模式的实现位于 `adguardhome` 的 init 中：

| 模式 | 说明 |
| --- | --- |
| 不启用 | 仅运行，不拦截 DNS |
| 作为 dnsmasq 上游 | dnsmasq 转发到 AdGuardHome |
| 53 端口劫持 | fw4/nftables 或兼容的防火墙规则重定向到 AdGuardHome |
| 替代 dnsmasq | AdGuardHome 直接监听 53 |

## 维护

上游跟踪与架构约束见仓库根目录的 [MAINTAINING.md](https://github.com/FeiGenb/luci-app-adguardhome/blob/main/MAINTAINING.md) 和 [UPSTREAM.md](https://github.com/FeiGenb/luci-app-adguardhome/blob/main/UPSTREAM.md)。

## 许可证

Apache-2.0
