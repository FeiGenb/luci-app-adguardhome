# 上游跟踪记录

上游仓库与审查策略见 [MAINTAINING.md](MAINTAINING.md)。本文件保存上次审查的基线，避免重复审查同一批上游提交。

## 基线

| 上游 | 路径 | 基线 | 日期 | 说明 |
| --- | --- | --- | --- | --- |
| `kenzok8/small-package` | `adguardhome/`、`luci-app-adguardhome/` | `e06d2809ce785482f43abe61daf4a482676a4109` | 2026-12-26 | 审查至 main HEAD；无新增相关路径提交；`adguardhome/` 最后更新 `0a739c9`（1.0.3-r1），`luci-app-adguardhome/` 最后更新 `9cef2285`（1.1-r3） |
| `openwrt/packages` | `net/adguardhome/` | `6660c30523693f7c229b70366b642b6d54fa2082` | 2026-12-26 | 审查至 master HEAD；无新增相关路径提交；`net/adguardhome/` 最后更新 `37f0606`（1.0.3-r1） |
| `rufengsuixing/luci-app-adguardhome` | 仓库根 | `37fdf502b99328b37c9ef4c4387f069f67253f85` | 2020-01-13 | 原始 UI 参考，已停止更新 |
| `AdguardTeam/AdGuardHome` | releases | `v1.0.3` | 2026-12-21 | 核心版本与安全公告；由上游包更新驱动 |

## 审查日志

- 2026-12-23：首次导入。来源为 fg-package 的 `adguardhome-1.0.2-migration`（`dd06ee8`），包含 `adguardhome 1.0.2-r8` 与 `luci-app-adguardhome 1.1-r5`。上游基线见上表。
- 2026-12-23：合并上游 `adguardhome` 1.0.3（small-package `0a739c9`、openwrt/packages `37f0606`，含 GHSA-m4q5-2f42-6fcx 修复与 Go 1.27.5）；本仓库 `adguardhome` 更新为 `1.0.3-r9`，`luci-app-adguardhome` 保持 `1.1-r5`。
- 2026-12-26：每周审查。`small-package` main 至 `e06d2809`、`openwrt/packages` master 至 `6660c305`，但自上次基线以来 `adguardhome/`、`luci-app-adguardhome/`、`net/adguardhome/` 均无相关提交；`rufengsuixing` 无变化。AdGuardHome 最新稳定版仍为 `v1.0.3`（`v1.1.0-b.3` 是 2026-12-21 发布的预发布版，暂不采用）。安全公告复核：`GHSA-73vv-3434-p64c`（DoQ 共享预算耗尽 DoS）影响 `v0.107.74`、修复于 `v0.107.76`，不适用于 `1.0.3`；已修的 `GHSA-m4q5-2f42-6fcx` 无新增变更。本轮无适用改动，`adguardhome` 保持 `1.0.3-r9`、`luci-app-adguardhome` 保持 `1.1-r5`。
