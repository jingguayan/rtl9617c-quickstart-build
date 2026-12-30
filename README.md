# RTL9617C 光猫自编译固件（瘦身版 + RouteLink + Argon/Aurora + OpenAppFilter）

给四台 RTL9617C 光猫云编译 ImmortalWrt 固件，内置 **OpenClash +
OpenAppFilter 应用过滤（禁 App/游戏）+ RouteLink
路由器插件 + Argon 深色默认主题（另带 Aurora、MaoFan 可切换）**，
另有 Lienol feed 轻量应用、DDNS、UPnP、WOL、ttyd、ZeroTier 核心、
curl、iperf3。

2026-12-30 起移除 QuickStart 首页、iStore 商店及全部 iStore 相关件、
frpc 内网穿透、AdGuardHome、OpenVPN 客户端。

**不内置**：PassWall、SSR Plus+（2026-12-27 瘦身移除；全功能版两次
编译分别挂在 shadowsocks-rust 离线缺依赖、luci-app-zerotier 脚本冲突，
每次近 3 小时）、iStoreX、Docker（512MB RAM 塞不下）。

> **硬规矩（用户 2026-12-28 定）：每次新编译，README 与 Releases 更新说明必须同步更新。**
> 功能清单、最新产物与校验值以本文件为准；Release 说明取 CHANGELOG.md。
> 最近更新：2026-12-30 修复 OpenAppFilter 被 feed 旧版顶包（新版 7.0.3 强制注入），四台已重编发布（33875af）；最新产物见下。

## 最新产物（2026-12-30，四台，OAF 修复版）

Release：`build-2026-12-30-33875af`
https://github.com/jingguayan/rtl9617c-quickstart-build/releases/tag/build-2026-12-30-33875af

运行页：https://github.com/jingguayan/rtl9617c-quickstart-build/actions/runs/52742359282

本版：修复 OpenAppFilter 被 feed 旧版 appfilter/luci-app-oaf/oaf 顶包——构建时删除 feed 旧包源码、强制注入 OpenAppFilter 7.0.3 并加版本/残留卡关；新版配置 `/etc/config/fwx`，特征库在「服务 → 应用过滤」页面在线更新，开过滤需关硬件流量分载。其余同上一版（Argon 深色默认 + Aurora/MaoFan、垃圾清理；无 QuickStart/iStore/frpc/AdGuardHome/OpenVPN）。保留设置升级（sysupgrade 不加 `-n`）。

| 机型 | sysupgrade 附件 | sysupgrade SHA-256 |
|---|---|---|
| 天邑 TYFCA1 2.5G | `immortalwrt-taurus-generic-tianyi_tyfca1_2p5g-squashfs-sysupgrade.itb` | `d7424338421e19bdf564650ee02e91492ff2be68a1bece8b46514e1704f34f38` |
| 友华 PT1500-H10 2.5G | `immortalwrt-taurus-generic-youhua_pt1500_h10_2p5g-squashfs-sysupgrade.itb` | `82987895e65dc82ec89d04a3df4b251b5d39aedba4f6ce94bf73f9655dcbbf63` |
| 天邑 TYFZA1 4GE FPGA | `immortalwrt-taurus-generic-tianyi_tyfza1_4ge-squashfs-sysupgrade.itb` | `4c9a530f29439514bbb3d5087a234bbfbd5c7f0aceb84b1368eec53b0138c1bd` |
| 天邑 TYFZA1 4GE ASIC | `immortalwrt-taurus-generic-tianyi_tyfza1_4ge_asic-squashfs-sysupgrade.itb` | `07dc773c83365fc237d6831c7c420aecacf43b08bd7c9acde027e2a98875dcdb` |

每台另有对应 recovery `.itb` 与 `.manifest`；Release 还附合并后的四台 `sha256sums.txt`、`BUILD-INFO.txt` 与各机型 `build-<机型>.config`。刷 TYFZA1 前先 `cat /tmp/sysinfo/board_name` 确认 FPGA/ASIC，只刷对应变体；刷前核 SHA-256 并 `sysupgrade -T` 通过（exit=0）再刷，不要用 `-F`。

上一版：`build-2026-12-30-408c870`（四台，新增 OpenAppFilter/Argon/Aurora/垃圾清理；OAF 实际被 feed 旧版顶包、不可用，已被本版取代）。
再上一版：提交 `95d1580`（RouteLink + MaoFan 默认主题，仅 TYFCA1 与 PT1500-H10 两台）。

## 机型

| 机型 | profile | board_name | 硬件 |
|---|---|---|---|
| 友华 PT1500-H10 2.5G | `youhua_pt1500_h10_2p5g` | `youhua,pt1500-h10-2p5g` | 纯有线 1×2.5G+3×千兆+FXS，无 Wi-Fi，光口 XG-PON/10G-EPON |
| 天邑 TYFCA1 | `tianyi_tyfca1_2p5g` | `tianyi,tyfca1-2p5g` | 1×2.5G+1×千兆(iTV)，双频 Wi-Fi 6，1G PON |
| 天邑 TYFZA1 4GE FPGA | `tianyi_tyfza1_4ge` | `tianyi,tyfza1-4ge` | 4×千兆，双频 Wi-Fi 6，USB 3.0，FXS，10G PON |
| 天邑 TYFZA1 4GE ASIC | `tianyi_tyfza1_4ge_asic` | `tianyi,tyfza1-4ge-asic` | 4×千兆，双频 Wi-Fi 6，USB 3.0，FXS，10G PON |

四台均为 512MB RAM / 256MB SPI-NAND，架构 `aarch64_cortex-a53`，包管理器 apk。

## 内置功能与注意

- **OpenAppFilter**：LuCI「服务 → 应用过滤」，按设备/时间段禁 App 与
  游戏。kmod-oaf 内核模块随固件编译，在线装不了。DPI 识别与硬件流量
  分载可能冲突，开过滤后千兆可能跑不满，测速掉速先关它排查。
- **OpenClash**：mihomo 核心不在固件里，首次在 LuCI 里联网下载（aarch64）。
- **RouteLink**：手机 App（tsix2019/RouteLink）配套插件，LuCI「服务 →
  RouteLink」可设置；按设备流量统计、限速、配额、推送。硬件加速的流量
  统计不到（会提示偏少），软件加速无影响。数据存 `/etc/routelink`，上限
  32MB，升级保留。**不要**用 App 一键安装或官方 apk 源在线装：本固件
  snapshots 在线源索引已被滚动清掉、依赖 kmod 无处下载，必须编进固件。
- **主题（三套可切换）**：默认 **Argon 3.x 深色**（毛玻璃、青蓝强调色，
  由 uci-defaults 开机脚本设置 `mediaurlbase=/luci-static/argon` 与
  `argon mode=dark`；设置页在「系统 → Argon 主题设置」，可换登录背景）。
  另带 **Aurora**（现代 UI、无刷新切页、深浅色与导航布局可调，配置在
  「系统 → Aurora」）与 **MaoFan** 作兜底。在 LuCI「系统 → 系统 →
  语言和界面」里切换，刷完不用重刷就能对比。
- **垃圾清理**：自写可视化插件，LuCI「系统 → 垃圾清理」。顶部卡片看
  /overlay 存储、内存、/tmp 占用条；下面按类列大小勾选清理：系统与插件
  日志、LuCI 界面缓存、软件包缓存、OpenClash 日志与缓存、崩溃转储、
  旧备份残留、RouteLink 统计数据、内存缓存。只删白名单路径，不动配置、
  固件和已装插件；清完显示释放了多少。另有 Lienol 的「释放内存」
  （luci-app-ramfree）一键 drop_caches。
- **ZeroTier**：只内置核心（无 LuCI 页面，luci-app-zerotier 与核心同带
  init.d 脚本冲突），命令行配置。
- 在线软件源：snapshots 索引滚动失效是已知问题，装包优先靠编进固件。

## 底子与来源

- 源码：`crysister/rtl9617c-immortalwrt` master（ImmortalWrt，target
  `taurus/generic`，内核 6.18）。crysister 是源码底子，其 Releases
  没有 TYFCA1 现成固件，不要按发布页刷。
- OpenAppFilter：`destan19/OpenAppFilter`（luci-app-oaf/appfilter/kmod-oaf）。
- OpenClash：`vernesong/OpenClash` master feed。
- Lienol 轻量应用：`Lienol/openwrt-package` main（只选轻量件，跳过
  syncthing、kodexplorer、softethervpn 等大件）。
- RouteLink：`tsix2019/RouteLink` 的 `openwrt/routelinkd` 与
  `openwrt/luci-app-routelink` 源码包。
- MaoFan：`huladabang/luci-theme-maofan` 的 `packages/` 四件套源码。
- Argon：`jerrykuku/luci-theme-argon` 3.x 源码覆盖 feed 副本（feed 版本
  可能停在 2.x；同名包只能有一个来源）。旧独立插件 luci-app-argon-config
  与 3.x 内置设置冲突，构建时由校验脚本直接删除 feed 源码，不进固件。
- Aurora：`eamonxg/luci-theme-aurora` + `eamonxg/luci-app-aurora-config`
  源码（前端资源已预构建，Makefile 只依赖 luci-base，无需 Node 工具链）。
- RouteLink/Aurora/MaoFan/OpenAppFilter 不在任何已加 feed 里，workflow 文件又无写权限，
  故由 `scripts/validate-config.sh` 在 defconfig 后、编译前克隆源码包
  注入 `package/` 并追加选中项、再跑一次 defconfig；校验卡关缺一即停，
  不出残缺固件。

## 怎么运行

推送到 main 即自动四台编译；也可 Actions 页手动 Run workflow 选机型。
编完在运行页 Artifacts 下载 `firmware-<机型>-<上游短提交>`，内含
sysupgrade 与 recovery 两个 `.itb`、`sha256sums.txt`、`build.config`、
`BUILD-INFO.txt`。失败时下载 `build-logs-*` 看原文。

注意：`.github/workflows/build.yml` 只能由仓库所有者亲手上传覆盖
（Muse 接入无 workflows 写权限，推送返回 403）；其余文件可直接推送。
长文件不要粘贴（会截断/改缩进），用上传覆盖。

## 产物文件名

```
immortalwrt-taurus-generic-youhua_pt1500_h10_2p5g-squashfs-sysupgrade.itb
immortalwrt-taurus-generic-youhua_pt1500_h10_2p5g-initramfs-recovery.itb
immortalwrt-taurus-generic-tianyi_tyfca1_2p5g-squashfs-sysupgrade.itb
immortalwrt-taurus-generic-tianyi_tyfca1_2p5g-initramfs-recovery.itb
immortalwrt-taurus-generic-tianyi_tyfza1_4ge-squashfs-sysupgrade.itb
immortalwrt-taurus-generic-tianyi_tyfza1_4ge-initramfs-recovery.itb
immortalwrt-taurus-generic-tianyi_tyfza1_4ge_asic-squashfs-sysupgrade.itb
immortalwrt-taurus-generic-tianyi_tyfza1_4ge_asic-initramfs-recovery.itb
```

## 刷机前必做（别跳）

1. **对机型**：`cat /tmp/sysinfo/board_name` 必须与上表一致，固件 profile
   必须对机型，两台不通用，刷错变砖。
2. **备份**：导出配置备份；factory 是本机专属（MAC/PON SN/Wi-Fi 校准），
   绝不能用别人的，刷机时不要动它。
3. **先验包**：下载 zip 后核对大小与 SHA-256，解包后
   `sysupgrade -T <sysupgrade.itb>` 返回 exit=0 再刷，不要用 `-F` 强刷。
   路由器上可直接 wget nightly.link 直链下载解包，不用电脑下载。
4. **保留设置**：同平台升级 `sysupgrade <包>` 不加 `-n` 即保留现有设置；
   换系统（如 FerroOS 刷回）用 `sysupgrade -n` 不保留。
5. recovery 包是内存运行的恢复镜像（设置断电就丢），只用于救砖/首次
   刷入，日常升级用 sysupgrade 包，别刷反。U-Boot 恢复页
   `http://192.168.0.1` 必须网线插千兆口（TYFCA1 用 iTV 口），2.5G 口不认。

## 改配置

- 两台共用包：`configs/common.config`；机型专属：`configs/<profile>.config`。
- 加包：先确认 feed 里有，再加 `CONFIG_PACKAGE_<包名>=y`，并在
  `scripts/validate-config.sh` 加 `check_y` 卡关，防 defconfig 静默丢弃。
- 不在 feed 里的源码包：照 RouteLink/Aurora/MaoFan 的注入方式写进校验脚本。
- **硬规矩：每次新编译，README 功能清单/产物表与 CHANGELOG（Release 说明）必须同步更新，先写说明再推送配置。**
