# bb10-macos-revive

在 **macOS**（Apple Silicon / Intel）上给黑莓 BB10 手机续命的实测脚本与踩坑记录：
刷 `10.3.3.3216`、绕过初始化死锁、拿 root、以及在**不装 Java、不装 Sachesi** 的前提下安装未签名 `.bar`。

> 2026-11/12 在一台 **BlackBerry Passport `SQW100-1`（WINDERMEREEMEA）** 上完整走通：
> `10.3.3.2163 → 3216` → 绕过初始化 → AutoRoot → VoLTE 通话 → 安装原生应用。
> 记录里所有命令均为真机执行过的版本，不是推演。

---

## 这套东西解决什么问题

2022 年 1 月黑莓停掉 BB10 后端服务后，刷完官方固件的手机会**永久卡在初始化向导**：
向导要去连黑莓服务器校验联网，服务器已不在，于是永远显示"没有网络连接"，进不了桌面。

同时 macOS 上缺工具链：`bb10mt`（社区刷机工具）能跑，但官方包里没带 `libusb` / `liblzo2`；
装 `.bar` 又只有 Windows 的 Sachesi / DBBT，而 Sachesi 的 OSX 版是 32 位，现代 macOS 早已不支持。

本仓库给的正是这三块的替代方案。

---

## 两条路线，按需要选

### 路线 A：只要打电话 / 上网（最省事）

用官方桌面工具 **BB10 VoLTE**（Windows / macOS），它把"刷 root 镜像 + 开 VoLTE"打包成 GUI 流程。

- 下载：<https://bb10-volte.octoooo.com/>
- 它是 **PolyForm Noncommercial 1.0.0**：个人非商用免费，商用需授权。本仓库**不分发**它的任何文件。
- macOS 版已封板在 `r43`（手机端 `0.1.0.43`），比 Windows 的 `r64` 旧若干版本；
  `r46+` 才有的"状态栏莓标"在 Mac 版上不会出现。
- 首次 Root 准备需要 **macOS 14+**、约 15 GB 空间；旧系统升级约 24 GB。

### 路线 B：macOS 原生 + 自行装 BAR（本仓库重点）

适合"没有 Windows、也不想装 Java"的情况：

1. `scripts/00-build-libs.sh` —— 为 `bb10mt` 编译 `libusb` / `liblzo2`；
2. `scripts/01-flash-image.sh` —— 刷入自制镜像（含跳过初始化的补丁）；
3. `scripts/02-install-bar.sh` —— 通过 SSH + PPS job 安装任意 `.bar`。

---

## 关键结论（都踩过）

| # | 现象 | 原因 / 解法 |
|---|---|---|
| 1 | 初始化卡在"连接至 Wi-Fi"，永远提示无网络 | 黑莓校验服务器已停机。改固件 `autorun::1 → autorun::0` 可完全跳过初始化 |
| 2 | 屏幕阅读器"跳过"法时灵时不灵 | **如果先连过 Wi-Fi，该法会失效**。要重刷固件、全程不连 Wi-Fi 再做 |
| 3 | `bb10mt` 报 `Couldn't load dynamic library libusb` | macOS 包未带依赖，需自行编译（脚本 `00`） |
| 4 | 再报 `liblzo2` | 同上；且要 `--enable-shared` 才会产出 `.dylib` |
| 5 | `bb10mt flash -i a,b` 说文件找不到 | 路径含空格（`Application Support`）会被逗号/空格拆开；先拷到无空格目录 |
| 6 | `scp` 报协议错误 | 新版 OpenSSH 默认 SFTP，BB10 只有老 SCP；用 `scp -O` |
| 7 | SSH `Connection closed` | BB10 sshd 是 OpenSSH 6.2，需显式开老算法（见脚本里的 `OPTS`） |
| 8 | PPS job 写进去，报 `Permission denied` | job 文件必须 `chmod 666`，否则 installer 服务写不回结果 |
| 9 | 从 GitHub 下的 `.bar` 装不上（`not a zip`） | 下载被截断。用仓库的 `SHA256SUMS` 校验字节数 |
| 10 | 工具说"Passport 机型不支持" | 那是**旧入口「连接检查」**的保守闸。已 Root 手机应走**「三网自动适配」**，16 个型号都开放 |
| 11 | 装完 VoLTE 后 Wi-Fi 打不开 | 策略切换副作用，正常重启一次通常恢复 |

---

## 安装未签名 BAR 的原理

BB10 不允许普通应用装包，但 root 之后系统 `installer` 服务监听一个 PPS 目录：

```text
/pps/system/installer/upd/current/job.<任意名>
    action::install
    package_location::/var/rootdata/<包名>.bar
    extras::
```

写入并 `chmod 666` 后，installer 会消费这个 job，回写 `progress::100` / `result::success`。

签名校验由 AutoRoot 刷入时改写的 `/etc/system/config/sud.cfg`（`[installer] module = unsigned`）关闭。

> `scripts/02-install-bar.sh` 就是这件事的封装。
> 这套方法最早由 [7noemo/bb10-macos-guide](https://github.com/7noemo/bb10-macos-guide) 的 `bbinstall` 公开，本仓库是其 Mac 侧的独立实现与踩坑补充。

---

## 前提与风险

- 目标固件 `10.3.3.3216`，设备需已 root；
- 刷机与恢复都会**清空数据**；
- 本仓库脚本会以 root 身份操作手机，执行前请自己读一遍；
- Passport + 中国电信的 VoLTE 存在已知短信缺陷（发送卡"发送中"、可能重复接收），这是上游问题，不在本仓库范围。
- **不要使用「停用 / 恢复」功能**：Passport 上有注销加密提供器触发 io-pkt 重启的社区报告。

---

## 资料来源与致谢

- Root 与镜像打包：[bb10root / bb10.root.sx](https://bb10.root.sx/)（AutoRoot v4、`bb10mt`，GPL-3.0）
- 跳过初始化的补丁思路：[michioxd 的教程](https://blog.michioxd.ch/blog/02-how-to-completely-skip-initial-setup-in-bbqnx/)（CC-BY-4.0）
- macOS 刷机与 BAR 安装思路：[7noemo/bb10-macos-guide](https://github.com/7noemo/bb10-macos-guide)
- VoLTE：[OctoLab / bb10-volte](https://github.com/Octo-o-o-o/bb10-volte)（PolyForm Noncommercial 1.0.0）
- 原厂固件版权归 BlackBerry Limited；本仓库**不包含**任何固件或第三方二进制。

## 上游反馈

本仓库的实测结论已作为 issue 提交给上游：

- [bb10-volte #11](https://github.com/Octo-o-o-o/bb10-volte/issues/11) — `SQW100-1` + 电信 `460-11` 实机报告：通话通过、短信缺陷、`provider_lifecycle` 闸出现在错误入口、macOS r43 与手机端载荷的版本落差。
- [bb10-macos-guide #1](https://github.com/7noemo/bb10-macos-guide/issues/1) — macOS 侧装 BAR 的五条兼容性补充：`scp -O`、OpenSSH 6.2 算法、job 权限、私钥选择、下载完整性。

issue 原文见 [`docs/upstream/`](docs/upstream/)。

## 许可

本仓库的脚本与文档：MIT（见 `LICENSE`）。
引用的第三方项目各自遵循其原始许可，见 `NOTICE.md`。
