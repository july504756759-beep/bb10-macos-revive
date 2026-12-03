#!/usr/bin/env bash
# 在已 root 的 BB10 上安装 .bar —— 纯 macOS，不需要 Java / Sachesi / Windows
#
# 用法：
#   BB10_KEY=~/.bb10/root_rsa ./02-install-bar.sh app.bar
#
# 可选环境变量：
#   BB10_HOST   设备地址（默认 169.254.0.1，USB 网络模式为「连接至 Mac」时出现）
#   BB10_USER   登录用户（默认 root）
#   BB10_KEY    登录私钥（必填）
#   BB10_WAIT   等待安装结果的秒数（默认 60）
#
# 原理：
#   系统 installer 服务监听 /pps/system/installer/upd/current/job.*，
#   写入 action::install / package_location:: 后由系统完成注册。
#   job 文件必须 chmod 666，否则 installer 无权写回结果，会报 Permission denied。
#
# 前置：
#   - 设备已 root（AutoRoot v4 已把 sud.cfg 的 installer module 改成 unsigned）
#   - USB 连接方式为「连接至 Mac」，且能 ssh 到 BB10_HOST

set -euo pipefail

HOST="${BB10_HOST:-169.254.0.1}"
USER_="${BB10_USER:-root}"
KEY="${BB10_KEY:-}"
WAIT="${BB10_WAIT:-60}"

if [ "$#" -lt 1 ]; then
  echo "用法: BB10_KEY=<私钥> $0 <文件.bar>" >&2
  exit 1
fi
BAR="$1"
[ -f "$BAR" ] || { echo "找不到文件: $BAR" >&2; exit 1; }
[ -n "$KEY" ] && [ -f "$KEY" ] || { echo "请用 BB10_KEY 指定 root 私钥" >&2; exit 1; }

# BB10 的 sshd 是 OpenSSH 6.2：现代客户端必须显式开回老算法
SSH_OPTS=(
  -i "$KEY"
  -o IdentitiesOnly=yes
  -o BatchMode=yes
  -o ConnectTimeout=10
  -o StrictHostKeyChecking=accept-new
  -o PubkeyAcceptedAlgorithms=+ssh-rsa
  -o HostKeyAlgorithms=+ssh-rsa
  -o KexAlgorithms=diffie-hellman-group14-sha1
  -o Ciphers=aes128-ctr
  -o MACs=hmac-sha1
)

BASENAME="$(basename "$BAR")"
REMOTE="/var/rootdata/$BASENAME"
JOBNAME="job.$(echo "$BASENAME" | tr -c 'A-Za-z0-9' '_')"
JOB="/pps/system/installer/upd/current/$JOBNAME"

echo "== 目标: $USER_@$HOST"
echo "== 传输: $BASENAME ($(wc -c < "$BAR" | tr -d ' ') 字节)"

# 新版 scp 默认走 SFTP，BB10 不支持，必须 -O（老 SCP 协议）
scp -O "${SSH_OPTS[@]}" "$BAR" "$USER_@$HOST:$REMOTE"

echo "== 写入 installer job"
ssh "${SSH_OPTS[@]}" "$USER_@$HOST" "
  /bin/chmod 666 '$REMOTE'
  /bin/rm -f '$JOB'
  /bin/echo action::install > '$JOB'
  /bin/echo package_location::'$REMOTE' >> '$JOB'
  /bin/echo extras:: >> '$JOB'
  /bin/chmod 666 '$JOB'
" || { echo "!! 写 job 失败（检查 SSH、路径与权限）" >&2; exit 2; }

echo "== 等待安装结果（最多 ${WAIT}s）"
for _ in $(seq 1 "$WAIT"); do
  sleep 1
  OUT="$(ssh "${SSH_OPTS[@]}" "$USER_@$HOST" "/bin/cat '$JOB' 2>/dev/null" || true)"
  if printf '%s' "$OUT" | grep -q 'result::success'; then
    printf '%s\n' "$OUT" | grep -E 'actual_name|actual_version|progress|result' | sed 's/^/   /'
    echo "== 安装成功"
    exit 0
  fi
  if printf '%s' "$OUT" | grep -q 'result::failure'; then
    printf '%s\n' "$OUT" | grep -E 'result|actual_name' | sed 's/^/   /'
    echo "!! 安装失败。常见原因：" >&2
    echo "   - File is not a zip file  → 下载被截断，用官方 SHA256SUMS 重新校验" >&2
    echo "   - Permission denied       → job 文件没有 chmod 666" >&2
    exit 3
  fi
done

echo "!! 超时未拿到结果，当前 job 内容：" >&2
ssh "${SSH_OPTS[@]}" "$USER_@$HOST" "/bin/cat '$JOB'" >&2 || true
exit 4
