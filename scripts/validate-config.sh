#!/usr/bin/env bash
# defconfig 后校验：目标平台、单机型、QuickStart/商店/PassWall/SSR Plus+ 确实被选中。
# defconfig 对依赖不满足的包静默丢弃，不校验就会出"没首页"的固件还不报错。
# 用法: validate-config.sh <openwrt源码目录> <profile>
set -euo pipefail

SRC="${1:?Usage: validate-config.sh <src-dir> <profile>}"
PROFILE="${2:?Usage: validate-config.sh <src-dir> <profile>}"
cd "$SRC"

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
check_y CONFIG_PACKAGE_luci-app-store
check_y CONFIG_PACKAGE_luci-app-passwall
check_y CONFIG_PACKAGE_luci-app-ssr-plus
check_y CONFIG_PACKAGE_dnsmasq-full
check_y CONFIG_PACKAGE_sing-box
check_y CONFIG_PACKAGE_xray-core
check_y CONFIG_PACKAGE_chinadns-ng
check_y CONFIG_PACKAGE_luci-app-ramfree
# 广告过滤 + OpenClash 卡关项
check_y CONFIG_PACKAGE_luci-app-adguardhome
check_y CONFIG_PACKAGE_adguardhome
check_y CONFIG_PACKAGE_luci-app-openclash
check_y CONFIG_PACKAGE_ruby-yaml
check_y CONFIG_PACKAGE_kmod-tun
check_y CONFIG_PACKAGE_luci-app-zerotier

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
