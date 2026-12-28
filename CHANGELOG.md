### 2026-12-28 RouteLink + MaoFan 版（提交 95d1580）

**新增**
- RouteLink 路由器插件：routelinkd + luci-app-routelink + 中文包，连同
  kmod-sched-core / kmod-ifb / kmod-sched-flower 等依赖编入固件。
  手机 App 可用按设备流量统计、限速、配额、推送。
- MaoFan 主题四件套（luci-theme-maofan / luci-app-maofan / maofan-data /
  maofan-stun），并设为默认主题，刷完开机即生效。

**移除**
- 无（PassWall / SSR Plus+ 已于上一版瘦身移除，本版保持）。

**保留**
- QuickStart + iStore 商店、OpenClash、AdGuardHome、Lienol 轻量应用、
  DDNS / UPnP / WOL / ttyd / frpc、ZeroTier 核心、curl、iperf3。

**注意**
- RouteLink 不要在线安装（snapshots 源失效、kmod 无处下载），已编入固件。
- AdGuardHome 启用前先改 dnsmasq DNS 端口；OpenClash 核心首次联网下载。
