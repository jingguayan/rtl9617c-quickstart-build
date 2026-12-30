#!/usr/bin/env bash
# defconfig 后校验：目标平台、单机型、OpenAppFilter/RouteLink/Argon/Aurora/MaoFan
# 确实被选中，且 QuickStart/iStore/frpc 确实未被选中（2026-12-30 用户决定移除）。
# defconfig 对依赖不满足的包静默丢弃，不校验就会出"没首页"的固件还不报错。
# 用法: validate-config.sh <openwrt源码目录> <profile>
set -euo pipefail

SRC="${1:?Usage: validate-config.sh <src-dir> <profile>}"
PROFILE="${2:?Usage: validate-config.sh <src-dir> <profile>}"
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$SRC"

# RouteLink 插件 + Aurora/MaoFan 主题：源码不在任何已加 feed 里，且 workflow
# 文件助手无写权限改不了，故在此（defconfig 后、编译前）克隆源码包进 package/，
# 追加选中项再跑一次 defconfig。Argon 在 feed 里已有，但版本可能停在 2.x，
# 用 jerrykuku 3.x 源码覆盖 feed 副本（同名包只能有一个来源，不能再往
# package/ 塞一份，否则编进哪份看扫描顺序）。任一步失败直接停，不出残缺固件。
if [ ! -d package/routelinkd ] || [ ! -d package/OpenAppFilter ] || [ ! -d package/luci-theme-aurora ] || [ ! -d package/luci-app-cleaner ]; then
  echo "注入 RouteLink + Argon 3.x + Aurora + MaoFan + OpenAppFilter + 垃圾清理源码包..."
  # 自写可视化垃圾清理插件（源码在本仓库 packages/ 下）
  cp -r "$REPO_DIR/packages/luci-app-cleaner" package/luci-app-cleaner
  chmod +x package/luci-app-cleaner/root/usr/libexec/rpcd/luci.cleaner
  git clone --depth=1 https://github.com/tsix2019/RouteLink.git /tmp/routelink-src
  cp -r /tmp/routelink-src/openwrt/routelinkd package/routelinkd
  cp -r /tmp/routelink-src/openwrt/luci-app-routelink package/luci-app-routelink
  git clone --depth=1 https://github.com/huladabang/luci-theme-maofan.git /tmp/maofan-src
  for p in luci-theme-maofan luci-app-maofan maofan-data maofan-stun; do
    cp -r "/tmp/maofan-src/packages/$p" "package/$p"
  done
  # Aurora 主题 + 配置插件：前端资源已预构建提交在仓库里，Makefile 只依赖
  # luci-base，不需要 Node/Vite 工具链（2026-12-30 本地克隆实查）。
  git clone --depth=1 https://github.com/eamonxg/luci-theme-aurora.git package/luci-theme-aurora
  rm -rf package/luci-theme-aurora/.git
  git clone --depth=1 https://github.com/eamonxg/luci-app-aurora-config.git package/luci-app-aurora-config
  rm -rf package/luci-app-aurora-config/.git
  # Argon 3.x 覆盖 feed 副本（设置页已内置主题，不再装旧 luci-app-argon-config）
  git clone --depth=1 https://github.com/jerrykuku/luci-theme-argon.git /tmp/argon-src
  ARGON_FEED_DIR="$(readlink -f package/feeds/luci/luci-theme-argon 2>/dev/null || true)"
  if [ -n "$ARGON_FEED_DIR" ] && [ -d "$ARGON_FEED_DIR" ]; then
    rm -rf "$ARGON_FEED_DIR"
    mkdir -p "$ARGON_FEED_DIR"
    cp -r /tmp/argon-src/Makefile /tmp/argon-src/htdocs /tmp/argon-src/root \
          /tmp/argon-src/ucode /tmp/argon-src/po /tmp/argon-src/less "$ARGON_FEED_DIR/"
    ARGON_MAKEFILE="$ARGON_FEED_DIR/Makefile"
  else
    cp -r /tmp/argon-src package/luci-theme-argon
    rm -rf package/luci-theme-argon/.git package/luci-theme-argon/Screenshots
    ARGON_MAKEFILE="package/luci-theme-argon/Makefile"
  fi
  if ! grep -q '^PKG_VERSION:=3\.' "$ARGON_MAKEFILE"; then
    echo "::error::Argon 覆盖后不是 3.x，停止编译"
    grep '^PKG_VERSION' "$ARGON_MAKEFILE" || true
    exit 1
  fi
  echo "Argon 已覆盖为 3.x: $(grep '^PKG_VERSION' "$ARGON_MAKEFILE")"
  # 旧独立配置插件与 Argon 3.x 内置设置文件冲突：不做禁选卡关，
  # 直接删掉 feed 里的源码和链接，固件里根本没有这个包。
  OLD_ARGON_CONFIG_DIR="$(readlink -f package/feeds/luci/luci-app-argon-config 2>/dev/null || true)"
  rm -f package/feeds/luci/luci-app-argon-config
  if [ -n "$OLD_ARGON_CONFIG_DIR" ] && [ -d "$OLD_ARGON_CONFIG_DIR" ]; then
    rm -rf "$OLD_ARGON_CONFIG_DIR"
  fi
  rm -rf package/luci-app-argon-config
  echo "旧 luci-app-argon-config 已直接删除（不进固件）"
  # OpenAppFilter：feed 里有同名旧版 appfilter/luci-app-oaf/oaf（2026-12-30
  # 实测 408c870 版被旧版顶掉：驱动 5.3.3、配置 /etc/config/appfilter、
  # 默认 enable=0，用户报告 OAF 用不了）。同名包只能有一个来源，先把 feed
  # 旧包的链接和源码目录全部删掉，再注入上游新版，并卡关版本与残留。
  for pkg in appfilter luci-app-oaf oaf; do
    for link in package/feeds/*/"$pkg"; do
      [ -e "$link" ] || [ -L "$link" ] || continue
      target="$(readlink -f "$link" 2>/dev/null || true)"
      rm -f "$link"
      if [ -n "$target" ] && [ -d "$target" ]; then
        rm -rf "$target"
      fi
      echo "已删除 feed 旧版 OAF 包: $link"
    done
  done
  git clone --depth=1 https://github.com/destan19/OpenAppFilter.git package/OpenAppFilter
  rm -rf package/OpenAppFilter/.git
  if ! grep -q '^PKG_VERSION:=7\.' package/OpenAppFilter/open-app-filter/Makefile; then
    echo "::error::OpenAppFilter 注入后不是 7.x，停止编译"
    grep '^PKG_VERSION' package/OpenAppFilter/open-app-filter/Makefile || true
    exit 1
  fi
  for pkg in appfilter luci-app-oaf oaf; do
    if ls -d package/feeds/*/"$pkg" >/dev/null 2>&1; then
      echo "::error::feed 里仍有旧版 OAF 包 $pkg，停止编译防顶包"
      ls -ld package/feeds/*/"$pkg"
      exit 1
    fi
  done
  echo "OpenAppFilter 已注入新版: $(grep '^PKG_VERSION' package/OpenAppFilter/open-app-filter/Makefile)，feed 旧包已清"
  for pkg in routelinkd luci-app-routelink luci-i18n-routelink-zh-cn \
             luci-theme-argon luci-i18n-argon-config-zh-cn \
             luci-theme-aurora luci-app-aurora-config luci-i18n-aurora-config-zh-cn \
             luci-theme-maofan luci-app-maofan maofan-data maofan-stun \
             luci-app-cleaner \
             luci-app-oaf appfilter kmod-oaf luci-i18n-oaf-zh-cn; do
    echo "CONFIG_PACKAGE_${pkg}=y" >> .config
  done
  # Argon 深色设为默认主题（主题包本身只注册不启用；脚本名换新，
  # 保留设置升级时也会跑一次，把默认切到 Argon，之后用户可自由切换）
  mkdir -p package/base-files/files/etc/uci-defaults
  cat > package/base-files/files/etc/uci-defaults/99-argon-default-theme <<'EOS'
#!/bin/sh
uci -q set luci.themes.Argon=/luci-static/argon
uci -q set luci.themes.Aurora=/luci-static/aurora
uci -q set luci.themes.Maofan=/luci-static/maofan
uci -q set luci.main.mediaurlbase=/luci-static/argon
uci commit luci
uci -q get 'argon.@global[0]' >/dev/null || uci -q add argon global >/dev/null
uci -q set 'argon.@global[0].mode=dark'
uci -q set 'argon.@global[0].primary=#38bdf8'
uci -q set 'argon.@global[0].dark_primary_mode=custom'
uci -q set 'argon.@global[0].dark_primary=#22d3ee'
uci -q set 'argon.@global[0].main_glass=1'
uci commit argon
exit 0
EOS
  chmod +x package/base-files/files/etc/uci-defaults/99-argon-default-theme
  make defconfig
  echo "RouteLink + Argon 3.x + Aurora + MaoFan + OpenAppFilter 注入完成（Argon 深色为默认主题）"
fi

fail=0
check_y() {
  if grep -q "^$1=y" .config; then
    echo "OK  $1=y"
  else
    echo "::error::$1 未被选中（defconfig 静默丢弃？查依赖链）"
    fail=1
  fi
}

check_y CONFIG_TARGET_taurus
check_y CONFIG_TARGET_taurus_generic
check_y "CONFIG_TARGET_taurus_generic_DEVICE_${PROFILE}"
check_y CONFIG_PACKAGE_block-mount
check_y CONFIG_PACKAGE_luci
# Lienol 风格适配版新增卡关项
check_y CONFIG_PACKAGE_dnsmasq-full
check_y CONFIG_PACKAGE_luci-app-ramfree
# OpenClash 卡关项
check_y CONFIG_PACKAGE_luci-app-openclash
check_y CONFIG_PACKAGE_ruby-yaml
check_y CONFIG_PACKAGE_kmod-tun
check_y CONFIG_PACKAGE_zerotier
# RouteLink + 主题卡关项（依赖含 kmod-sched-core/kmod-ifb 等，缺一即停）
check_y CONFIG_PACKAGE_routelinkd
check_y CONFIG_PACKAGE_luci-app-routelink
check_y CONFIG_PACKAGE_kmod-sched-core
check_y CONFIG_PACKAGE_kmod-ifb
check_y CONFIG_PACKAGE_luci-theme-argon
check_y CONFIG_PACKAGE_luci-theme-aurora
check_y CONFIG_PACKAGE_luci-app-aurora-config
check_y CONFIG_PACKAGE_luci-theme-maofan
check_y CONFIG_PACKAGE_luci-app-maofan
check_y CONFIG_PACKAGE_luci-app-cleaner
# OpenAppFilter 卡关项（kmod-oaf 内核模块缺一即停）
check_y CONFIG_PACKAGE_luci-app-oaf
check_y CONFIG_PACKAGE_appfilter
check_y CONFIG_PACKAGE_kmod-oaf

N=$(grep -c '^CONFIG_TARGET_taurus_generic_DEVICE_.*=y' .config || true)
if [ "$N" -ne 1 ]; then
  echo "::error::应只选中 1 个机型，实际 $N 个"
  grep '^CONFIG_TARGET_taurus_generic_DEVICE_' .config || true
  fail=1
fi

# Docker / iStoreX 不在范围：被选中就是体积失控，直接停。
for pkg in luci-app-dockerman dockerd luci-app-istorex luci-app-quickstart quickstart luci-app-store luci-app-frpc luci-app-adguardhome adguardhome luci-app-openvpn-client; do
  if grep -q "^CONFIG_PACKAGE_${pkg}=y" .config; then
    echo "::error::${pkg} 被选中，与已移除 QuickStart/iStore/frpc/Docker 的范围不符"
    fail=1
  else
    echo "OK  ${pkg} 未选中（符合范围）"
  fi
done

if [ "$fail" -ne 0 ]; then
  echo "::error::配置校验失败，停止编译，不出包"
  exit 1
fi
echo "配置校验全部通过: profile=$PROFILE"
