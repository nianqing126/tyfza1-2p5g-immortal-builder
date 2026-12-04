#!/usr/bin/env bash
# ============================================================================
# 本地 / 服务器一键编译 TYFZA1 2.5G 固件 —— OpenWrt 版 (lyq1996/rtl9617c-openwrt)
# 本文件独立于旧版 build.sh，源码与配置均指向 OpenWrt 版，互不影响。
# 用法:
#   bash scripts/build-openwrt.sh                          # 默认编译 TYFZA1 2.5G
#   PROFILE=youhua_pt1500_h10_2p5g bash scripts/build-openwrt.sh
#   JOBS=4 bash scripts/build-openwrt.sh
# ============================================================================
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE_DIR="$ROOT_DIR/source-openwrt"
PROFILE="${PROFILE:-tianyi_tyfza1_2p5g}"
CONFIG="${CONFIG:-$ROOT_DIR/configs/tyfza1-2p5g-openwrt.config}"
JOBS="${JOBS:-$(nproc)}"
SOURCE_REPO="${SOURCE_REPO:-https://github.com/lyq1996/rtl9617c-openwrt.git}"
SOURCE_BRANCH="${SOURCE_BRANCH:-refactor}"

echo "================================================"
echo " TYFZA1 2.5G 固件本地编译 (OpenWrt 版)"
echo " 机型:     $PROFILE"
echo " 配置:     $CONFIG"
echo " 线程:     $JOBS"
echo " 源码:     $SOURCE_REPO ($SOURCE_BRANCH)"
echo "================================================"

# 1. 拉取源码
if [ ! -d "$SOURCE_DIR/.git" ]; then
  echo "[1/5] 克隆源码 ..."
  git clone --depth 1 --single-branch -b "$SOURCE_BRANCH" "$SOURCE_REPO" "$SOURCE_DIR"
else
  echo "[1/5] 源码已存在，跳过克隆。"
fi

cd "$SOURCE_DIR"

# 2. feeds (新版含 kenzok8 源，带重试)
echo "[2/5] 更新并安装 feeds ..."
# git.openwrt.org 偶发不可达，调低限速检测以便重试
git config --global http.lowSpeedLimit 0 || true
git config --global http.lowSpeedTime 999 || true
for f in packages luci routing telephony video kenzok8 rtl9617c; do
  ok=0
  for i in 1 2 3; do
    if ./scripts/feeds update "$f"; then ok=1; break; fi
    echo "[!] feed $f 第 $i 次更新失败，重试 ..."
    sleep 3
  done
  [ "$ok" -eq 1 ] || { echo "[!] feed $f 更新失败，退出"; exit 1; }
done
./scripts/feeds install -a
# 新版源码不带 apply-luci-patches.sh，仅做存在性判断（兼容未来更新）
if [ -x feeds/rtl9617c/apply-luci-patches.sh ]; then
  ./feeds/rtl9617c/apply-luci-patches.sh || echo "[!] LuCI 补丁应用失败，忽略"
fi

# 3. 应用配置
echo "[3/5] 应用编译配置 ..."
cp "$CONFIG" .config
if [ "$PROFILE" != "tianyi_tyfza1_2p5g" ]; then
  sed -i 's/CONFIG_TARGET_rtl9617c_generic_DEVICE_tianyi_tyfza1_2p5g=y//' .config
  echo "CONFIG_TARGET_rtl9617c_generic_DEVICE_${PROFILE}=y" >> .config
fi
make defconfig
grep -E '^CONFIG_TARGET_rtl9617c_generic_DEVICE_.*=y|^CONFIG_TARGET_PROFILE' .config
grep -q "CONFIG_TARGET_rtl9617c_generic_DEVICE_${PROFILE}=y" .config \
  || { echo "[!] 机型 $PROFILE 未被选中，请检查 config seed"; exit 1; }

# 4. 预下载 + 编译
echo "[4/5] 预下载源码包 ..."
make download -j8
find dl -size -1024c -exec rm -f {} \; 2>/dev/null || true

echo "[5/5] 开始编译 (这可能需要 1-3 小时) ..."
make -j"$JOBS" || make -j1 V=s

# 5. 收集产物
echo "================================================"
echo " 编译完成！固件位于:"
FW=$(find bin/targets/rtl9617c/generic -name '*-sysupgrade.itb' -type f | head -1)
echo "   $SOURCE_DIR/$FW"
echo " 请务必先备份原厂分区，并按 README-OPENWRT.md 刷机流程操作。"
echo "================================================"
