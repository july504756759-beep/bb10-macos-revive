#!/usr/bin/env bash
# 为 macOS 版 bb10mt 编译缺失的动态库：libusb + liblzo2
#
# 背景：bb10root 发布的 bb10mt macOS 二进制没有捆绑这两个库，
#       直接运行会报 "Couldn't load dynamic library libusb" / "liblzo2"。
#
# 用法：
#   ./00-build-libs.sh [安装前缀]
#   默认前缀：$HOME/.bb10/locallib
#
# 之后运行 bb10mt 前需要：
#   export DYLD_LIBRARY_PATH="$HOME/.bb10/locallib/lib:$DYLD_LIBRARY_PATH"

set -euo pipefail

PREFIX="${1:-$HOME/.bb10/locallib}"
WORK="$(mktemp -d /tmp/bb10-libs.XXXXXX)"

echo "== 前缀: $PREFIX"
echo "== 临时目录: $WORK"

need() { command -v "$1" >/dev/null 2>&1 || { echo "缺少 $1，请先安装 Xcode Command Line Tools"; exit 1; }; }
need cc
need make
need curl

mkdir -p "$PREFIX"

# ---------- libusb ----------
LIBUSB_VER=1.0.27
cd "$WORK"
echo "== 下载 libusb $LIBUSB_VER"
curl -fsSL -o libusb.tar.bz2 \
  "https://github.com/libusb/libusb/releases/download/v${LIBUSB_VER}/libusb-${LIBUSB_VER}.tar.bz2"
tar xjf libusb.tar.bz2
cd "libusb-${LIBUSB_VER}"
./configure --prefix="$PREFIX" --disable-udev >/tmp/bb10-libusb-conf.log 2>&1
make -j"$(sysctl -n hw.ncpu)" >/tmp/bb10-libusb-make.log 2>&1
make install >/tmp/bb10-libusb-install.log 2>&1
echo "   libusb 安装完成"

# ---------- lzo ----------
LZO_VER=2.10
cd "$WORK"
echo "== 下载 lzo $LZO_VER"
curl -fsSL -o lzo.tar.gz "https://www.oberhumer.com/opensource/lzo/download/lzo-${LZO_VER}.tar.gz"
tar xzf lzo.tar.gz
cd "lzo-${LZO_VER}"
# 关键：必须 --enable-shared，否则只产出 .a，bb10mt 找不到 .dylib
./configure --prefix="$PREFIX" --enable-shared --disable-static >/tmp/bb10-lzo-conf.log 2>&1
make -j"$(sysctl -n hw.ncpu)" >/tmp/bb10-lzo-make.log 2>&1
make install >/tmp/bb10-lzo-install.log 2>&1
echo "   lzo 安装完成"

echo
echo "== 完成。验证："
echo "   export DYLD_LIBRARY_PATH=\"$PREFIX/lib:\$DYLD_LIBRARY_PATH\""
echo "   <bb10mt 路径> --version"
echo
echo "== 清理临时目录: $WORK"
rm -rf "$WORK"
