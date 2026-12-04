#!/usr/bin/env bash
# ============================================================================
# 安装 OpenWrt / RTL9617C 编译依赖 (lyq1996/rtl9617c-openwrt)
# 适用于 Ubuntu 22.04 / 24.04 (GitHub Actions runner 已预装大部分)
# 本文件为 OpenWrt 版专用，独立于旧版 setup-deps.sh，互不影响
# ============================================================================
set -euo pipefail

echo "[*] 安装 OpenWrt 编译依赖 ..."
sudo apt-get update -y
sudo apt-get install -y --no-install-recommends \
  build-essential busybox clang-18 llvm-18 lld-18 \
  flex bison gawk gettext git libncurses-dev libssl-dev \
  python3 python3-setuptools python3-dev python3-pyelftools \
  rsync unzip zlib1g-dev file wget curl \
  device-tree-compiler u-boot-tools swig libelf-dev pkgconf \
  libfuse-dev

# 释放磁盘空间（GitHub Actions runner 上尤其有用）
sudo rm -rf /usr/local/lib/android /usr/share/dotnet /opt/ghc 2>/dev/null || true

echo "[*] 依赖安装完成。"
echo "    Rust 工具链由 workflow 单独通过 rustup 安装（openwrt-fttr 等 Rust 包需要）。"
