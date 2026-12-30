### 2026-12-30 修复 OpenAppFilter 被 feed 旧版顶包

**修复**
- 上一版（408c870）编译时 feed 里的同名旧版 appfilter/luci-app-oaf/oaf
  顶掉了注入的上游新版，实际装入的是旧版（驱动 5.3.3、默认关闭），
  OAF 无法使用。本版构建时先删除 feed 旧包源码再注入新版 7.0.3，
  并加版本与残留卡关，装错版本直接停编。
- 新版特征库可在线更新（应用过滤页面内更新，api.openappfilter.com）；
  旧版残留配置 /etc/config/appfilter 不影响新版（新版用 /etc/config/fwx）。
- 注意：OAF 做 DPI 识别，与硬件流量分载冲突，开过滤时需关硬件分载，
  千兆可能跑不满。

### 2026-12-30 新增 OpenAppFilter + Argon/Aurora 主题，移除 QuickStart/iStore/frpc

**新增**
- OpenAppFilter 应用过滤（destan19/OpenAppFilter）：luci-app-oaf +
  appfilter + kmod-oaf，可按设备/时间段禁 App 与游戏（抖音、王者荣耀、
  腾讯视频等上百款），入口在 LuCI「服务 → 应用过滤」。
  kmod-oaf 为内核模块，随固件编译，在线装不了。
  注意：OAF 做 DPI 识别，与硬件流量分载可能冲突，开过滤后千兆可能跑不满。
- 主题升级：**Argon 3.x 深色设为默认**（毛玻璃、青蓝强调色，设置页内置，
  可换登录背景），另编入 **Aurora** 主题 + 配置插件（现代 UI、无刷新切页、
  深浅色/导航布局可调）；MaoFan 保留作兜底。三套在 LuCI「系统 → 系统 →
  语言和界面」里切换，不用重刷就能对比。旧独立插件 luci-app-argon-config
  与 Argon 3.x 内置设置冲突，构建时直接删除，不进固件。
- 自写可视化「垃圾清理」插件（LuCI「系统 → 垃圾清理」）：存储/内存//tmp
  占用卡片 + 按类勾选清理日志、LuCI 缓存、软件包缓存、OpenClash 日志与
  缓存、崩溃转储、旧备份残留、RouteLink 统计、内存缓存，只删白名单路径，
  清完显示释放量。

**移除**
- QuickStart 首页、iStore 商店及全部 iStore 相关件（linkease 的
  istore/nas/nas_luci 三个 feed 一并去掉），以及 QuickStart 带入的
  磁盘工具链（smartmontools/mdadm/parted/e2fsprogs/lsblk 等）。
- frpc 内网穿透（luci-app-frpc）、AdGuardHome 广告过滤、OpenVPN 客户端。

**注意**
- 保留 block-mount（挂 USB 存储）、bash/ip-full（OpenClash 依赖）。
- RouteLink 不要在线安装，已编入固件；OpenClash 核心首次联网下载。
- TYFZA1 刷前确认 FPGA/ASIC，只刷对应变体；光口 10G PON 不认老 GPON。

### 2026-12-28 新增 TYFZA1 4口千兆版适配

**新增**
- 天邑 TYFZA1 4口千兆版两个变体一起编译：FPGA 版
  （`tianyi_tyfza1_4ge`，board_name `tianyi,tyfza1-4ge`）与 ASIC 版
  （`tianyi_tyfza1_4ge_asic`，board_name `tianyi,tyfza1-4ge-asic`）。
  功能包与 TYFCA1/PT1500-H10 相同：QuickStart + iStore 商店 +
  OpenClash + AdGuardHome + RouteLink + MaoFan 默认主题等。
- 刷前必须先确认本机是 FPGA 还是 ASIC（factory 工具 dump mtd4，
  有 ubi_fpga 为 FPGA），只刷对应变体，刷错会出问题。factory 模板
  分别为 `tianyi-tyfza1-4ge` / `tianyi-tyfza1-4ge-asic`，生成 8MiB，
  必须用本机生成的，绝不能用别人的。

**移除**
- 无。

**注意**
- TYFZA1 光口是 10G PON，只认 XG-PON/XGS-PON/10G-EPON，不认老 GPON。
- RouteLink 不要在线安装，已编入固件；OpenClash 核心首次联网下载。
