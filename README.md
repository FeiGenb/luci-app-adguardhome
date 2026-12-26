# luci-app-adguardhome

OpenWrt 软件包集合：`adguardhome`（AdGuardHome 服务端）与 `luci-app-adguardhome`（LuCI 管理界面）。仓库按 OpenWrt feed 布局维护两个包：服务生命周期、配置与辅助脚本由 `adguardhome` 独占，LuCI 包只安装界面文件，避免两个包声明同一批文件而导致 apk/opkg 冲突。

## 包结构

| 目录 | 包名 | 职责 |
| --- | --- | --- |
| [`adguardhome/`](adguardhome/) | `adguardhome` | AdGuardHome 核心二进制、procd 服务、`/etc/config/adguardhome`、capabilities、sysctl、uci-defaults、`/usr/share/AdGuardHome/` 辅助脚本 |
| [`luci-app-adguardhome/`](luci-app-adguardhome/) | `luci-app-adguardhome` | LuCI 控制器、CBI 视图、模板、菜单、ACL、翻译与静态资源；不安装 init、UCI 配置或 helper |

> `luci-app-adguardhome` 依赖 `adguardhome`。使用 LuCI 界面时必须同时安装本仓库的 `adguardhome` 包。

## 主要特性

- `adguardhome`：
  - procd + jail/capabilities 启动骨架（基于上游 1.0.x 结构合并定制逻辑）
  - 重定向模式：`none` / `exchange` / `redirect` / `dnsmasq-upstream`
  - fw4/nftables 规则及其持久化（`/usr/share/AdGuardHome/firewall.start`）
  - 旧 `/etc/AdGuardHome.yaml` 与旧 UCI 配置迁移
  - hashpass、备份/恢复、crontab、IPv6 启动绑定
  - 核心更新脚本与 sysupgrade 保留文件
- `luci-app-adguardhome`：
  - 概览面板、服务状态、一键启停、Web 控制台入口
  - 基础设置、重定向模式、路径与进程参数
  - 运维工具、Crontab、核心更新与备份
  - 实时日志查看与手动 YAML 配置
  - ACL 保护的控制器/API、状态轮询、模板与重载管理

## 安装（作为 OpenWrt feed）

```bash
echo 'src-git adguardhome https://github.com/FeiGenb/luci-app-adguardhome.git' >> feeds.conf
./scripts/feeds update -a
./scripts/feeds install -p adguardhome adguardhome luci-app-adguardhome
make package/adguardhome/compile V=s
make package/luci-app-adguardhome/compile V=s
```

> **同名包注意**：官方 OpenWrt `packages` feed 也提供名为 `adguardhome` 的包。启用多个 feed 时，请确认最终选中的 `adguardhome` 来自本仓库（例如移除 `package/feeds/packages/adguardhome` 符号链接），否则可能使用另一份 init/config。`luci-app-adguardhome` 必须搭配本仓库的 `adguardhome`。

## 兼容性

本仓库以 OpenWrt main 的 apk + fw4/nftables 环境为主要维护目标；旧版本/衍生分支的兼容性沿用上游代码，未在此仓库逐一重新验证。构建 `adguardhome` 时，目标 feed 的 Go 工具链需要满足 AdGuardHome 源码的版本要求；具体版本见各包 `Makefile`。

## 维护

本仓库按周审查上游改动，只合并与当前“服务/界面分离”架构兼容的部分。详见 [MAINTAINING.md](MAINTAINING.md)；上游基线与审查记录见 [UPSTREAM.md](UPSTREAM.md)。

## 许可证

- `adguardhome`：GPL-3.0-only（AdGuardHome 上游；包内脚本保留各自的 SPDX/版权声明）。
- `luci-app-adguardhome`：Apache-2.0。
