# RTL9617C 光猫自编译固件（全功能版，QuickStart 内置）

给两台 RTL9617C 光猫云编译 ImmortalWrt 固件，**内置 QuickStart 首页 +
iStore 商店 + PassWall + SSR Plus+ + OpenClash + AdGuardHome 广告过滤**
（另有 Lienol feed 轻量应用、DDNS、UPnP、WOL、ttyd、frpc、ZeroTier），
**不内置 iStoreX/Docker**。

为什么叫“Lienol 风格”而不是 Lienol 固件：`Lienol/openwrt` 本体没有
taurus 目标（GitHub 代码搜索 `rtl9617c`、`tianyi_tyfca1` 均为 0 结果），
上游 OpenWrt 也尚未包含 rtl9617c 平台。把整套 taurus 内核驱动/DTS/image
规则移植到 Lienol 25.12 是大工程且与 6.18 内核补丁冲突风险高；Lienol 的
价值在插件组合，所以保留 crysister taurus 底子，以 feed 引入其标志性功能包。
PassWall、SSR Plus+、OpenClash 三个代理共用/重叠核心，**只能启用一个**
（默认都关），同时开会抢 DNS 与透明代理规则。OpenClash 的 mihomo 核心
不在固件里，首次在 LuCI 里联网下载（aarch64）。AdGuardHome 与 dnsmasq
都想占 53 端口：启用 AdGuardHome 前，先把 dnsmasq 的 DNS 端口改到
非 53（如 5353）或关掉 dnsmasq 的 DNS 功能，再让 AdGuardHome 接管 53，
否则起不来或解析异常。512MB RAM 下 AdGuardHome + 任一代理同时常驻
内存吃紧，规则别堆太多；固件体积因 AdGuardHome 大二进制明显变大，
以编译产物和 overlay 剩余为准。

| 机型 | profile | board_name | 硬件 |
|---|---|---|---|
| 友华 PT1500-H10 2.5G | `youhua_pt1500_h10_2p5g` | `youhua,pt1500-h10-2p5g` | 纯有线 1×2.5G+3×千兆+FXS，无 Wi-Fi，光口 XG-PON/10G-EPON |
| 天邑 TYFCA1 | `tianyi_tyfca1_2p5g` | `tianyi,tyfca1-2p5g` | 1×2.5G+1×千兆(iTV)，双频 Wi-Fi 6，1G PON |

两台均为 512MB RAM / 256MB SPI-NAND。

## 底子与来源

- 源码：`crysister/rtl9617c-immortalwrt` master（ImmortalWrt，target `taurus/generic`，
  内核 6.18，aarch64，包管理器 apk）。两个 profile 均在上游
  `target/linux/taurus/image/Makefile` 中，workflow 每次都会先校验 profile 存在。
- QuickStart 后端 `quickstart`（预编译二进制）：`linkease/nas-packages`（master）
  的 `network/services/quickstart`。
- QuickStart 前端 `luci-app-quickstart`：`linkease/nas-packages-luci`（main）
  的 `luci/luci-app-quickstart`。
- **商店本版加回**：上游 `luci-app-quickstart` 的 `LUCI_DEPENDS` 是
  `+quickstart +luci-app-store`，本版添加 `linkease/istore` feed 并内置
  `luci-app-store`（另加 `xz-utils`，商店依赖 tar 的 XZ 选项），
  QuickStart 首页商店入口恢复可用。商店本身体积小，512MB RAM 装得下；
  iStoreX/Docker 仍不塞。
- **Lienol 风格插件来源**（均已实测存在）：
  - PassWall：`Openwrt-Passwall/openwrt-passwall` + `openwrt-passwall-packages`
    （原 `xiaorouji/*` 已迁移到 Openwrt-Passwall 组织，旧地址 404），main 分支。
  - SSR Plus+：`fw876/helloworld`（默认分支）。
  - Lienol 应用：`Lienol/openwrt-package` main，与 Lienol 本体
    `feeds.conf.default` 里的 lienol feed 同款；只选轻量应用
    （control-timewol / control-webrestriction / timecontrol / ramfree /
    fileassistant / socat / openvpn-client），跳过 syncthing、kodexplorer、
    softethervpn 等大件。
  - OpenClash：`vernesong/OpenClash` master feed（排在上游 feeds 前）；
    immortalwrt/luci feed 里也有 luci-app-openclash 0.48.0，同名以先到为准。
    依赖按官方 firewall4 清单：dnsmasq-full、bash、curl、ca-bundle、
    ip-full、ruby、ruby-yaml、kmod-tun、kmod-inet-diag、unzip、
    kmod-nft-tproxy、luci-compat。
  - AdGuardHome：immortalwrt/luci 的 `luci-app-adguardhome` +
    immortalwrt/packages 的 `adguardhome` 核心（底子 feeds 已 pin 这两源，
    无需新增 feed；workflow 会校验两个包目录都在，缺了就停）。
  - PassWall 可选核心裁剪：关 haproxy/hysteria/naiveproxy/shadow-tls
    （与 sing-box 功能重叠或体积大），保留 xray + sing-box +
    shadowsocks-rust + shadowsocksr-libev + smartdns + geoview。
- workflow 结构参考 `lu-1991/Taurus-openwrt-CI`（同平台、两台机型都覆盖的
  现成云编译仓库），但只保留本范围需要的部分：没有代理插件、没有主题套件、
  没有工具链缓存。Rust target 那步是必需的（`rtl9617c-pon-control` 要
  `aarch64-unknown-linux-musl`），照其做法保留。

## 怎么运行

1. 把本仓库推到 GitHub（公开或私有均可，Actions 免费额度注意私有仓库分钟数）。
2. 打开仓库 **Actions → Build RTL9617C firmware (full-feature, QuickStart built-in) → Run workflow**。
3. `device` 选 `both`（两台都编）或单台；`upstream_ref` 默认 `master`，
   想锁版本可填上游某个提交号。
4. 编完在该次运行的 **Artifacts** 里下载：
   - `firmware-pt1500-h10-<上游短提交>` / `firmware-tyfca1-<上游短提交>`
   - 里面有 sysupgrade 与 recovery 两个 `.itb`、`sha256sums.txt`、
     `build.config`（实际生效的完整配置）、`BUILD-INFO.txt`。
5. 失败时下载 `build-logs-*` artifact 看日志；配置校验不过会在编译前就停，
   不会静默出一个没 QuickStart / 没 PassWall 的包。

首次编译没有缓存，两台并行各编各的，时间以 Actions 实际为准。

## 产物文件名

```
immortalwrt-taurus-generic-youhua_pt1500_h10_2p5g-squashfs-sysupgrade.itb
immortalwrt-taurus-generic-youhua_pt1500_h10_2p5g-initramfs-recovery.itb
immortalwrt-taurus-generic-tianyi_tyfca1_2p5g-squashfs-sysupgrade.itb
immortalwrt-taurus-generic-tianyi_tyfca1_2p5g-initramfs-recovery.itb
```

（上游若改命名，以 artifact 里实际文件名为准，刷前对 profile 名。）

## 刷机前必做（别跳）

1. **对机型**：设备上执行 `cat /tmp/sysinfo/board_name`，必须与上表 board_name
   一致；固件文件名里的 profile 必须与你的机型一致。两台固件**不通用**，
   刷错变砖。
2. **备份**：导出当前配置备份（LuCI 系统→备份/升级，或 `sysupgrade -b`），
   并确认原厂分区 / factory 备份还在电脑上另存一份。factory 是本机专属
   （MAC/PON SN/Wi-Fi 校准），绝不能用别人的，也不要在刷机时动它。
3. **先验包**：SSH 上传 sysupgrade 包到 `/tmp`，先跑
   `sysupgrade -T /tmp/<文件名>.itb` 测试通过再刷；不要用 `-F` 强刷。
4. **接线**：刷机全程网线直连千兆口（TYFCA1 用 iTV 千兆口；PT1500-H10 进
   U-Boot 恢复页也必须插千兆口，2.5G 口不认），不要接光纤，不要断电。
5. 保留配置升级可保留现有设置；若刷完 QuickStart 首页异常，先清浏览器缓存，
   再考虑不保留配置重刷并导入备份。
6. recovery 包是内存运行的恢复镜像（设置断电就丢），只用于救砖/首次刷入，
   日常升级用 sysupgrade 包，别刷反。

## 改配置

- 两台共用包：`configs/common.config`（QuickStart 依赖链在这里，删包前想清楚，
  defconfig 会静默丢弃依赖不满足的包，校验步骤会因此报错停）。
- 机型专属：`configs/<profile>.config`。
- 商店已在本版加回（istore feed + `luci-app-store` + `xz-utils`）。
  想再加包：先确认 feed 里有这个包，再往 `configs/common.config` 加
  `CONFIG_PACKAGE_<包名>=y`，并在 `scripts/validate-config.sh` 加一行
  `check_y` 卡关，防止 defconfig 静默丢弃后出残缺固件。
