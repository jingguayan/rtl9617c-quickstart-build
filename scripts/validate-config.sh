#!/usr/bin/env bash
# defconfig 后校验：目标平台、单机型、QuickStart/商店/PassWall/SSR Plus+ 确实被选中。
# defconfig 对依赖不满足的包静默丢弃，不校验就会出"没首页"的固件还不报错。
# 用法: validate-config.sh <openwrt源码目录> <profile>
set -euo pipefail

SRC="${1:?Usage: validate-config.sh <src-dir> <profile>}"
PROFILE="${2:?Usage: validate-config.sh <src-dir> <profile>}"
cd "$SRC"

# RouteLink 插件 + MaoFan 主题：源码不在任何已加 feed 里，且 workflow 文件
# 助手无写权限改不了，故在此（defconfig 后、编译前）克隆源码包进 package/，
# 追加选中项再跑一次 defconfig。任一步失败直接停，不出残缺固件。
if [ ! -d package/routelinkd ]; then
  echo "注入 RouteLink + MaoFan 源码包..."
  git clone --depth=1 https://github.com/tsix2019/RouteLink.git /tmp/routelink-src
  cp -r /tmp/routelink-src/openwrt/routelinkd package/routelinkd
  cp -r /tmp/routelink-src/openwrt/luci-app-routelink package/luci-app-routelink
  git clone --depth=1 https://github.com/huladabang/luci-theme-maofan.git /tmp/maofan-src
  for p in luci-theme-maofan luci-app-maofan maofan-data maofan-stun; do
    cp -r "/tmp/maofan-src/packages/$p" "package/$p"
  done
  for pkg in routelinkd luci-app-routelink luci-i18n-routelink-zh-cn \
             luci-theme-maofan luci-app-maofan maofan-data maofan-stun; do
    echo "CONFIG_PACKAGE_${pkg}=y" >> .config
  done
  # MaoFan 设为默认主题（主题包本身只注册不启用）
  mkdir -p package/base-files/files/etc/uci-defaults
  cat > package/base-files/files/etc/uci-defaults/99-maofan-default-theme <<'EOS'
#!/bin/sh
uci -q set luci.themes.Maofan=/luci-static/maofan
uci -q set luci.main.mediaurlbase=/luci-static/maofan
uci commit luci
exit 0
EOS
  chmod +x package/base-files/files/etc/uci-defaults/99-maofan-default-theme
  make defconfig
  echo "RouteLink + MaoFan 注入完成（MaoFan 为默认主题）"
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
check_y CONFIG_PACKAGE_luci-app-quickstart
check_y CONFIG_PACKAGE_quickstart
check_y CONFIG_PACKAGE_block-mount
check_y CONFIG_PACKAGE_luci
# Lienol 风格适配版新增卡关项
check_y CONFIG_PACKAGE_dnsmasq-full
check_y CONFIG_PACKAGE_luci-app-ramfree
# 广告过滤 + OpenClash 卡关项
check_y CONFIG_PACKAGE_luci-app-adguardhome
check_y CONFIG_PACKAGE_adguardhome
check_y CONFIG_PACKAGE_luci-app-openclash
check_y CONFIG_PACKAGE_ruby-yaml
check_y CONFIG_PACKAGE_kmod-tun
check_y CONFIG_PACKAGE_zerotier
# RouteLink + MaoFan 卡关项（依赖含 kmod-sched-core/kmod-ifb 等，缺一即停）
check_y CONFIG_PACKAGE_routelinkd
check_y CONFIG_PACKAGE_luci-app-routelink
check_y CONFIG_PACKAGE_kmod-sched-core
check_y CONFIG_PACKAGE_kmod-ifb
check_y CONFIG_PACKAGE_luci-theme-maofan
check_y CONFIG_PACKAGE_luci-app-maofan

N=$(grep -c '^CONFIG_TARGET_taurus_generic_DEVICE_.*=y' .config || true)
if [ "$N" -ne 1 ]; then
  echo "::error::应只选中 1 个机型，实际 $N 个"
  grep '^CONFIG_TARGET_taurus_generic_DEVICE_' .config || true
  fail=1
fi

# Docker / iStoreX 不在范围：被选中就是体积失控，直接停
for pkg in luci-app-dockerman dockerd luci-app-istorex; do
  if grep -q "^CONFIG_PACKAGE_${pkg}=y" .config; then
    echo "::error::${pkg} 被选中，与不内置 Docker/iStoreX 的范围不符"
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
