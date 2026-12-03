#!/usr/bin/env bash
# 用 macOS 原生 bb10mt 把镜像刷进 BB10 设备
#
# 用法：
#   BB10MT=/path/to/bb10mt LOADERS=/path/to/loaders ./01-flash-image.sh <镜像1> [<镜像2> ...]
#
# 例：
#   BB10MT=~/bb10-root/bb10mt LOADERS=~/bb10-root/loaders \
#     ./01-flash-image.sh ~/work/patched_os.signed ~/work/radio.signed
#
# 说明：
#   - bb10mt 是 GPL-3.0 项目，从 https://bb10.root.sx/ 获取，本仓库不分发。
#   - 路径含空格会让 bb10mt 的 "-i a,b" 解析失败，脚本会先把文件拷到无空格临时目录。
#   - 需要先跑过 00-build-libs.sh，并设置 DYLD_LIBRARY_PATH。

set -euo pipefail

BB10MT="${BB10MT:-}"
LOADERS="${LOADERS:-}"
LOCALLIB="${BB10_LOCALLIB:-$HOME/.bb10/locallib}"

if [ -z "$BB10MT" ] || [ ! -x "$BB10MT" ]; then
  echo "请设置 BB10MT 指向可执行的 bb10mt" >&2
  exit 1
fi
if [ -z "$LOADERS" ] || [ ! -d "$LOADERS" ]; then
  echo "请设置 LOADERS 指向 ram-loaders 目录" >&2
  exit 1
fi
if [ "$#" -lt 1 ]; then
  echo "用法: $0 <镜像1> [<镜像2> ...]" >&2
  exit 1
fi

export DYLD_LIBRARY_PATH="$LOCALLIB/lib:${DYLD_LIBRARY_PATH:-}"

STAGE="$(mktemp -d /tmp/bb10flash.XXXXXX)"
trap 'rm -rf "$STAGE"' EXIT
cp -R "$LOADERS" "$STAGE/loaders"

INPUTS=()
i=0
for img in "$@"; do
  [ -f "$img" ] || { echo "找不到文件: $img" >&2; exit 1; }
  ext="${img##*.}"
  cp "$img" "$STAGE/img${i}.${ext}"
  INPUTS+=("$STAGE/img${i}.${ext}")
  i=$((i + 1))
done

JOINED="$(IFS=,; echo "${INPUTS[*]}")"

echo "== 将刷入："
for f in "${INPUTS[@]}"; do ls -lh "$f" | awk '{print "   "$5" "$9}'; done
echo
echo "== 开始。请勿拔线、勿让 Mac 休眠；设备屏幕可能黑屏或亮绿灯。"
echo

set +e
"$BB10MT" flash -i "$JOINED" -r "$STAGE/loaders"
rc=$?
set -e

if [ $rc -ne 0 ]; then
  echo
  echo "!! 刷写返回码 $rc。若报 'Couldn't load dynamic library'，先执行 00-build-libs.sh" >&2
  exit $rc
fi

echo
echo "== 刷写完成，设备会自动重启。"
echo "== 遇到 'Connection closed' 之类，请查 docs/field-notes-sqw100-1.md 的排查段。"
